extends "res://arena/menu.gd"
## Interactions du menu (v0.6.5, écrans refaits en v0.6.6).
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
	await fenetres_modernes()
	await ecrans_v066()
	await parametres_fenetre()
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
	verifier(not texte_statut().contains("Message"), "la barre d'état ne garde que les connexions")
	# v0.6.7 : barre du personnage, nouveautés ; rien du compte en local.
	verifier(interface.find_child("BarrePersonnage", true, false) != null and interface.find_child("Nouveautes", true, false) != null, "accueil 0.6.7 : barre du personnage et nouveautés")
	for n in ["AmisEnLigne", "DernierePartie", "TonCompte"]:
		verifier(interface.find_child(n, true, false) == null, "accueil local : pas de " + n)
	interface.find_child("VoirTout", true, false).pressed.emit()
	verifier(is_instance_valid(fenetre_ouverte) and fenetre_ouverte.find_child("TitreNouveautes", true, false) != null, "Voir tout : fenêtre des nouveautés")
	await capture("v067_nouveautes", 0.5)
	fermer_fenetre()
	interface.find_child("Caracteristiques", true, false).pressed.emit()
	var fiche: Node = get_node_or_null("Fiche")
	verifier(fiche != null and fiche.find_children("Stat_*", "Panel", true, false).size() == 12, "fiche 0.6.7 : 12 tuiles de caractéristiques")
	verifier(fiche != null and fiche.find_child("Bonus", true, false) == null, "fiche hors combat : aucun bonus")
	await capture("v067_fiche", 0.6)
	if fiche:
		fiche.free()
	# Bonus et malus : la tuile montre le total, la base et la pastille.
	var c := CatalogueArena.classe(profil.classe)
	var e := c.creer_entite(Vector2i.ZERO, 0)
	e.retrait_pm = 1
	preload("res://ui/rang/fiche.gd").ouvrir(self, e, c)
	var tuile_pm: Node = get_node("Fiche").find_child("Stat_pm", true, false)
	var pastille_pm: Control = tuile_pm.find_child("Bonus", true, false)
	verifier(pastille_pm != null and pastille_pm.get_child(0).text.begins_with("−1"), "fiche : malus de PM en pastille")
	# v0.8.3 : l'infobulle de la tuile explique la stat et donne le malus.
	tuile_pm.mouse_entered.emit()
	var aide_pm: Node = get_node("Fiche").find_child("Aide", true, false)
	verifier(aide_pm != null and aide_pm.find_child("Texte", true, false).text.contains("1 case") and aide_pm.find_child("Bonus", true, false).text.begins_with("Bonus"), "fiche : infobulle de la tuile avec le malus")
	verifier(tuile_pm.find_child("Total", true, false).text == str(c.creer_entite(Vector2i.ZERO, 0).pm_max - 1), "fiche : total des PM avec le malus")
	get_node("Fiche").free()
	# v0.8.3 : un blanc choisi reste du blanc (#FEFEFE) ; #FFFFFF = couleur d'origine.
	preparer_creation("couleurs")
	afficher("Création")
	creation.zone = 1
	_couleur_modifiee(Color.WHITE)
	verifier(creation.couleurs[COULEURS[1]] == "#FEFEFE", "couleurs : le blanc choisi est enregistré en #FEFEFE")
	_couleur_modifiee(Color.BLACK)
	verifier(creation.couleurs[COULEURS[1]] == "#000000", "couleurs : le noir reste #000000")
	creation.couleurs = creation.initiales.duplicate()
	afficher("Accueil")
	verifier(onglet == "Accueil", "couleurs : retour à l'accueil sans modification")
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

## Fenêtres au style moderne (v0.6.5.1) : panneau arrondi à bordure fine,
## boutons plats, action dangereuse en rouge discret.
func fenetres_modernes() -> void:
	afficher("Accueil")
	choisir_adversaire()
	var cadre: Panel = fenetre_ouverte.get_node_or_null("Cadre")
	var boite := cadre.get_theme_stylebox("panel") as StyleBoxFlat if cadre else null
	verifier(boite != null and boite.corner_radius_top_left == 20 and boite.border_width_top == 1, "fenêtre : panneau moderne arrondi")
	var cartes := fenetre_ouverte.find_children("Adversaire_*", "Button", false, false)
	verifier(cartes.size() == CatalogueArena.CLASSES.size() + 1, "adversaire : une carte par classe + aléatoire")
	await capture("fenetre_adversaire", 0.5)
	fermer_fenetre()

	var profils_avant := profils.duplicate(true)
	var profil_avant := profil.duplicate(true)
	profils = [profil.duplicate(true), {"nom":"Mordane","classe":"farba","communs":CatalogueArena.COMMUNS.slice(0,4),"teinte":Color.WHITE}]
	rejoindre_invitation("ABCDEF")
	var lignes := 0
	for n in fenetre_ouverte.get_children():
		if n is Button and n.name != "Annuler":
			lignes += 1
	verifier(lignes == 2 and fenetre_ouverte.get_node_or_null("Annuler") != null, "choisir un personnage : une ligne par personnage")
	await capture("fenetre_choix_personnage", 0.4)
	echap()
	verifier(not is_instance_valid(fenetre_ouverte) and salon.is_empty(), "choisir un personnage : Échap ferme sans rejoindre")
	profils = profils_avant
	profil = profil_avant

	var invitation := InvitationAmis.new(self)
	add_child(invitation)
	await get_tree().process_frame
	invitation.afficher({"de":"Ami#0042","code":"ABCDEF","duree_ms":60000})
	var style_invitation := invitation._cadre.get_theme_stylebox("panel") as StyleBoxFlat
	verifier(invitation.visible and style_invitation.corner_radius_top_left == 20, "invitation d'ami : popup moderne")
	await capture("invitation_ami", 0.4)
	invitation.queue_free()

## Écrans v0.6.6 : Mes personnages (variante 2), grimoire (option B),
## Salons (option A sans titre), salle d'attente (face à face), pastilles.
func ecrans_v066() -> void:
	var profils_avant := profils.duplicate(true)
	var profil_avant := profil.duplicate(true)
	profils = [{"nom":"Youssef","classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"teinte":Color.WHITE},
		{"nom":"Vorgal","classe":"farba","communs":CatalogueArena.COMMUNS.slice(0,4),"teinte":Color.WHITE}]
	charger_profil(profils[1])
	afficher("Personnages",true)
	var cartes := interface.find_children("Carte_*","Button",true,false)
	var choisie := interface.find_child("Carte_Vorgal",true,false) as Button
	var autre := interface.find_child("Carte_Youssef",true,false) as Button
	verifier(cartes.size() == 2 and choisie.custom_minimum_size.y > autre.custom_minimum_size.y, "personnages : la carte choisie est plus grande")
	var barre := interface.find_child("BarrePersonnage",true,false)
	verifier(barre != null and barre.find_child("Couleurs",false,false) is Button and barre.find_child("Sorts",false,false) is Button \
		and barre.find_child("Jouer",false,false) is BoutonJouer, "personnages : barre avec Couleurs, Sorts et JOUER")
	verifier((barre.find_child("Couleurs",false,false) as Button).tooltip_text == "Couleurs", "personnages : infobulle Couleurs")
	verifier(barre.find_child("Supprimer",false,false) == null, "mode local : pas de corbeille")
	verifier((barre.find_child("NomPersonnage",false,false) as Label).text == "Vorgal", "personnages : nom dans la barre")
	await capture("v066_personnages", 1.2)
	autre.pressed.emit()
	verifier(profil.nom == "Youssef" and onglet == "Personnages", "personnages : clic sur une carte = sélection")

	afficher("Sorts")
	var gauche_p := interface.find_child("SortsClasse",true,false)
	var droite_p := interface.find_child("SortsCommuns",true,false)
	verifier(gauche_p.find_children("Sort_*","Panel",false,false).size() == 6, "grimoire : six sorts de classe")
	verifier(droite_p.find_children("Commun_*","Button",false,false).size() == CatalogueArena.COMMUNS.size(), "grimoire : une carte par sort commun")
	var enreg := interface.find_child("Enregistrer",true,false) as BoutonJouer
	verifier(not enreg.disabled and enreg.text == "Enregistrer", "grimoire : 4 sorts, Enregistrer actif")
	(interface.find_child("Case1",true,false) as Button).pressed.emit()
	enreg = interface.find_child("Enregistrer",true,false) as BoutonJouer
	verifier(profil.communs.size() == 3 and enreg.disabled and enreg.text == "Choisis encore 1 sort", "grimoire : case retirée, Enregistrer grisé avec la raison")
	verifier(interface.find_child("ModificationsNonEnregistrees",true,false) != null, "grimoire : « Modifications non enregistrées »")
	(interface.find_child("Case4",true,false) as Button).pressed.emit()
	verifier(grimoire_cible == 3, "grimoire : case « + » visée")
	var libre: String = ""
	for id in CatalogueArena.COMMUNS:
		if id not in profil.communs:
			libre = id
			break
	(interface.find_child("Commun_"+libre,true,false) as Button).pressed.emit()
	verifier(profil.communs.size() == 4 and profil.communs[3] == libre and grimoire_cible == -1, "grimoire : carte placée dans la case")
	var bulle := interface.find_child("InfobulleSort",true,false) as Control
	verifier(bulle != null and bulle.get_theme_stylebox("panel") is StyleBoxFlat, "infobulle de sort : style plat (sans cadre doré)")
	await capture("v066_grimoire", 0.8)
	abandonner_modifications()
	afficher("Accueil",true)

	afficher("Salons")
	verifier(interface.find_child("Entrainement",true,false) == null and interface.find_child("Coller",true,false) != null, "salons : sans entraînement, avec Coller")
	verifier(interface.find_child("Creer",true,false) is BoutonJouer and interface.find_child("Rejoindre",true,false) is BoutonJouer, "salons : boutons à coins coupés")
	(interface.find_child("ParametresReseau",true,false) as Button).pressed.emit()
	verifier(onglet == "Salons" and is_instance_valid(fenetre_ouverte) and tab_options == 3, "salons : le globe ouvre Paramètres › Général")
	await capture("v066_salons", 0.8)
	echap()

	var membres := {
		10:{"nom":"Moi","classe":"flambeur","equipe":0,"pret":true,"connecte":true},
		11:{"nom":"Luna","classe":"lieur","equipe":0,"pret":false,"connecte":true},
		12:{"nom":"Taboun","classe":"siphon","equipe":1,"pret":true,"connecte":false}}
	Reseau.identite = 10
	salon = {"code":"81BB6B","hote":10,"membres":membres}
	messages.assign(["Luna : Je soigne.","Taboun : [b]test[/b]"])
	afficher("Salon",true)
	var lancer_b := interface.find_child("Lancer",true,false) as BoutonJouer
	var raison := interface.find_child("Raison",true,false) as Label
	verifier(lancer_b.disabled and raison.text.contains("Luna pas prêt") and raison.text.contains("Taboun déconnecté") \
		and raison.text.contains("déséquilibrées"), "salle : LANCER grisé avec la raison écrite")
	verifier((interface.find_child("VS",true,false) as MedaillonVS).format == "2 v 1", "salle : format en direct")
	verifier((interface.find_child("Joueur_Taboun",true,false) as Control).modulate.a < 1.0, "salle : joueur déconnecté grisé")
	verifier(chat_liste.get_child_count() == 2, "salle : discussion affichée")
	await capture("v066_salle", 0.8)
	salon = {}
	messages.clear()
	afficher("Accueil",true)

	verifier(pastille_compte.etat == PastilleEtat.Etat.NEUTRE and pastille_jeu.etat == PastilleEtat.Etat.NEUTRE, "barre d'état : pastilles grises hors ligne")
	verifier(nom_clavier(KEY_ESCAPE) == "Échap" and nom_clavier(KEY_G) == "G", "noms de touches en français")
	verifier(_date_relative(Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system())-3*3600)) == "il y a 3 h", "historique : date relative")
	verifier(_milliers(11000) == "11 000", "nombres groupés par milliers")
	profils = profils_avant
	profil = profil_avant

## Paramètres (v0.6.6) : fenêtre par-dessus la page, brouillon abandonné à
## la fermeture, pastille de modification, Appliquer.
func parametres_fenetre() -> void:
	afficher("Accueil",true)
	interface.find_child("Paramètres",true,false).pressed.emit()
	verifier(onglet == "Accueil" and is_instance_valid(fenetre_ouverte) and fenetre_ouverte == parametres_calque, "paramètres : fenêtre par-dessus l'accueil")
	verifier(tab_options == 3, "paramètres : rouvert sur le dernier onglet")
	option_page(0)
	var appliquer := fenetre_ouverte.find_child("Appliquer",true,false) as BoutonJouer
	verifier(appliquer.disabled and not parametres_modifs.visible, "paramètres : rien de modifié, Appliquer grisé")
	var curseurs := fenetre_ouverte.find_children("*","HSlider",true,false)
	verifier(curseurs.size() == 5, "paramètres : cinq curseurs de volume")
	var avant: int = Preferences.options.volumes[1]
	(curseurs[1] as HSlider).value = 12
	verifier(parametres_modifs.visible and not appliquer.disabled, "paramètres : modification signalée, Appliquer actif")
	option_page(2)
	verifier(brouillon.volumes[1] == 12 and is_instance_valid(fenetre_ouverte), "paramètres : le brouillon survit au changement d'onglet")
	(fenetre_ouverte.find_child("Touche10",true,false) as Button).pressed.emit()
	verifier(touche == 10 and (fenetre_ouverte.find_child("Touche10",true,false) as Button).text == "Appuie…", "commandes : la touche écoute")
	await capture("v066_parametres_commandes", 0.6)
	(fenetre_ouverte.find_child("Touche10",true,false) as Button).pressed.emit()
	verifier(touche == -1, "commandes : second clic, la touche n'écoute plus")
	echap()
	verifier(not is_instance_valid(fenetre_ouverte) and brouillon.is_empty() and touche == -1 and Preferences.options.volumes[1] == avant \
		and onglet == "Accueil", "Échap : fenêtre fermée, rien gardé")
	option_page(3)
	verifier(fenetre_ouverte.find_child("TesterServeur",true,false) != null and fenetre_ouverte.find_child("EtatTest",true,false) != null, "général : test réseau et pastille")
	await capture("v066_parametres_general", 0.6)
	(fenetre_ouverte.find_child("Annuler",true,false) as Button).pressed.emit()
	verifier(not is_instance_valid(fenetre_ouverte), "Annuler ferme les paramètres")

func quitter_le_jeu() -> void:
	interface.find_child("Quitterlejeu", true, false).pressed.emit()
	verifier(is_instance_valid(fenetre_ouverte) and fenetre_ouverte.get_node_or_null("Confirmer") != null, "Quitter le jeu : confirmation")
	var quitter: Button = fenetre_ouverte.get_node("Confirmer")
	verifier(quitter.text == "Quitter" and quitter.get_theme_color("font_color") == Color("ffaaaa"), "Quitter : bouton rouge discret")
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
	verifier(not ecran_connexion.en_cinematique and not _cinematique_armee, "échec : pas de cinématique, on reste sur le formulaire")
	await capture("connexion_erreur", 0.4)
	mdp_edit.text = "RangTest123!"
	valider_connexion()
	# plus d'écran de chargement plein écran, l'indicateur est sur le bouton.
	verifier(not chargement_ouvert() and IndicateurChargement.en_cours(connexion_bouton), "connexion : indicateur sur le bouton, sans écran de chargement")
	valider_connexion()
	verifier(_cinematique_armee, "double clic : un seul envoi")
	await patienter(func(): return onglet != "Connexion" or (is_instance_valid(ecran_connexion) and ecran_connexion.en_cinematique))
	verifier(onglet == "Accueil" or ecran_connexion.en_cinematique, "succès : la cinématique démarre")
	verifier(not chargement_ouvert(), "cinématique : pas d'écran de chargement par-dessus")
	await get_tree().create_timer(0.5).timeout
	await capture("connexion_cinematique", 0.0)
	await patienter(func(): return onglet != "Connexion")
	verifier(onglet == "Accueil" and not chargement_ouvert(), "connecté : accueil, chargement fermé")
	verifier(interface.find_children("EcranConnexion", "", true, false).is_empty() and find_children("*", "VideoStreamPlayer", true, false).is_empty(), "accueil : lecteurs vidéo libérés")
	verifier(interface.find_child("Historique", true, false) != null and interface.find_child("Amis", true, false) != null, "accueil compte : Historique et Amis")
	verifier(pastille_compte.etat == PastilleEtat.Etat.CONNECTE, "barre d'état : pastille verte du compte")
	await patienter(func(): return accueil_donnees.has("stats") or accueil_donnees.has("erreur"))
	verifier(accueil_donnees.has("stats") and interface.find_child("TonCompte", true, false).find_child("Anneau", true, false) != null, "accueil compte : carte Ton compte chargée")
	verifier(interface.find_child("AmisEnLigne", true, false) != null and interface.find_child("DernierePartie", true, false) != null, "accueil compte : amis en ligne et dernière partie")
	await capture("accueil_compte", 1.5)
	interface.find_child("DernierePartie", true, false).pressed.emit()
	verifier(onglet == "Historique", "Dernière partie : ouvre l'historique")
	afficher("Accueil")
	if not profils.is_empty():
		afficher("Personnages")
		verifier(interface.find_child("BarrePersonnage",true,false).find_child("Supprimer",false,false) != null, "compte : corbeille dans la barre")
	afficher("Historique")
	await patienter(func(): return hist_cache)
	verifier(hist_classes_ok and interface.find_child("Statistiques",true,false) != null, "historique : statistiques par classe chargées")
	var parties: int = hist_page.get("matches",[]).size()
	verifier(interface.find_child("Historique",true,false).find_children("Partie*","Panel",false,false).size() == parties, "historique : une ligne par partie")
	await capture("v066_historique", 1.0)
	afficher("Accueil")
