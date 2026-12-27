extends "res://arena/menu.gd"
# Amis de bout en bout (API et serveur de jeu réels), piloté par tests/e2e_comptes.sh.
#   --mode=hote   : envoie la demande, attend la présence, invite (création du salon)
#   --mode=invite : accepte la demande, reçoit l'invitation, rejoint le salon
# --email=… --dossier=/tmp/… (échange du Nom#0000 de l'invité)
# v0.6.7.1 : l'invité se déconnecte puis se reconnecte au compte dans le salon ;
# il doit revoir l'hôte « en salon » (fichier reco_fini pour libérer l'hôte).

const MOT_DE_PASSE := "RangTest123!"

var mode := ""
var dossier := "/tmp/rang_e2e"
var ami := ""
var vu := {}
var email := ""


func _ready() -> void:
	super._ready()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.get_slice("=", 1)
		if a.begins_with("--email="):
			email = a.get_slice("=", 1)
		if a.begins_with("--dossier="):
			dossier = a.substr(a.find("=") + 1)
	get_tree().create_timer(120).timeout.connect(func(): print("FAIL TIMEOUT ", mode, " ", vu); get_tree().quit(1))
	var erreur: String = await Api.connexion(email, MOT_DE_PASSE, false)
	if erreur:
		print("FAIL CONNEXION ", erreur)
		get_tree().quit(1)
		return
	while not profil.get("id", "") or not Reseau.connecte():
		await get_tree().create_timer(0.2).timeout
	print("PASS LOBBY ", Api.nom_public(), " connecté au serveur de jeu depuis le menu")
	if mode == "lobby":
		_surveiller_lobby()
		return
	if mode == "invite":
		FileAccess.open(dossier.path_join("tag_ami"), FileAccess.WRITE).store_string(Api.nom_public())
		_accepter()
	else:
		while not FileAccess.file_exists(dossier.path_join("tag_ami")):
			await get_tree().create_timer(0.2).timeout
		var r: Dictionary = await Api.demander_ami(FileAccess.get_file_as_string(dossier.path_join("tag_ami")))
		if r.ok:
			ami = str(r.data.account_id)
			Reseau.envoyer("amis_maj", {"compte": ami})
			print("PASS DEMANDE ", r.data.status)
		elif r.code == 409:
			var liste: Dictionary = await Api.amis()
			ami = str(liste.data.friends.filter(func(f): return f.display_name == FileAccess.get_file_as_string(dossier.path_join("tag_ami")))[0].account_id)
			print("PASS DEMANDE déjà amis")
			_message("ami", {"compte": ami, "etat": amis_panneau.presence(ami)})
		else:
			print("FAIL DEMANDE ", Api.message(r, "ami"))
			get_tree().quit(1)


## Serveur de jeu arrêté puis relancé pendant que le joueur est au menu :
## reconnexion discrète (pas de bandeau), nouveau ticket, retour connecté.
func _surveiller_lobby() -> void:
	FileAccess.open(dossier.path_join("lobby_pret"), FileAccess.WRITE).store_string("1")
	while Reseau.etat != Reseau.Connexion.RECONNEXION:
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(1.0).timeout
	print("PASS COUPURE_DISCRETE" if not bandeau.visible and onglet == "Accueil"
		else "FAIL COUPURE bandeau=%s onglet=%s" % [bandeau.visible, onglet])
	print("STATUT ", texte_statut())
	while not Reseau.connecte():
		await get_tree().create_timer(0.2).timeout
	print("PASS LOBBY_RETABLI tentatives=%d" % Reseau.tentative)
	get_tree().quit(0)


## L'invité attend la demande dans sa cloche puis l'accepte.
func _accepter() -> void:
	for essai in 60:
		var r: Dictionary = await Api.amis()
		if r.ok and not r.data.incoming.is_empty():
			var compte := str(r.data.incoming[0].account_id)
			ami = compte
			await Api.accepter_ami(compte)
			Reseau.envoyer("amis_maj", {"compte": compte})
			print("PASS ACCEPTATION")
			return
		if r.ok and not r.data.friends.is_empty():
			ami = str(r.data.friends[0].account_id)
			print("PASS ACCEPTATION déjà amis")
			return
		await get_tree().create_timer(1.0).timeout


func _message(type: String, d: Dictionary) -> void:
	super._message(type, d)
	match type:
		"amis", "ami":
			if mode == "hote" and ami and amis_panneau.presence(ami) == "en_ligne" and not vu.has("presence"):
				vu.presence = true
				print("PASS PRESENCE en ligne")
				inviter_ami(ami)
			if mode == "hote" and ami and amis_panneau.presence(ami) == "en_salon" and vu.has("rejoint"):
				_fin_hote()
		"invitation":
			print("PASS INVITATION de ", d.de)
			rejoindre_invitation(d.code)
		"salon":
			if d.membres.size() == 2:
				if mode == "invite" and not vu.has("salon"):
					vu.salon = true
					print("PASS SALON_AMI")
					_reconnexion_dans_le_salon()
				elif not vu.has("rejoint"):
					vu.rejoint = true
					print("PASS AMI_REJOINT")
					if amis_panneau.presence(ami) == "en_salon":
						_fin_hote()
		"refus":
			print("REFUS ", d.get("message"))


## L'hôte reste dans le salon jusqu'à la fin du test de reconnexion de l'invité.
func _fin_hote() -> void:
	if vu.has("fin"):
		return
	vu.fin = true
	print("PASS PRESENCE en salon")
	for i in 150:
		if FileAccess.file_exists(dossier.path_join("reco_fini")):
			break
		await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)


## Déconnexion puis reconnexion du compte sans quitter le salon : la connexion
## au serveur de jeu reste ouverte, la présence de l'hôte doit revenir.
func _reconnexion_dans_le_salon() -> void:
	await get_tree().create_timer(1.0).timeout
	await Api.deconnexion()
	await get_tree().create_timer(1.0).timeout
	var erreur: String = await Api.connexion(email, MOT_DE_PASSE, false)
	var presence := ""
	for i in 50:
		presence = amis_panneau.presence(ami)
		if presence == "en_salon":
			break
		await get_tree().create_timer(0.2).timeout
	print("PASS RECO_SALON" if presence == "en_salon" and not salon.is_empty() and not erreur
		else "FAIL RECO_SALON presence=%s salon=%s erreur=%s" % [presence, not salon.is_empty(), erreur])
	FileAccess.open(dossier.path_join("reco_fini"), FileAccess.WRITE).store_string("1")
	get_tree().quit(0)
