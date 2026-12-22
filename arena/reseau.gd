extends Node
# Transport ENet. Côté serveur, relaie tout à ServeurArena.
# Côté client, gère la connexion, la reprise de session et la reconnexion.
# v0.6 : première connexion avec un ticket de l'API (Api.ticket()), puis
# reconnexions avec le jeton de reprise de la session, sans repasser par l'API.
# Seules deux RPC existent (commande et recevoir) : voir Protocole.

signal message_recu(type: String, data: Dictionary)
signal statut(texte: String)
signal etat_connexion(etat: int, tentative: int)

enum Connexion { HORS_LIGNE, CONNEXION, CONNECTE, RECONNEXION, INCOMPATIBLE, REMPLACEE }

const PORT := 7777
const INTERVALLE_RECONNEXION_S := 3.0
const DELAI_BONJOUR_MS := 5000

var serveur := false
var arena: ServeurArena
var config: ConfigServeur
var identite := 0
var jeton := ""
var hote := "127.0.0.1"
var port := PORT
var etat := Connexion.HORS_LIGNE
var tentative := 0
## Le serveur nous compte dans un salon ou un combat : la connexion doit être maintenue.
var engage := false
var session_locale: SessionLocale
var _prochaine_tentative := -1.0
var _limite_bonjour := 0
var _fermeture := false
## Ticket de l'API à présenter au prochain bonjour (usage unique).
var _ticket := ""
## Le serveur fonctionne avec des comptes (réponse du bonjour).
var serveur_comptes := false
## Partie en cours enregistrée pour cet emplacement, reprise après connexion au compte.
var partie_a_reprendre := false
## v0.6.3 : connexion permanente au serveur de jeu tant que le compte est connecté
## (amis, présence, invitations). Hors salon et combat, une coupure ne bloque pas
## le menu : nouvelles tentatives discrètes toutes les 3 s.
var maintenir := false
var _dernier_ticket_ms := -100000
var reprise_initiale := false
var nom_compte := ""


func _ready() -> void:
	config = ConfigServeur.charger()
	multiplayer.peer_disconnected.connect(_pair_deconnecte)
	multiplayer.peer_connected.connect(_pair_connecte)
	multiplayer.connected_to_server.connect(_connecte)
	multiplayer.connection_failed.connect(func(): if not _fermeture: _echec_connexion())
	multiplayer.server_disconnected.connect(_serveur_perdu)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
	if "--serveur" in OS.get_cmdline_user_args():
		_demarrer_serveur()
		return
	session_locale = SessionLocale.new()
	session_locale.reserver()
	var sauvegarde := session_locale.charger()
	if sauvegarde.is_empty():
		return
	jeton = sauvegarde.jeton
	if sauvegarde.engage:
		hote = sauvegarde.adresse
		port = sauvegarde.port
		# Avec les comptes, la reprise immédiate n'a lieu que pour un compte mémorisé
		# (« Se souvenir de moi ») : sinon on attend que le joueur se connecte,
		# pour ne jamais afficher la partie d'un autre compte de cet emplacement.
		var compte_memorise: bool = "--sans-compte" in OS.get_cmdline_user_args() \
			or str(session_locale.lire().get("rafraichissement", "")) != ""
		if compte_memorise:
			reprise_initiale = true
			engage = true
			_passer(Connexion.RECONNEXION)
			_prochaine_tentative = 0.0
		else:
			partie_a_reprendre = true


func _exit_tree() -> void:
	if session_locale != null:
		session_locale.liberer()


func _process(delta: float) -> void:
	var maintenant := Time.get_ticks_msec()
	if serveur:
		if arena != null:
			arena.actualiser(maintenant)
		return
	session_locale.entretenir(delta)
	if _prochaine_tentative >= 0.0:
		_prochaine_tentative -= delta
		if _prochaine_tentative <= 0.0:
			_prochaine_tentative = -1.0
			_tenter()
	elif etat in [Connexion.CONNEXION, Connexion.RECONNEXION] and _limite_bonjour > 0 \
			and maintenant > _limite_bonjour:
		# Connecté au transport mais aucune réponse : ce n'est pas un serveur compatible.
		_limite_bonjour = 0
		_fermer_transport()
		_echec_connexion()


# --- Serveur ----------------------------------------------------------------

func _demarrer_serveur() -> void:
	serveur = true
	var peer := ENetMultiplayerPeer.new()
	var erreur := peer.create_server(port, 64)
	if erreur != OK:
		push_error("Port UDP %d indisponible (%s)." % [port, error_string(erreur)])
		get_tree().quit(1)
		return
	# Les clients ne communiquent qu’avec le serveur, y compris pour le chat.
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.multiplayer_peer = peer
	var args := OS.get_cmdline_user_args()
	var passerelle: PasserelleBackend = null
	var file: FileResultats = null
	if "--sans-compte" in args:
		print("Mode sans compte (développement) : identités anonymes, aucun résultat officiel.")
	else:
		var url := OS.get_environment("RANG_API_URL") if OS.get_environment("RANG_API_URL") else "http://127.0.0.1:8000"
		var dossier := "user://serveur_%d" % port
		for arg in args:
			if arg.begins_with("--api="):
				url = arg.get_slice("=", 1)
			if arg.begins_with("--donnees="):
				dossier = arg.substr(arg.find("=") + 1)
		var cle := OS.get_environment("RANG_SERVER_KEY")
		if cle.length() < 32:
			push_error("RANG_SERVER_KEY absente ou trop courte : définis la clé serveur de l'API " +
				"(SERVER_API_KEY) dans l'environnement, ou lance avec --sans-compte.")
			get_tree().quit(1)
			return
		passerelle = PasserelleHttp.new(self, url, cle)
		file = FileResultats.new(dossier, passerelle)
		var repris := file.recuperer(Time.get_unix_time_from_system())
		print("API des comptes : %s · résultats : %s · %d en attente (%d combats interrompus annulés)" % [
			url, ProjectSettings.globalize_path(dossier), file.en_attente(), repris])
		_verifier_catalogue(passerelle)
	arena = ServeurArena.new(config, _transmettre, _expulser, passerelle, file)
	print("Rang Arena %s serveur UDP %d (protocole %d)" % [Protocole.VERSION_JEU, port,
		Protocole.VERSION_PROTOCOLE])


## Le serveur refuse de tourner si l'API ne décrit pas les mêmes classes et sorts.
func _verifier_catalogue(passerelle: PasserelleBackend) -> void:
	passerelle.lire_catalogue(func(r: Dictionary):
		if not r.get("ok", false):
			print("API injoignable pour vérifier le catalogue : nouvel essai dans 15 s.")
			get_tree().create_timer(15.0).timeout.connect(_verifier_catalogue.bind(passerelle))
			return
		var ecarts := PasserelleBackend.ecarts_catalogue(r.catalogue)
		if ecarts.is_empty():
			print("Catalogue de l'API conforme (version %s)." % r.catalogue.get("catalogue_version", "?"))
		else:
			push_error("Catalogue de l'API différent du jeu : " + ", ".join(ecarts))
			get_tree().quit(1))


func _pair_connecte(pair: int) -> void:
	if serveur:
		_regler_timeout(pair)


func _pair_deconnecte(pair: int) -> void:
	if serveur:
		arena.connexion_perdue(pair, Time.get_ticks_msec())


func _transmettre(pair: int, type: String, d: Dictionary) -> void:
	if pair <= 1 or pair not in multiplayer.get_peers():
		return
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var distant := transport.get_peer(pair) if transport != null else null
	if distant != null and distant.get_state() == ENetPacketPeer.STATE_CONNECTED:
		recevoir.rpc_id(pair, type, d)


## Déconnexion après envoi des messages en attente (refus, remplacement).
func _expulser(pair: int) -> void:
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var distant := transport.get_peer(pair) if transport != null else null
	if distant != null:
		distant.peer_disconnect_later()


func _regler_timeout(pair: int) -> void:
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var distant := transport.get_peer(pair) if transport != null else null
	if distant != null:
		distant.set_timeout(config.enet_timeout_limite, config.enet_timeout_min_ms,
			config.enet_timeout_max_ms)


@rpc("any_peer", "call_remote", "reliable")
func commande(type: String, d: Dictionary) -> void:
	if serveur:
		arena.recevoir(multiplayer.get_remote_sender_id(), type, d, Time.get_ticks_msec())


# --- Client -----------------------------------------------------------------

## Connexion avec un ticket de l'API (comptes).
func rejoindre_avec_ticket(adresse: String, ticket: String) -> void:
	_ticket = ticket
	rejoindre(adresse)


## Change de compte : la session de jeu de l'ancien compte est oubliée ici
## (le serveur la garde pour ce compte-là).
func oublier_session_jeu() -> void:
	var affichee := engage or etat != Connexion.HORS_LIGNE
	_prochaine_tentative = -1.0
	_fermer_transport()
	engage = false
	partie_a_reprendre = false
	jeton = ""
	identite = 0
	if session_locale != null:
		session_locale.ecrire({"jeton": null, "engage": false})
	_passer(Connexion.HORS_LIGNE)
	if affichee:
		message_recu.emit("sortie", {})


## Après connexion au compte : retour dans le salon ou le combat enregistré.
## Ouvre (ou garde) la connexion du compte au serveur de jeu depuis le menu.
func connecter_lobby(adresse: String, p_port: int) -> void:
	if serveur or not Api.actif:
		return
	maintenir = true
	if etat in [Connexion.CONNECTE, Connexion.CONNEXION, Connexion.RECONNEXION]:
		return
	hote = adresse.strip_edges()
	port = p_port
	tentative = 0
	_prochaine_tentative = -1.0
	_passer(Connexion.RECONNEXION)
	_dernier_ticket_ms = Time.get_ticks_msec()
	var ticket: String = await Api.ticket()
	if not maintenir or etat != Connexion.RECONNEXION:
		return
	_ticket = ticket
	_prochaine_tentative = 0.0


## Déconnexion du compte : plus de connexion permanente.
func deconnecter_lobby() -> void:
	maintenir = false
	if etat != Connexion.HORS_LIGNE:
		oublier_session_jeu()


func reprendre_partie(ticket: String) -> void:
	reprise_initiale = true
	partie_a_reprendre = false
	engage = true
	_ticket = ticket
	tentative = 0
	_passer(Connexion.RECONNEXION)
	_prochaine_tentative = 0.0


## Connexion demandée par le joueur (menu).
func rejoindre(adresse: String) -> void:
	if serveur:
		return
	hote = adresse.strip_edges()
	tentative = 0
	_prochaine_tentative = -1.0
	_passer(Connexion.CONNEXION)
	_tenter()


func connecte() -> bool:
	return etat == Connexion.CONNECTE


func en_reconnexion() -> bool:
	return etat == Connexion.RECONNEXION


## Vrai entre deux tentatives (la précédente a échoué, la suivante est programmée).
func attente_reconnexion() -> bool:
	return etat == Connexion.RECONNEXION and _prochaine_tentative >= 0.0


## Arrête les tentatives sans rien changer côté serveur : la place du joueur
## est conservée et sera retrouvée à la prochaine connexion avec le même jeton.
func interrompre_reconnexion() -> void:
	_prochaine_tentative = -1.0
	_fermer_transport()
	engage = false
	partie_a_reprendre = false
	_ticket = ""
	# Garder le jeton pour une reprise manuelle, sans nouvel essai au démarrage.
	session_locale.ecrire({"engage": false})
	_passer(Connexion.HORS_LIGNE)


func _tenter() -> void:
	_fermer_transport()
	if etat == Connexion.RECONNEXION:
		tentative += 1
		_passer(Connexion.RECONNEXION)
	var peer := ENetMultiplayerPeer.new()
	var erreur := peer.create_client(hote, port)
	if erreur != OK:
		statut.emit(error_string(erreur))
		_echec_connexion()
		return
	multiplayer.multiplayer_peer = peer
	var distant := peer.get_peer(1)
	if distant != null:
		distant.set_timeout(config.enet_timeout_limite, config.enet_timeout_min_ms,
			config.enet_timeout_max_ms)
	if etat != Connexion.RECONNEXION:
		statut.emit("Connexion à %s:%d…" % [hote, port])


func _fermer_transport() -> void:
	_limite_bonjour = 0
	# Les signaux émis par une fermeture volontaire ne sont pas des coupures.
	_fermeture = true
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_fermeture = false


func _connecte() -> void:
	_limite_bonjour = Time.get_ticks_msec() + DELAI_BONJOUR_MS
	var d := {"jeton": jeton if Protocole.jeton_valide(jeton) else Protocole.nouveau_jeton()}
	if _ticket:
		d.ticket = _ticket
		_ticket = ""
	d.merge(Protocole.descripteur())
	commande.rpc_id(1, "bonjour", d)


func _echec_connexion() -> void:
	if serveur:
		return
	if etat == Connexion.RECONNEXION:
		# Une seule tentative à la fois : la suivante part 3 s après cet échec.
		_prochaine_tentative = INTERVALLE_RECONNEXION_S
		_passer(Connexion.RECONNEXION)
		return
	_fermer_transport()
	statut.emit("Connexion impossible : vérifier le serveur et le port.")
	if maintenir:
		# Le menu garde sa connexion permanente : nouvel essai discret.
		tentative = 0
		_prochaine_tentative = INTERVALLE_RECONNEXION_S
		_passer(Connexion.RECONNEXION)
	else:
		_passer(Connexion.HORS_LIGNE)


func _serveur_perdu() -> void:
	if serveur or _fermeture or etat in [Connexion.INCOMPATIBLE, Connexion.REMPLACEE, Connexion.HORS_LIGNE]:
		return
	if etat != Connexion.CONNECTE:
		# Coupure d'une tentative en cours : même traitement qu'un échec.
		_fermer_transport()
		_echec_connexion()
		return
	if engage or maintenir:
		tentative = 0
		_passer(Connexion.RECONNEXION)
		_fermer_transport()
		_prochaine_tentative = 0.0
		if engage:
			statut.emit("Connexion perdue")
	else:
		_fermer_transport()
		_passer(Connexion.HORS_LIGNE)
		statut.emit("Serveur déconnecté.")


func _passer(nouvel_etat: Connexion) -> void:
	if nouvel_etat != Connexion.RECONNEXION:
		reprise_initiale = false
	etat = nouvel_etat
	etat_connexion.emit(etat, tentative)


func envoyer(type: String, d := {}) -> void:
	if serveur or multiplayer.multiplayer_peer == null \
			or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		statut.emit("Connecte-toi au serveur.")
		return
	commande.rpc_id(1, type, d)


@rpc("authority", "call_remote", "reliable")
func recevoir(type: String, d: Dictionary) -> void:
	match type:
		"bonjour":
			if not Protocole.compatible(d):
				_incompatible()
				return
			_limite_bonjour = 0
			identite = d.id
			jeton = d.jeton
			engage = d.get("engage", false)
			serveur_comptes = d.get("comptes", false)
			nom_compte = str(d.get("compte", ""))
			tentative = 0
			_passer(Connexion.CONNECTE)
			_sauver()
			statut.emit("Connecté")
		"refus":
			match d.get("raison"):
				"version":
					_incompatible()
					return
				"session", "authentification", "ticket", "indisponible":
					# Jeton de reprise inconnu (serveur redémarré), ticket expiré ou API
					# momentanément absente : nouveau ticket si le compte est connecté,
					# la tentative suivante le présentera.
					if etat == Connexion.RECONNEXION and Api.actif and Api.etat != Api.Etat.HORS_LIGNE:
						_ticket_de_reprise()
					else:
						_arreter(str(d.get("message", "")))
					return
		"remplace":
			engage = false
			maintenir = false
			_prochaine_tentative = -1.0
			_passer(Connexion.REMPLACEE)
			_fermer_transport()
			statut.emit(str(d.get("message", "Session reprise ailleurs.")))
		"salon", "combat":
			if not engage:
				engage = true
				_sauver()
		"sortie":
			engage = false
			_sauver()
	message_recu.emit(type, d)


func _ticket_de_reprise() -> void:
	# Un ticket au plus toutes les 10 s (limite de l'API : 120 par heure).
	if Time.get_ticks_msec() - _dernier_ticket_ms < 10000:
		return
	_dernier_ticket_ms = Time.get_ticks_msec()
	if not await Api.attendre_connexion():
		if en_reconnexion():
			_arreter("Impossible d’obtenir un ticket de connexion.")
		return
	if not en_reconnexion():
		return
	var ticket: String = await Api.ticket()
	if not en_reconnexion():
		return
	if ticket:
		_ticket = ticket
	elif not maintenir:
		_arreter("Impossible d’obtenir un ticket de connexion.")


## Refus d'authentification : plus aucun essai automatique.
func _arreter(message: String) -> void:
	_prochaine_tentative = -1.0
	engage = false
	_passer(Connexion.HORS_LIGNE)
	_sauver()
	statut.emit(message if message else "Connexion refusée.")


func _incompatible() -> void:
	engage = false
	_prochaine_tentative = -1.0
	_fermer_transport()
	_passer(Connexion.INCOMPATIBLE)
	statut.emit(Protocole.MESSAGE_INCOMPATIBLE)


func _sauver() -> void:
	if session_locale != null and Protocole.jeton_valide(jeton):
		session_locale.enregistrer(jeton, hote, port, engage)


func envoyer_action_combat(_id: int, type: String, cellule: Vector2i, index: int) -> void:
	envoyer("action", {"action": type, "cellule": cellule, "index": index})
