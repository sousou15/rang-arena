extends "res://arena/menu.gd"
## Écran de connexion animé, sans API ni réseau :
## godot --headless --path . res://tests/connexion_test.tscn -- --sans-compte
## Présentation (pas de théâtre, d'en-tête ni de barre d'état), icônes et
## infobulles, animations coupées sans lecteur vidéo, œil, Entrée, liens,
## F10, cinématique simulée (Échap la passe une fois, un seul accueil),
## média absent.

var echecs := 0
var accueils := 0

func verifier(ok: bool, quoi: String) -> void:
	print(("PASS " if ok else "FAIL ") + quoi)
	if not ok:
		echecs += 1

func afficher(nom: String, force := false) -> void:
	if nom == "Accueil":
		accueils += 1
	super.afficher(nom, force)

func touche_clavier(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	_input(e)

func lecteurs() -> Array:
	return find_children("*", "VideoStreamPlayer", true, false)

func _ready() -> void:
	Api.actif = false
	super._ready()
	Preferences.options.animations_connexion = true
	afficher("Connexion", true)
	await get_tree().process_frame
	var e := ecran_connexion
	verifier(is_instance_valid(e) and email_edit == e.email_edit and mdp_edit == e.mdp_edit and connexion_bouton == e.bouton,
		"écran : champs et bouton reliés au menu")
	verifier(interface.find_child("BarreEtat", true, false) == null and interface.find_child("Entete", true, false) == null,
		"écran : ni barre d'état ni en-tête")
	verifier(interface.get_child_count() == 1, "écran : rien d'autre que l'écran animé (ni théâtre ni panneau)")
	verifier(e.find_child("Attente", true, false) is VideoStreamPlayer and (e.attente as VideoStreamPlayer).loop,
		"animations actives : boucle d'attente en lecture")
	verifier(connexion_bouton.triangle_a_droite and connexion_bouton.text == "Se connecter", "bouton : triangle à droite")
	var son: Button = e.find_child("Son", true, false)
	var anim: Button = e.find_child("Animations", true, false)
	var fermer: Button = e.find_child("Fermer", true, false)
	verifier(son.size.x >= 48 and anim.size.y >= 48 and fermer.size.x >= 48, "icônes : zones de clic ≥ 48 px")
	verifier(anim.tooltip_text == "Désactiver les animations" and son.tooltip_text in ["Couper le son", "Activer le son"],
		"icônes : infobulles")
	verifier((anim.get_node("Dessin") as IconeVectorielle).forme == "pause", "animations actives : icône pause")
	# Pause : plus aucun lecteur, choix enregistré.
	anim.pressed.emit()
	await get_tree().process_frame
	verifier(lecteurs().is_empty() and not Preferences.options.animations_connexion, "pause : aucun lecteur vidéo, préférence coupée")
	verifier(anim.tooltip_text == "Activer les animations" and (anim.get_node("Dessin") as IconeVectorielle).forme == "lecture",
		"pause : icône lecture et infobulle")
	var cfg := ConfigFile.new()
	cfg.load(Preferences.FICHIER)
	verifier(cfg.get_value("options", "animations_connexion", true) == false, "pause : choix enregistré dans options.cfg")
	afficher("Connexion", true)
	await get_tree().process_frame
	e = ecran_connexion
	verifier(lecteurs().is_empty(), "animations coupées : aucun lecteur au retour sur l'écran")
	# Son
	var muet: bool = Preferences.options.muet
	son = e.find_child("Son", true, false)
	son.pressed.emit()
	verifier(Preferences.options.muet == not muet and AudioServer.is_bus_mute(0) == Preferences.options.muet, "son : bascule muet")
	son.pressed.emit()
	# Œil
	var oeil: Button = mdp_edit.find_child("Oeil", true, false)
	verifier(mdp_edit.secret, "mot de passe masqué par défaut")
	oeil.pressed.emit()
	verifier(not mdp_edit.secret and oeil.tooltip_text == "Masquer le mot de passe", "œil : affiche le mot de passe")
	oeil.pressed.emit()
	verifier(mdp_edit.secret, "œil : masque à nouveau")
	# Rester connecté
	var case: Button = e.find_child("Souvenir", true, false)
	case.button_pressed = false
	verifier(souvenir == false, "Rester connecté : relié à la session mémorisée")
	case.button_pressed = true
	# Entrée dans l'email : focus sur le mot de passe.
	email_edit.text_submitted.emit("x")
	await get_tree().process_frame
	verifier(mdp_edit.has_focus(), "Entrée dans l'email : focus mot de passe")
	# Liens
	email_edit.text = ""
	_mot_de_passe_oublie()
	verifier(ErreurChamp.a_erreur(email_edit), "mot de passe oublié sans email : erreur sous le champ")
	e.creer_compte.emit()
	await get_tree().process_frame
	verifier(find_children("*", "Label", true, false).any(func(l): return "création de compte" in l.text),
		"créer un compte : notification « pas encore disponible »")
	# F10 : réglages
	touche_clavier(KEY_F10)
	verifier(is_instance_valid(parametres_calque), "F10 : ouvre les paramètres (adresse API)")
	echap()
	await get_tree().process_frame
	# Cinématique simulée, animations actives : Échap la passe, un seul accueil.
	Preferences.options.animations_connexion = true
	afficher("Connexion", true)
	await get_tree().process_frame
	e = ecran_connexion
	var revision := _revision_compte
	var suivi := {"fini": false, "charge": true}
	_derouler_cinematique(revision, suivi)
	verifier(e.en_cinematique, "cinématique : démarrée")
	await get_tree().create_timer(0.6).timeout
	verifier(e.formulaire.modulate.a < 0.05 and e.voile.modulate.a < 0.05, "cinématique : formulaire et ombre effacés")
	verifier(is_instance_valid(e.film) and not is_instance_valid(e.attente), "cinématique : film lancé, boucle libérée")
	touche_clavier(KEY_ESCAPE)
	verifier(e.passe and not is_instance_valid(fenetre_ouverte), "Échap : passe le film sans ouvrir de menu")
	var t := 0.0
	while not suivi.fini and t < 3.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	verifier(suivi.fini, "Échap : le film se termine aussitôt")
	accueils = 0
	_vers_accueil(true)
	await get_tree().process_frame
	verifier(onglet == "Accueil" and accueils == 1, "fin : un seul accueil")
	verifier(lecteurs().is_empty(), "fin : lecteurs vidéo libérés")
	# Animations coupées : fondu du formulaire seulement, aucun lecteur.
	Preferences.options.animations_connexion = false
	afficher("Connexion", true)
	await get_tree().process_frame
	suivi = {"fini": false, "charge": true}
	_derouler_cinematique(_revision_compte, suivi)
	await get_tree().process_frame
	verifier(lecteurs().is_empty(), "animations coupées : aucun lecteur pendant la transition")
	t = 0.0
	while not suivi.fini and t < 3.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	verifier(suivi.fini, "animations coupées : transition courte")
	# Média absent : pas de lecteur, pas de blocage.
	verifier(ecran_connexion._lecteur("absent.ogv", false) == null, "média absent : aucun lecteur créé")
	# Changement de compte pendant le film : annulé.
	Preferences.options.animations_connexion = true
	afficher("Connexion", true)
	await get_tree().process_frame
	suivi = {"fini": false, "charge": false}
	_derouler_cinematique(_revision_compte, suivi)
	_revision_compte += 1
	await get_tree().create_timer(0.3).timeout
	verifier(suivi.fini, "compte changé : cinématique abandonnée")
	Preferences.options.animations_connexion = true
	print("CONNEXION : " + ("OK" if echecs == 0 else "%d ÉCHEC(S)" % echecs))
	get_tree().quit(0 if echecs == 0 else 1)

func echap() -> void:
	touche_clavier(KEY_ESCAPE)
