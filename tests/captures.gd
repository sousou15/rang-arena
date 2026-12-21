extends "res://arena/menu.gd"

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
	await capture("01_Grimoire")
	afficher("Salons")
	await capture("02_Salons_prives")
	for i in 4:
		option_page(i)
		await capture("Options"+str(i))
	afficher("Accueil")
	fiche_complete()
	await capture("Fiche")
	get_node("Fiche").free()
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
	c.etat.numero_tour = 3
	for id in c.entites:
		c.entites[id].bilan=[1200+id*110,200*id,3400+id*145,500]
	var flambeur: Entite = c.entites[10]
	var siphon: Entite = c.entites[12]
	var lumpen: Entite = c.entites[18]
	var farba: Entite = c.entites[19]
	flambeur.pv = 9450
	siphon.pv = 12780
	load("res://personnages/flambeur/sorts/aura_sang.tres").effets[0].appliquer(flambeur,flambeur)
	CatalogueArena.sort_id("rondache").effets[0].appliquer(flambeur,flambeur)
	CatalogueArena.sort_id("vigilance").effets[0].appliquer(flambeur,flambeur)
	load("res://personnages/lumpen/sorts/dard.tres").effets[0].appliquer(lumpen,flambeur)
	load("res://personnages/lumpen/sorts/crachat.tres").effets[1].appliquer(lumpen,flambeur)
	load("res://personnages/siphon/sorts/carapace.tres").effets[0].appliquer(siphon,siphon)
	_message("combat",c.instantane(now+10000))
	await get_tree().create_timer(1.0).timeout
	await capture("05_Combat_frise_initiative")
	var cible := combat.entites_reseau[12] as Entite
	var vue := combat.noeuds[cible] as EntiteVue
	get_viewport().warp_mouse(combat.camera.unproject_position(vue.global_position))
	await get_tree().create_timer(0.45).timeout
	print("Fiche visible: ",combat.infos_survol.fiche_tactique.visible)
	print("Case attendue: ",cible.cellule," survol: ",combat.controleur.derniere_case_survolee," contrôle: ",get_viewport().gui_get_hovered_control())
	await capture("06_Fiche_caracteristiques")
	var local := combat.joueur_local
	var case_portrait := combat.timeline.cases_entites[local] as Control
	get_viewport().warp_mouse(case_portrait.get_global_rect().get_center())
	await get_tree().create_timer(0.50).timeout
	print("Effets visibles: ",combat.timeline.infobulle.visible)
	await capture("07_Effets_actifs")
	var btn := combat.barre_sorts.boutons[local.sorts[0]] as Control
	get_viewport().warp_mouse(btn.get_global_rect().get_center())
	await get_tree().create_timer(0.55).timeout
	print("Sort visible: ",combat.barre_sorts.infobulle.visible)
	await capture("08_Survol_sort")
	get_viewport().warp_mouse(Vector2(1890,1000))
	for id in range(15,20):
		c.retirer(id,now+65000)
	_message("combat",c.instantane(now+65000))
	await get_tree().create_timer(0.8).timeout
	await capture("09_Resultat_combat")
	get_tree().quit()
