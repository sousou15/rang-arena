extends "res://arena/menu.gd"
## Interactions du menu (v0.6.5).
## Sans compte (--sans-compte) : Échap, « Quitter sans enregistrer ? »,
## confirmation avant de quitter, erreurs à côté des champs, notifications,
## chargement (plein écran et bouton), accueil option A et nouvel en-tête.
## Avec compte (--api=… --email=…) : erreurs de connexion sous les champs,
## écran de chargement de la connexion, accueil avec Historique et Amis.
## --captures=<dossier> enregistre des captures (lancer sous un affichage).

var captures := ""
var email := ""
var echecs := 0

func verifier(ok: bool, quoi: String) -> void:
	print(("PASS " if ok else "FAIL ") + quoi)
	if not ok:
		echecs += 1

func capture(nom: String, attente := 0.8) -> void:
	if not captures:
		return
	await get_tree().create_timer(attente).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(captures.path_join(nom + ".png"))

func echap() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	_input(e)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--captures="):
			captures = arg.substr(11)
		elif arg.begins_with("--email="):
			email = arg.substr(8)
	super._ready()
	get_viewport().warp_mouse(Vector2(1910, 1070))
	await get_tree().create_timer(0.5).timeout
	if Api.actif:
		await compte()
		print("INTERACTIONS : OK" if echecs == 0 else "INTERACTIONS : %d échec(s)" % echecs)
		get_tree().quit(1 if echecs else 0)
		return
	await composants()
	await accueil_et_entete()
	await creation_et_echap()
	await sorts()
	await quitter_le_jeu()
	print("INTERACTIONS : OK" if echecs == 0 else "INTERACTIONS : %d échec(s)" % echecs)
	get_tree().quit(1 if echecs else 0)

func composants() -> void:
	# Écran de chargement : invisible s'il se ferme avant le délai.
	var rapide := EcranChargement.ouvrir(self, "Rapide")
	await get_tree().create_timer(0.1).timeout
	verifier(rapide._fond.modulate.a < 0.01, "chargement court : rien n'apparaît")
	rapide.fermer()
	ouvrir_chargement("Connexion au salon…")
	await get_tree().create_timer(0.7).timeout
	verifier(chargement_ouvert() and ecran_chargement._fond.modulate.a > 0.9, "écran de chargement affiché après le délai")
	ouvrir_chargement("Partie trouvée")
	verifier(ecran_chargement._libelle.text == "Partie trouvée", "texte du chargement modifiable")
	await capture("chargement", 0.3)
	fermer_chargement()
	verifier(not chargement_ouvert(), "fermeture du chargement")
	await get_tree().create_timer(0.3).timeout

	# Bouton en chargement : grisé, texte d'attente, état rendu à la fin.
	var b := Button.new()
	b.text = "Créer"
	b.size = Vector2(300, 70)
	add_child(b)
	IndicateurChargement.demarrer(b, "Création…")
	verifier(b.disabled and b.text.strip_edges() == "Création…" and b.has_node("FioleChargement"), "bouton en chargement grisé")
	IndicateurChargement.arreter(b)
	verifier(not b.disabled and b.text == "Créer" and not IndicateurChargement.en_cours(b), "bouton rendu après chargement")
	b.queue_free()

	# Notifications : empilées, au plus MAXIMUM.
	for i in 6:
		notifier("Message %d" % i)
	verifier(notifications.nombre() == Notifications.MAXIMUM and notifications.dernier_texte() == "Message 5", "notifications limitées et dans l'ordre")

func accueil_et_entete() -> void:
	afficher("Accueil")
	for n in ["SalonAmis", "Entrainement", "PreparerSorts", "Caracteristiques", "ChangerPersonnage"]:
		verifier(interface.find_child(n, true, false) != null, "accueil : bouton " + n)
	verifier(interface.find_child("Historique", true, false) == null, "accueil local : pas d'historique")
	for n in ["OngletAccueil", "OngletPersonnages", "OngletSorts", "OngletSalons", "Paramètres", "Quitterlejeu"]:
		verifier(interface.find_child(n, true, false) != null, "en-tête : " + n)
	verifier(not statut_label.text.contains("Message"), "la barre d'état ne garde que les connexions")
	await capture("accueil", 1.5)
	interface.find_child("ChangerPersonnage", true, false).pressed.emit()
	verifier(onglet == "Création", "Changer de personnage : vers Mes personnages (création si vide)")

func creation_et_echap() -> void:
	# Création sans modification : on part sans question.
	afficher("Accueil")
	verifier(onglet == "Accueil" and not is_instance_valid(fenetre_ouverte), "création intacte : départ sans confirmation")

	# Erreur de nom à côté du champ, la page ne change pas.
	afficher("Personnages")
	await valider_creation()
	verifier(onglet == "Création" and ErreurChamp.a_erreur(nom_edit), "nom vide : erreur sous le champ")
	await capture("erreur_champ", 0.4)
	nom_edit.text = "B"
	nom_edit.text_changed.emit("B")
	verifier(not ErreurChamp.a_erreur(nom_edit), "erreur effacée à la saisie")

	# Modification puis tentative de départ : confirmation, Rester garde tout.
	_choisir_classe("farba")
	creation.nom = "Brasier"
	afficher("Accueil")
	verifier(onglet == "Création" and is_instance_valid(fenetre_ouverte), "création modifiée : « Quitter sans enregistrer ? »")
	await capture("quitter_sans_enregistrer", 0.4)
	echap()
	verifier(onglet == "Création" and not is_instance_valid(fenetre_ouverte) and creation.classe == "farba", "Échap ferme la fenêtre sans changer de page")
	echap()
	verifier(onglet == "Création", "Échap sans fenêtre : reste sur la page")
	interface.find_child("OngletSalons", true, false).pressed.emit()
	(fenetre_ouverte.get_node("Annuler") as Button).pressed.emit()
	verifier(onglet == "Création" and creation.nom == "Brasier", "Rester : modifications conservées")
	interface.find_child("OngletSalons", true, false).pressed.emit()
	(fenetre_ouverte.get_node("Confirmer") as Button).pressed.emit()
	verifier(onglet == "Salons" and creation.is_empty(), "Quitter : départ et création abandonnée")

	# Création réussie : retour sur Mes personnages sans question.
	ouvrir_creation()
	creation.nom = "Brasier"
	await valider_creation()
	verifier(onglet == "Personnages" and profils.size() == 1 and not is_instance_valid(fenetre_ouverte), "création réussie : retour sur Mes personnages")
	await capture("notification", 0.3)

	# Couleurs modifiées non enregistrées.
	modifier_couleurs()
	_choisir_zone(1)
	creation_picker.color = Color("#3AA7E0")
	_couleur_modifiee(creation_picker.color)
	interface.find_child("OngletAccueil", true, false).pressed.emit()
	verifier(is_instance_valid(fenetre_ouverte) and onglet == "Création", "couleurs modifiées : confirmation")
	(fenetre_ouverte.get_node("Confirmer") as Button).pressed.emit()
	verifier(onglet == "Accueil" and profil.couleurs.get("color_2", "#FFFFFF") == "#FFFFFF", "Quitter : couleurs non enregistrées")

	# Fenêtre d'adversaire : Échap la ferme.
	choisir_adversaire()
	verifier(is_instance_valid(fenetre_ouverte), "fenêtre d'adversaire ouverte")
	echap()
	verifier(onglet == "Accueil" and not is_instance_valid(fenetre_ouverte), "Échap ferme la fenêtre d'adversaire")

func sorts() -> void:
	afficher("Sorts")
	var avant: Array = profil.communs.duplicate()
	equip(profil.communs[0])
	afficher("Personnages")
	verifier(onglet == "Sorts" and is_instance_valid(fenetre_ouverte), "sorts communs modifiés : confirmation")
	(fenetre_ouverte.get_node("Confirmer") as Button).pressed.emit()
	verifier(onglet == "Personnages" and profil.communs == avant, "Quitter : sorts d'origine rendus")
	afficher("Sorts")
	afficher("Accueil")
	verifier(onglet == "Accueil", "sorts intacts : départ sans confirmation")

func quitter_le_jeu() -> void:
	interface.find_child("Quitterlejeu", true, false).pressed.emit()
	verifier(is_instance_valid(fenetre_ouverte) and fenetre_ouverte.get_node_or_null("Confirmer") != null, "Quitter le jeu : confirmation")
	await capture("confirmation_quitter", 0.4)
	(fenetre_ouverte.get_node("Annuler") as Button).pressed.emit()
	verifier(not is_instance_valid(fenetre_ouverte) and onglet == "Accueil", "Annuler : le jeu reste ouvert")

func patienter(cond: Callable, max_s := 20.0) -> bool:
	var t := 0.0
	while not cond.call() and t < max_s:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return cond.call()

## Une seule connexion réussie et un seul échec : la limite de l'API est de
## 12 connexions par heure et par compte.
func compte() -> void:
	verifier(onglet == "Connexion", "sans session : page de connexion")
	email_edit.text = ""
	await valider_connexion()
	verifier(ErreurChamp.a_erreur(email_edit) and ErreurChamp.a_erreur(mdp_edit), "champs vides : erreurs sous l'email et le mot de passe")
	email_edit.text = "pas-une-adresse"
	mdp_edit.text = "x"
	await valider_connexion()
	verifier(ErreurChamp.texte(email_edit) == "Adresse email invalide.", "email mal formé : erreur sous l'email")
	email_edit.text = email
	mdp_edit.text = "MauvaisMotDePasse1!"
	await valider_connexion()
	verifier(onglet == "Connexion" and ErreurChamp.texte(mdp_edit) == "Email ou mot de passe incorrect.", "mauvais mot de passe : erreur sous le champ")
	verifier(not chargement_ouvert() and not IndicateurChargement.en_cours(connexion_bouton), "échec : chargement fermé, bouton rendu")
	await capture("connexion_erreur", 0.4)
	mdp_edit.text = "RangTest123!"
	valider_connexion()
	verifier(chargement_ouvert(), "connexion : écran de chargement")
	await get_tree().create_timer(0.5).timeout
	await capture("connexion_chargement", 0.0)
	await patienter(func(): return onglet != "Connexion")
	verifier(onglet == "Accueil" and not chargement_ouvert(), "connecté : accueil, chargement fermé")
	verifier(interface.find_child("Historique", true, false) != null and interface.find_child("Amis", true, false) != null, "accueil compte : Historique et Amis")
	await capture("accueil_compte", 1.5)
