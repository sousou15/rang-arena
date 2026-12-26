extends "res://arena/menu.gd"

func _ready():
	if FileAccess.file_exists(Preferences.FICHIER):
		print("Test ignoré pour préserver les options existantes.")
		get_tree().quit()
		return
	super._ready()
	await get_tree().process_frame
	option_page(0)
	var sliders = interface.find_children("*","HSlider",true,false)
	assert(sliders.size()==5)
	sliders[1].value=37
	assert(brouillon.volumes[1]==37)
	assert(absf(db_to_linear(AudioServer.get_bus_volume_db(1))-0.37)<0.001)
	option_page(2)
	touche=10
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F3
	_input(key)
	assert(brouillon.touches[10]==KEY_F3)
	brouillon.port="70000"
	assert(not valide_reseau())
	brouillon.port="7778"
	brouillon.fps=90
	appliquer_options()
	var cfg := ConfigFile.new()
	assert(cfg.load(Preferences.FICHIER)==OK)
	assert(cfg.get_value("options","touches")[10]==KEY_F3)
	assert(cfg.get_value("options","volumes")[1]==37 and Engine.max_fps==90)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Preferences.FICHIER))
	# Paramètres en fenêtre (v0.6.6) : les raccourcis ne s'appliquent qu'une fois fermée.
	fermer_fenetre()
	key.keycode=KEY_G
	_input(key)
	assert(onglet=="Sorts")
	equip(profil.communs[0])
	equip(CatalogueArena.COMMUNS[4])
	assert(profil.communs.size()==4 and profil.communs[3]==CatalogueArena.COMMUNS[4])
	key.keycode=KEY_C
	_input(key)
	assert(has_node("Fiche"))
	var son := AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(2205)
	son.data=data
	Preferences.fondu("Musique",son,true)
	await get_tree().create_timer(0.35).timeout
	assert(Preferences.pistes.Musique.playing)
	Preferences.fondu("Musique",null,true)
	await get_tree().create_timer(0.8).timeout
	assert(Preferences.pistes.is_empty())
	print("OPTIONS OK")
	get_tree().quit()
