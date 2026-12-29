extends "res://arena/menu.gd"
# Fixtures réseau locales. --fixed-fps 30 garantit des mesures reproductibles.
var repertoire := OS.get_environment("RANG_CAPTURES")
var nb := 0

func capture_fx(titre: String) -> void:
	if repertoire.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var fichier := repertoire.path_join(titre+".png")
	assert(get_viewport().get_texture().get_image().save_png(fichier)==OK)

func _ready() -> void:
	super._ready()
	var couleurs := {"color_1":"#60b6b2","color_2":"#eaad74","color_3":"#4351cb",
		"color_4":"#563555","color_5":"#bc689d"}
	profil = brouillon_personnage("flambeur")
	profil.nom = "Milo"
	profil.couleurs = couleurs
	afficher("Accueil")
	for i in 5:await get_tree().process_frame
	await get_tree().process_frame
	await capture_fx("Accueil")
	preparer_creation("couleurs")
	afficher("Création")
	for i in 3:await get_tree().process_frame
	await get_tree().process_frame
	await capture_fx("Creation")
	var membres := {}
	var classes_test := ["lieur","farba","siphon","flambeur","lumpen","flambeur"]
	for i in classes_test.size():
		membres[10+i] = {"nom":"Test%d" % i,"classe":classes_test[i],"communs":CatalogueArena.COMMUNS.slice(0 if i==0 else 2,4 if i==0 else 6),
			"equipe":0 if i<3 else 1,"couleurs":couleurs if i in [0,3] else {}}
	Reseau.identite = 10
	connecte = true
	var c := InstanceCombatMMO.new()
	c.id=1
	var now := Time.get_ticks_msec()
	assert(c.initialiser(membres,now))
	assert(c.demarrer(now,true))
	var places := [Vector2i(7,10),Vector2i(8,12),Vector2i(10,13),Vector2i(13,10),Vector2i(12,8),Vector2i(10,9)]
	for i in places.size():
		c.entites[10+i].cellule = places[i]
	_message("combat",c.instantane(now))
	await get_tree().process_frame
	var v: EntiteVue = combat.noeuds[combat.entites_reseau[10]]
	var v2: EntiteVue = combat.noeuds[combat.entites_reseau[15]]
	assert(v.rig.mat != v2.rig.mat and v.lecteur.current_animation=="idle_combat")
	for zone in couleurs:
		assert(v.rig.mat.get_shader_parameter(zone)==Color(couleurs[zone]))
		assert(v2.rig.mat.get_shader_parameter(zone)==Color.WHITE)
	var flambeur: EntiteVue = combat.noeuds[combat.entites_reseau[13]]
	assert(flambeur.rig.mat != v2.rig.mat)
	for zone in couleurs:
		assert(flambeur.rig.mat.get_shader_parameter(zone)==Color(couleurs[zone]))
	assert(flambeur.lecteur.has_animation("idle_classe"))
	await capture_fx("Plateau")
	var joues := {}
	var nb_images := 0
	for id in [10,11,12,13]:
		var acteur: Entite = c.entites[id]
		var modele: EntiteVue = combat.noeuds[combat.entites_reseau[id]]
		assert(modele.rig and modele.lecteur.has_animation("walking"))
		for i in acteur.sorts.size():
			var sort := acteur.sorts[i]
			var cle := sort.identifiant
			var fiche: Dictionary = combat.CatalogueFX.CATALOGUE.data[cle]
			assert(modele.lecteur.has_animation(fiche.clip))
			var cellule: Vector2i = c.entites[15].cellule
			if cle in combat.Effet.SOI:cellule=acteur.cellule
			if cle=="pas":
				cellule=Vector2i(7,11)
				acteur.cellule=cellule
			if cle=="ruee":
				acteur.cellule=Vector2i(11,10)
			c.lancement={"acteur":id,"sort":i,"cellule":cellule}
			if cle not in ["aura_sang","ruee","carapace","garde","vigilance","rondache","pas"]:
				c._memoriser_coups([Coup.new(c.entites[15],65,0,cle in ["bandage","grace","halo","rayon"])])
			combat.appliquer_instantane(c.instantane(now))
			assert(combat.file_fx.size()==1)
			await get_tree().process_frame
			await get_tree().process_frame
			var action: Dictionary = combat.file_fx.front()
			assert(action.demarre and modele.lecteur.current_animation==fiche.clip)
			var effet = action.effet
			if fiche.classe!="flambeur":
				assert(effet.mat.shader.get_shader_uniform_list().size()>=10)
			while not action.frappe:await get_tree().process_frame
			await get_tree().process_frame
			assert(is_instance_valid(effet) and effet.visible)
			if fiche.classe=="flambeur":
				var flamme = effet.feu
				assert(flamme.mesh and flamme.mesh.get_surface_count()==1)
				assert(flamme.lumiere.light_energy>0.0)
				assert(flamme.material_override.shader == combat.Effet.Feu.FEU)
				if cle=="sang_brulant":
					assert(is_equal_approx(flamme.material_override.get_shader_parameter("portee"),3.0))
				for maillage: ArrayMesh in flamme.images:
					var couleurs_fx: PackedColorArray = maillage.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
					assert(couleurs_fx.size()>0 and couleurs_fx[0].r>0)
					nb_images+=1
				if cle=="ruee":
					assert(modele.position.is_equal_approx(combat.grille.cellule_vers_position(acteur.cellule)))
				await capture_fx(cle)
			else:
				assert(effet.surface.size.x>0)
				assert(effet.mat.get_shader_parameter("goal").is_finite())
			if cle in ["jugement","chaos","ponction","carapace","rayon"]:
				await capture_fx(cle)
			while not combat.file_fx.is_empty():await get_tree().process_frame
			joues[cle]=true
			nb+=1
	assert(joues.size()==30 and nb_images==201)
	for i in 55:await get_tree().process_frame
	assert(v.lecteur.current_animation=="idle_combat")
	# Deux sorts identiques rapprochés suivis d'un déplacement. Le serveur
	# reste à jour pendant que le client termine ses animations.
	for i in 2:
		c.lancement={"acteur":10,"sort":0,"cellule":c.entites[15].cellule}
		combat.appliquer_instantane(c.instantane(now))
	assert(combat.file_fx.size()==2)
	var debut: Vector2i = c.entites[10].cellule
	c.entites[10].cellule=debut+Vector2i.RIGHT
	c.acteur_marche=10
	c.chemin.assign([debut,c.entites[10].cellule])
	combat.appliquer_instantane(c.instantane(now))
	assert(combat.joueur_local.cellule==c.entites[10].cellule)
	while not combat.file_fx.is_empty():await get_tree().process_frame
	assert(v.lecteur.current_animation=="walking")
	for i in 18:await get_tree().process_frame
	assert(v.lecteur.current_animation=="idle_combat")
	assert(v.position.is_equal_approx(combat.grille.cellule_vers_position(c.entites[10].cellule)))
	c.lancement={"acteur":10,"sort":5,"cellule":c.entites[15].cellule}
	c.entites[15].pv=0
	c.etat.retirer_entites_mortes()
	combat.appliquer_instantane(c.instantane(now))
	assert(is_instance_valid(v2) and not v2.final)
	for i in 27:await get_tree().process_frame
	assert(v2.lecteur.current_animation=="death")
	assert(not combat.noeuds.has(combat.entites_reseau[15]))
	print("INTEGRATION FX OK ",nb," lancers, ",joues.size()," sorts + enchaînement, marche, mort")
	get_tree().quit()
