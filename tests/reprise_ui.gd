extends "res://arena/menu.gd"
# ENet réel, fin de chargement des personnages contrôlée par le test.
signal personnages_recus
var role := ""
var phase := ""
var dossier := ""
var reprise := false
var pret_envoye := false
var fini := false

func charger_personnages() -> void:
	await personnages_recus

func _ready() -> void:
	if "--etat-ui" in OS.get_cmdline_user_args():
		_verifier_etats()
		return
	super._ready()
	var args := OS.get_cmdline_user_args()
	role = args[2]
	phase = args[3]
	dossier = args[4]
	reprise = args.has("reprise")
	if reprise:
		Api.actif = true
		Api.etat = Api.Etat.CONNECTE
		onglet = "Connexion"
		_statut("Connexion…")
		_compte_change()
		return
	profil.nom = role
	profil.classe = "lieur" if role == "Invite" else "flambeur"
	await get_tree().process_frame
	if role == "Hote":
		lancer("creer")
	else:
		while not FileAccess.file_exists(dossier + "/code"):
			await get_tree().create_timer(0.1).timeout
		lancer("rejoindre",FileAccess.get_file_as_string(dossier + "/code"))

func _message(type: String,d: Dictionary) -> void:
	super._message(type,d)
	if fini:
		return
	if type == "salon":
		if reprise:
			if phase == "salon":
				_verifier()
			return
		if role == "Hote":
			FileAccess.open(dossier + "/code",FileAccess.WRITE).store_string(d.code)
		if phase == "salon":
			if d.membres.size() == 2:
				_verifier()
			return
		if not pret_envoye:
			pret_envoye = true
			Reseau.envoyer("pret")
		if role == "Hote" and d.membres.size() == 2 and d.membres.values().all(func(m): return m.pret):
			Reseau.envoyer("demarrer")
	if type == "combat":
		if d.phase == EtatCombat.Phase.PLACEMENT:
			if phase == "placement":
				_verifier()
			elif Reseau.identite not in d.prets:
				Reseau.envoyer_action_combat(d.id,"pret",Vector2i.ZERO,-1)
		elif d.phase == EtatCombat.Phase.COMBAT and phase == "combat":
			_verifier()

func _verifier() -> void:
	fini = true
	var fichier := dossier + "/" + role
	if not reprise:
		FileAccess.open(fichier,FileAccess.WRITE).store_string(str(Reseau.identite))
		return
	await get_tree().process_frame
	personnages_recus.emit()
	await get_tree().process_frame
	var ok := str(Reseau.identite) == FileAccess.get_file_as_string(fichier)
	if phase == "salon":
		ok = ok and onglet == "Salon" and interface.visible
	else:
		ok = ok and is_instance_valid(combat) and combat.is_visible_in_tree() and not interface.visible
	print("PASS " if ok else "FAIL ", role, " ", phase, " menu=", interface.visible, " page=", onglet)
	get_tree().quit(0 if ok else 1)

# Avec un dossier utilisateur temporaire uniquement (voir reprise_ui.sh).
func _verifier_etats() -> void:
	Api.actif = true
	super._ready()
	Api._passer(Api.Etat.CONNEXION)
	# l'écran de connexion n'a plus de barre d'état ; la session
	# reprise se voit sur le bouton « Se connecter ».
	var ok := onglet == "Connexion" and interface.find_child("BarreEtat", true, false) == null \
		and IndicateurChargement.en_cours(connexion_bouton)
	Api.compte = {"username":"Demo","discriminator":1}
	Api._passer(Api.Etat.CONNECTE)
	personnages_recus.emit()
	ok = ok and onglet == "Accueil" and texte_statut().contains("Compte connecté")
	# Depuis la v0.6.3, le compte connecté ouvre aussi la connexion permanente
	# au serveur de jeu (amis, présence) : son état suit, quel qu'il soit.
	ok = ok and texte_statut().contains("Serveur de jeu · ") and statut.is_empty()
	Reseau.jeton = Protocole.nouveau_jeton()
	Reseau.session_locale.enregistrer(Reseau.jeton,"127.0.0.1",7777,true)
	Reseau.reprendre_partie("test")
	ok = ok and bandeau.visible and bandeau._titre.text == "Reprise de session"
	_menu_hors_ligne()
	var sauve := Reseau.session_locale.charger()
	ok = ok and sauve.get("engage",true) == false and sauve.get("jeton") == Reseau.jeton
	ok = ok and not bandeau.visible and not Reseau.en_reconnexion()
	for classe in ["lieur","siphon","lumpen","farba"]:
		var sorts := CatalogueArena.classe(classe).sorts
		ok = ok and sorts.size() == 6
		for sort in sorts:
			# v0.6.6 : icônes recadrées à 160 px avec un cadre uniforme.
			ok = ok and sort.icone != null and sort.icone.get_size() == Vector2(160,160)
	print("PASS ETATS" if ok else "FAIL ETATS")
	get_tree().quit(0 if ok else 1)
