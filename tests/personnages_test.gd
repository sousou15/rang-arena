extends "res://arena/menu.gd"
## Écrans Personnages et Création (v0.6.4), joués de bout en bout.
##
## Sans compte (--sans-compte) : profils locaux, création, sélection, couleurs.
## Avec compte (--api=… --email=…) : mêmes écrans contre l'API réelle ; les
## personnages de test sont supprimés à la fin.
## --captures=<dossier> enregistre des captures (lancer sous un affichage).

var captures := ""
var email := ""
var echecs := 0

func verifier(ok: bool, quoi: String) -> void:
	print(("PASS " if ok else "FAIL ") + quoi)
	if not ok:
		echecs += 1

func capture(nom: String) -> void:
	if not captures:
		return
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(captures.path_join(nom + ".png"))

func patienter(cond: Callable, max_s := 20.0) -> bool:
	var t := 0.0
	while not cond.call() and t < max_s:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return cond.call()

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
	else:
		await local()
	print("PERSONNAGES : OK" if echecs == 0 else "PERSONNAGES : %d échec(s)" % echecs)
	get_tree().quit(1 if echecs else 0)

func local() -> void:
	afficher("Personnages")
	verifier(onglet == "Création" and creation.mode == "nouveau", "aucun personnage : Personnages ouvre la création")
	verifier(is_instance_valid(creation_scene) and creation_scene.classe != null, "scène 3D de l'îlot installée")
	await capture("creation_vide")
	creation.nom = "Brasier"
	creation_picker.color = Color("#E0453A")
	_couleur_modifiee(creation_picker.color)
	await valider_creation()
	verifier(onglet == "Personnages" and profils.size() == 1, "premier personnage local créé")
	verifier(profil.classe == "flambeur" and profil.couleurs.color_1 == "#E0453A", "classe et couleur 1 enregistrées")
	ouvrir_creation()
	_choisir_classe("farba")
	verifier(creation.classe == "farba" and onglet == "Création", "choix de la classe Farba")
	await capture("creation_farba")
	_nom_aleatoire()
	verifier(nom_edit.text == creation.nom and creation.nom != "", "dé : nom au hasard dans le champ")
	creation.nom = "Mordane"
	await valider_creation()
	verifier(profils.size() == 2 and profil.nom == "Mordane", "second personnage local créé")
	await capture("personnages_local")
	creation = {}
	ouvrir_creation()
	creation.nom = "Mordane"
	creation.classe = "farba"
	await valider_creation()
	verifier(profils.size() == 2 and onglet == "Création", "doublon nom + classe refusé")
	selectionner_profil(profils[0])
	verifier(profil.nom == "Brasier" and profil.classe == "flambeur", "sélection : la classe ne change pas")
	modifier_couleurs()
	verifier(creation.mode == "couleurs" and creation.classe == "flambeur" and creation.nom == "Brasier", "mode couleurs sur le personnage existant")
	_choisir_zone(2)
	creation_picker.color = Color("#3AA7E0")
	_couleur_modifiee(creation_picker.color)
	await capture("couleurs_local")
	_reinitialiser_couleur()
	verifier(creation.couleurs.color_3 == creation.initiales.color_3, "réinitialiser rend la couleur de départ")
	creation_picker.color = Color("#3AA7E0")
	_couleur_modifiee(creation_picker.color)
	await valider_creation()
	var relu: Array = JSON.parse_string(FileAccess.get_file_as_string(SAUVEGARDE))
	var brasier: Array = relu.filter(func(f): return f.nom == "Brasier")
	verifier(relu.size() == 2 and brasier[0].couleurs.color_3 == "#3AA7E0", "couleurs relues depuis la sauvegarde locale")

func compte() -> void:
	var erreur: String = await Api.connexion(email, "RangTest123!", false)
	verifier(erreur == "", "connexion " + email)
	await patienter(func(): return onglet != "Connexion")
	var avant := profils.size()
	if avant >= MAX_PERSONNAGES - 1:
		verifier(false, "le compte de test a déjà trop de personnages")
		return
	afficher("Personnages")
	verifier(onglet == ("Création" if avant == 0 else "Personnages"), "page d'arrivée selon les personnages du compte")
	var suffixe := "%d" % (Time.get_unix_time_from_system() as int % 100000)
	ouvrir_creation()
	_choisir_classe("flambeur")
	creation.nom = "TestA" + suffixe
	await valider_creation()
	await patienter(func(): return onglet == "Personnages")
	var a: Dictionary = profil.duplicate(true)
	verifier(profils.size() == avant + 1 and a.nom == "TestA" + suffixe and a.classe == "flambeur", "création via l'API, personnage sélectionné")
	ouvrir_creation()
	_choisir_classe("siphon")
	await capture("creation_compte_siphon")
	creation.nom = "TestB" + suffixe
	await valider_creation()
	await patienter(func(): return profils.size() == avant + 2)
	verifier(profil.classe == "siphon", "second personnage (Siphon) créé")
	await capture("personnages_compte")
	selectionner_profil(profils.filter(func(f): return f.id == a.id)[0])
	verifier(profil.id == a.id, "sélection d'un autre personnage")
	modifier_couleurs()
	creation_picker.color = Color("#9A5BF0")
	_couleur_modifiee(creation_picker.color)
	await capture("couleurs_compte")
	await valider_creation()
	await patienter(func(): return onglet == "Personnages")
	var r: Dictionary = await Api.personnages()
	var relu: Array = r.data.characters.filter(func(c): return c.id == a.id)
	verifier(relu.size() == 1 and relu[0].colors.color_1 == "#9A5BF0", "couleurs enregistrées dans l'API")
	for f in profils.filter(func(f): return f.nom.ends_with(suffixe)):
		profil = f.duplicate(true)
		await supprimer_personnage()
	verifier(profils.size() == avant, "personnages de test supprimés")
