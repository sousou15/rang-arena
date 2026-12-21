extends "res://arena/menu.gd"
func _ready() -> void:
	super._ready()
	profil.nom="Youssef"
	afficher("Accueil")
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/arena_accueil.png")
	afficher("Personnages")
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/arena_selection.png")
	afficher("Sorts")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/arena_sorts.png")
	var c := InstanceCombatMMO.new()
	c.id=1
	c.initialiser({10:{"nom":"Flambeur","classe":"flambeur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":0},11:{"nom":"Lieur","classe":"lieur","communs":CatalogueArena.COMMUNS.slice(0,4),"equipe":1}},Time.get_ticks_msec())
	Reseau.identite=10
	_message("combat",c.instantane(Time.get_ticks_msec()))
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/arena_combat.png")
	get_tree().quit()
