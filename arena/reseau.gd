extends Node
# Transport ENet. Côté serveur, relaie tout à ServeurArena.
# Côté client, gère la connexion, la reprise de session et la reconnexion.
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
		# Le jeu a été fermé pendant un salon ou un combat : reprise automatique.
		hote = sauvegarde.adresse
		port = sauvegarde.port
		engage = true
		_passer(Connexion.RECONNEXION)
		_prochaine_tentative = 0.0


func _exit_tree() -> void:
	if session_locale != null:
		session_locale.liberer()


func _process(delta: float) -> void:
	var maintenant := Time.get_ticks_msec()
	if serveur:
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
	multiplayer.multiplayer_peer = peer
	arena = ServeurArena.new(config, _transmettre, _expulser)
	print("Rang Arena %s serveur UDP %d (protocole %d)" % [Protocole.VERSION_JEU, port,
		Protocole.VERSION_PROTOCOLE])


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
	_passer(Connexion.HORS_LIGNE)
	statut.emit("Connexion impossible : vérifier le serveur et le port.")


func _serveur_perdu() -> void:
	if serveur or _fermeture or etat in [Connexion.INCOMPATIBLE, Connexion.REMPLACEE]:
		return
	if etat != Connexion.CONNECTE:
		# Coupure d'une tentative en cours : même traitement qu'un échec.
		_fermer_transport()
		_echec_connexion()
		return
	if engage:
		tentative = 0
		_passer(Connexion.RECONNEXION)
		_fermer_transport()
		_prochaine_tentative = 0.0
		statut.emit("Connexion perdue")
	else:
		_fermer_transport()
		_passer(Connexion.HORS_LIGNE)
		statut.emit("Serveur déconnecté.")


func _passer(nouvel_etat: Connexion) -> void:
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
			tentative = 0
			_passer(Connexion.CONNECTE)
			_sauver()
			statut.emit("Connecté")
		"refus":
			if d.get("raison") == "version":
				_incompatible()
				return
		"remplace":
			engage = false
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
