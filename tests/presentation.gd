extends SceneTree

func _initialize() -> void:
	call_deferred("verifier")

func verifier() -> void:
	var c := CatalogueArena.classe("lieur").duplicate() as ClassePersonnage
	var socle := preload("res://ui/rang/podium.gd").new()
	root.add_child(socle)
	socle.size = Vector2(1020,912)
	var source := Node3D.new()
	var player := AnimationPlayer.new()
	source.add_child(player)
	player.owner = source
	var bibli := AnimationLibrary.new()
	for nom in ["idle_classe","idle_combat","cast_one_hand","cast_two_hands","hit"]:
		bibli.add_animation(nom,Animation.new())
	player.add_animation_library("",bibli)
	c.scene = PackedScene.new()
	var resultat := c.scene.pack(source)
	assert(resultat == OK)
	source.free()
	var installe := socle.installer(c)
	assert(installe)
	var ap := socle.pivot.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	assert(ap.current_animation == "idle_classe")
	var vue := c.creer_vue()
	root.add_child(vue)
	assert(vue.lecteur.current_animation == "idle_combat")
	vue.lancer_sort("cast_two_hands",0.5)
	assert(vue.lecteur.current_animation == "cast_two_hands")
	vue.lancer_sort("inconnu",0.5)
	assert(vue.lecteur.current_animation == "cast_one_hand")
	vue.jouer_action(vue.anim_degats,0.3)
	assert(vue.lecteur.current_animation == "hit")
	vue.free()
	socle.free()
	print("PRESENTATION OK")
	quit()
