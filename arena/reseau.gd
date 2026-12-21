extends Node
signal message_recu(type: String, data: Dictionary)
signal statut(texte: String)
const PORT := 7777
var salons := {}
var salon_par_joueur := {}
var comptes := {}
var jetons := {}
var connexions := {}
var absents := {}
var num_combat := 1
var num_joueur := 10
var serveur := false
var identite := 0
var jeton := ""
var hote := "127.0.0.1"
var port := PORT

func _ready() -> void:
	multiplayer.peer_disconnected.connect(_deconnecte)
	multiplayer.connected_to_server.connect(_connecte)
	multiplayer.connection_failed.connect(func(): statut.emit("Connexion impossible : vérifier le serveur et le port."))
	multiplayer.server_disconnected.connect(func(): statut.emit("Serveur déconnecté. Reconnexion possible."))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=",1))
	if "--serveur" in OS.get_cmdline_user_args():
		serveur = true
		var peer := ENetMultiplayerPeer.new()
		var erreur := peer.create_server(port, 64)
		if erreur != OK:
			push_error("Port UDP %d indisponible (%s)." % [port,error_string(erreur)])
			get_tree().quit(1)
			return
		multiplayer.multiplayer_peer = peer
		print("Rang Arena serveur UDP %d" % port)
	else:
		# Jeton conservé durant la session, y compris si le réseau tombe.
		jeton = Crypto.new().generate_random_bytes(24).hex_encode()

func rejoindre(adresse: String) -> void:
	if serveur:
		return
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	hote = adresse.strip_edges()
	var peer := ENetMultiplayerPeer.new()
	var erreur := peer.create_client(hote,port)
	if erreur != OK:
		statut.emit(error_string(erreur))
		return
	multiplayer.multiplayer_peer = peer
	statut.emit("Connexion à %s:%d…" % [hote,port])

func _connecte() -> void:
	commande.rpc_id(1,"bonjour",{"jeton":jeton})

func envoyer(type: String, d := {}) -> void:
	if serveur or multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		statut.emit("Connecte-toi au serveur.")
		return
	commande.rpc_id(1,type,d)

@rpc("authority","call_remote","reliable")
func recevoir(type: String, d: Dictionary) -> void:
	if type == "bonjour":
		identite = d.id
		statut.emit("Connecté")
	message_recu.emit(type,d)

func _envoyer(id: int, type: String, d: Dictionary) -> void:
	var pair: int = connexions.get(id,0)
	if pair > 1 and pair in multiplayer.get_peers():
		var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var distant := transport.get_peer(pair) if transport != null else null
		if distant != null and distant.get_state() == ENetPacketPeer.STATE_CONNECTED:
			recevoir.rpc_id(pair,type,d)

func _refus(id: int, message: String) -> void:
	_envoyer(id,"refus",{"message":message})

@rpc("any_peer","call_remote","reliable")
func commande(type: String, d: Dictionary) -> void:
	if not serveur:
		return
	var pair := multiplayer.get_remote_sender_id()
	if type == "bonjour":
		if comptes.has(pair):
			_envoyer(comptes[pair],"bonjour",{"id":comptes[pair]})
			return
		var token: Variant = d.get("jeton")
		if not token is String or token.length() != 48:
			return
		var id: int = jetons.get(token,0)
		if id == 0:
			id = num_joueur
			num_joueur += 1
			jetons[token] = id
		if connexions.has(id):
			return
		comptes[pair] = id
		connexions[id] = pair
		absents.erase(id)
		_envoyer(id,"bonjour",{"id":id})
		if salon_par_joueur.has(id):
			var s: Dictionary = salons[salon_par_joueur[id]]
			_diffuser_salon(s)
			if s.combat != null:
				_diffuser_combat(s)
		return
	if not comptes.has(pair):
		return
	var id: int = comptes[pair]
	if type in ["creer","rejoindre","entrainement"]:
		if salon_par_joueur.has(id):
			_refus(id,"Quitte d’abord ton salon.")
			return
		if not d.get("fiche") is Dictionary or not CatalogueArena.fiche_valide(d.fiche):
			_refus(id,"Personnage ou sorts invalides.")
			return
		var s: Dictionary
		if type == "rejoindre":
			var code := str(d.get("code","")).strip_edges().to_upper()
			if not salons.has(code):
				_refus(id,"Salon introuvable.")
				return
			s = salons[code]
			if s.combat != null or s.membres.size() >= 10:
				_refus(id,"Salon complet ou combat en cours.")
				return
		else:
			var code := "%06X" % (randi() % 16777216)
			while salons.has(code):
				code = "%06X" % (randi() % 16777216)
			s = {"code":code,"hote":id,"membres":{},"combat":null}
			salons[code] = s
		var equipe := 0 if _effectif(s,0) <= _effectif(s,1) else 1
		if _effectif(s,equipe) >= 5:
			_refus(id,"Équipes complètes.")
			return
		var fiche: Dictionary = d.fiche.duplicate(true)
		fiche.nom = fiche.nom.strip_edges()
		fiche.equipe = equipe
		fiche.pret = false
		s.membres[id] = fiche
		salon_par_joueur[id] = s.code
		if type == "entrainement":
			s.membres[-1] = {"nom":"Entraînement","classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":1,"pret":true}
			_demarrer(s)
		else:
			_diffuser_salon(s)
		return
	if not salon_par_joueur.has(id):
		return
	var s: Dictionary = salons[salon_par_joueur[id]]
	var combat: InstanceCombatMMO = s.combat
	if type == "quitter":
		if combat != null and combat.etat.phase != EtatCombat.Phase.TERMINE:
			combat.retirer(id,Time.get_ticks_msec())
			_diffuser_combat(s)
		_quitter(id,s)
		return
	if type == "action":
		if combat == null or not d.get("cellule") is Vector2i or not d.get("index") is int or not d.get("action") is String:
			return
		if combat.action(id,d.action,d.cellule,d.index,Time.get_ticks_msec()):
			_diffuser_combat(s)
		else:
			_refus(id,"Action indisponible.")
		return
	if type == "retour":
		if combat != null and combat.etat.phase == EtatCombat.Phase.TERMINE:
			s.combat = null
			for f in s.membres.values():
				f.pret = false
			_diffuser_salon(s)
		elif combat == null:
			_diffuser_salon(s)
		return
	if combat != null:
		return
	match type:
		"equipe":
			var equipe: int = 1 - s.membres[id].equipe
			if _effectif(s,equipe) < 5:
				s.membres[id].equipe = equipe
				s.membres[id].pret = false
		"pret":
			s.membres[id].pret = not s.membres[id].pret
		"demarrer":
			if id == s.hote:
				_demarrer(s)
				return
		"chat":
			var message := str(d.get("message","")).strip_edges().substr(0,160)
			if not message.is_empty():
				for j in s.membres:
					_envoyer(j,"chat",{"message":s.membres[id].nom + " : " + message})
			return
	_diffuser_salon(s)

func _effectif(s: Dictionary,equipe: int) -> int:
	var n := 0
	for f in s.membres.values():
		n += int(f.equipe == equipe)
	return n

func _demarrer(s: Dictionary) -> void:
	if _effectif(s,0) != _effectif(s,1) or _effectif(s,0) == 0:
		_refus(s.hote,"Il faut deux équipes de même taille.")
		return
	for id in s.membres:
		if not s.membres[id].pret or (id > 0 and not connexions.has(id)):
			if s.membres.has(-1):
				s.membres[id].pret = true
			else:
				_refus(s.hote,"Tous les joueurs doivent être prêts et connectés.")
				return
	var c := InstanceCombatMMO.new()
	c.id = num_combat
	num_combat += 1
	if not c.initialiser(s.membres,Time.get_ticks_msec()):
		_refus(s.hote,"Placement invalide.")
		return
	s.combat = c
	_diffuser_combat(s)

func _diffuser_salon(s: Dictionary) -> void:
	var d := {"code":s.code,"hote":s.hote,"membres":s.membres}
	if s.combat != null:
		return
	for id in s.membres:
		_envoyer(id,"salon",d)

func _diffuser_combat(s: Dictionary) -> void:
	var d: Dictionary = s.combat.instantane(Time.get_ticks_msec())
	for id in s.membres:
		_envoyer(id,"combat",d)

func _quitter(id: int,s: Dictionary) -> void:
	salon_par_joueur.erase(id)
	s.membres.erase(id)
	_envoyer(id,"sortie",{})
	var humains := []
	for j in s.membres:
		if j > 0:
			humains.append(j)
	if humains.is_empty():
		salons.erase(s.code)
		return
	if s.hote == id:
		s.hote = humains[0]
	_diffuser_salon(s)

func _deconnecte(pair: int) -> void:
	if not serveur or not comptes.has(pair):
		return
	var id: int = comptes[pair]
	comptes.erase(pair)
	connexions.erase(id)
	absents[id] = Time.get_ticks_msec() + 60000

func _process(_delta: float) -> void:
	if not serveur:
		return
	var maintenant := Time.get_ticks_msec()
	for id in absents.keys():
		if maintenant >= absents[id]:
			absents.erase(id)
			if salon_par_joueur.has(id):
				var s: Dictionary = salons[salon_par_joueur[id]]
				if s.combat != null:
					s.combat.retirer(id,maintenant)
					_diffuser_combat(s)
				_quitter(id,s)
	for s in salons.values():
		if s.combat != null and s.combat.actualiser(maintenant):
			_diffuser_combat(s)

func envoyer_action_combat(_id: int,type: String,cellule: Vector2i,index: int) -> void:
	envoyer("action",{"action":type,"cellule":cellule,"index":index})
