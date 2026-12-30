extends "res://arena/menu.gd"
# Démonstration locale. Les effets empilés sont simulés pour vérifier le débordement.

var dossier := OS.get_environment("RANG_CAPTURES")
func capture(nom: String) -> void:
	await get_tree().create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	var fichier := dossier.path_join(nom+".png")
	var resultat := get_viewport().get_texture().get_image().save_png(fichier)
	print(nom,": ",resultat)

func _ready() -> void:
	super._ready()
	if dossier.is_empty():
		dossier = "user://"
	profil.nom = "Youssef"
	profil.classe = "flambeur"
	get_viewport().warp_mouse(Vector2(1890,1000))
	afficher("Sorts")
	get_viewport().warp_mouse(Vector2(214,336))
	await capture("Bulle")
	var classes: Array[String] = CatalogueArena.CLASSES
	var membres := {}
	var noms := ["Youssef","Ariel","Brann","Milo","Orvan","Ignis","Luna","Boros","Nox","Eldran"]
	for i in 10:
		membres[10+i] = {"nom":noms[i],"classe":classes[i%5],"communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":0 if i<5 else 1,"pret":i!=6,"teinte":Color.WHITE}
	Reseau.identite = 10
	connecte = true
	_statut("Connecté au serveur")
	_message("salon",{"code":"A7B3E2","hote":10,"membres":{10:membres[10],16:membres[16]}})
	messages.assign(["Youssef : Salut !","Luna : Prête pour le combat."])
	afficher("Salon")
	await capture("04_Salon_2_joueurs")
	var c := InstanceCombatMMO.new()
	c.id=1
	var now := Time.get_ticks_msec()
	c.initialiser(membres,now)
	c.demarrer(now,true)
	c.etat.numero_tour = 1
	var moi: Entite = c.entites[10]
	for cle in ["aura_sang","rondache"]:
		var s: Sort = load("res://personnages/flambeur/sorts/aura_sang.tres") if cle=="aura_sang" else CatalogueArena.sort_id(cle)
		c.journal._sort(moi,s)
		s.effets[0].appliquer(moi,moi)
		c.journal._effets(moi,moi,cle)
	c.definir_connexion(11,false,now)
	_message("combat",c.instantane(now+10000))
	var o = combat.outils
	o.chat.message({"a":10,"canal":1,"texte":"Bien joué !"})
	await capture("Combat")
	var total: int = o.chat.lignes.size()
	o.chat.recevoir(combat.dernier_instantane.journal)
	assert(o.chat.lignes.size() == total)
	o.chat.choisir(1)
	await get_tree().process_frame
	assert(o.chat.flux.get_parsed_text().contains("Bien joué"))
	o.chat.choisir(2)
	await get_tree().process_frame
	assert(not o.chat.flux.get_parsed_text().contains("Bien joué"))
	o.chat.choisir(0)
	o.chat.saisir()
	assert(o.chat.entree.has_focus())
	var echap := InputEventKey.new()
	echap.keycode = KEY_ESCAPE
	echap.pressed = true
	o._input(echap)
	assert(not o.chat.entree.has_focus())
	var fiche = combat.dernier_instantane.participants[0]
	var avant: Array = fiche.effets.duplicate()
	for j in 10:
		fiche.effets.append({"source":10+j,"sort":"rondache","duree":1,"malus":false,"valeur":"500 bouclier"})
	o.effets.actualiser()
	# v0.6.7 : fermée par défaut, ouverte au clic sur un portrait.
	assert(o.effets.carte == null)
	o.effets.selection(combat.joueur_local)
	assert(o.effets.groupes.size()>7 and o.effets.carte.size.y==98 and o.effets.carte.find_child("Fermer",true,false).text == "×")
	o.effets.basculer()
	await capture("Pile")
	fiche.effets = avant
	o.effets.actualiser()
	o.effets.selection(combat.joueur_local)
	assert(not o.effets.ouverte and o.effets.carte == null)
	o.effets.selection(combat.joueur_local)
	combat.infos_survol.fiche_tactique.show()
	o.effets._process(0.0)
	assert(not o.effets.visible)
	combat.infos_survol.fiche_tactique.masquer()
	o.effets._process(0.0)
	assert(o.effets.visible)
	o.effets.fermer()
	assert(o.effets.carte == null)
	print("PASS CARTE EFFETS")
	o.chat.oublier_messages()
	assert(o.chat.lignes.size() == total-1)
	print("PASS HUD")
	o.ouvrir("Menu")
	await capture("Menu")
	o.ouvrir("Grimoire")
	await capture("Grimoire")
	o.ouvrir("Paramètres")
	# Fenêtre commune (v0.6.7) : Audio, Graphismes, Commandes, Combat.
	assert(o.fenetre is Panel and o.tab_options == 3)
	for i in 4:
		o.option_page(i)
		await capture("Opt"+str(i))
	var avant_chat: int = o.brouillon.chat_opacite
	(o.fenetre.find_child("Curseur_Opacité du chat",true,false) as HSlider).value = 40
	assert(o.brouillon.chat_opacite == 40 and o.parametres_modifs.visible and not o.parametres_appliquer.disabled)
	o.brouillon.chat_opacite = avant_chat
	print("PASS PARAMETRES COMBAT")
	o.fermer()
	o.ouvrir("Caractéristiques")
	await capture("Stats")
	# v0.8.3 : infobulles des tuiles (nom, explication, origine du bonus).
	var fiche_c: Node = combat.get_node("Fiche")
	var panneau: Control = fiche_c.find_child("Caracteristiques",true,false)
	var tuile_i: Control = panneau.find_child("Stat_intensite",true,false)
	tuile_i.mouse_entered.emit()
	var aide: Control = panneau.get_node_or_null("Aide")
	assert(aide != null and aide.find_child("Texte",true,false).text.contains("1 %"))
	assert(aide.position.y > tuile_i.position.y + tuile_i.size.y)
	var tuile_c: Control = panneau.find_child("Stat_concentration",true,false)
	tuile_c.mouse_entered.emit()
	aide = panneau.get_node_or_null("Aide")
	assert(aide.position.y + aide.size.y < tuile_c.position.y and absf(aide.position.x + aide.size.x - (tuile_c.position.x + tuile_c.size.x)) < 1.0)
	await capture("StatsAide")
	tuile_c.mouse_exited.emit()
	assert(panneau.get_node_or_null("Aide") == null)
	print("PASS INFOBULLES FICHE")
	fiche_c.free()
	# v0.8.3 : zoom à la molette sous la souris, glisser au bouton central.
	var z: ZoomCamera = combat.zoom_camera
	var cam: Camera3D = combat.camera
	var taille := cam.size
	var base := Vector2(cam.h_offset, cam.v_offset)
	var souris := Vector2(1000, 520)
	var sol := Plane(Vector3.UP, 0.0)
	var point_avant: Vector3 = sol.intersects_ray(cam.project_ray_origin(souris), cam.project_ray_normal(souris))
	for i in 3:
		var molette := InputEventMouseButton.new()
		molette.button_index = MOUSE_BUTTON_WHEEL_UP
		molette.pressed = true
		molette.position = souris
		z._unhandled_input(molette)
	assert(is_equal_approx(z.zoom_vise, pow(ZoomCamera.CRAN, 3)))
	for i in 40:
		await get_tree().process_frame
	assert(absf(cam.size - taille / z.zoom_vise) < 0.01)
	var apres: Vector3 = sol.intersects_ray(cam.project_ray_origin(souris), cam.project_ray_normal(souris))
	assert(point_avant.distance_to(apres) < 0.05)
	await capture("Zoom")
	var bouton := InputEventMouseButton.new()
	bouton.button_index = MOUSE_BUTTON_MIDDLE
	bouton.pressed = true
	z._unhandled_input(bouton)
	var glisser := InputEventMouseMotion.new()
	glisser.relative = Vector2(-5000, 0)
	z._unhandled_input(glisser)
	bouton.pressed = false
	z._unhandled_input(bouton)
	assert(cam.h_offset > base.x and is_equal_approx(cam.h_offset, z.borner(Vector2(99999, 0), z.zoom).x))
	for i in 20:
		var molette := InputEventMouseButton.new()
		molette.button_index = MOUSE_BUTTON_WHEEL_DOWN
		molette.pressed = true
		molette.position = souris
		z._unhandled_input(molette)
	for i in 60:
		await get_tree().process_frame
	assert(z.zoom == 1.0 and is_equal_approx(cam.size, taille) and Vector2(cam.h_offset, cam.v_offset).is_equal_approx(base))
	print("PASS ZOOM")
	get_tree().quit()
