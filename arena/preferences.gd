extends Node
const BANQUE = preload("res://audio/banque.tres")
const BUS = ["Master","Musique","Ambiances","Effets","Interface"]
const FICHIER = "user://options.cfg"
const DEFAUT = {"chat_opacite":85,"chat_position":Vector2(12,765),"chat_taille":Vector2(350,300),
	"chat_reduit":false,"effets":true,"durees":true,"bulles":true,"son_tour":true,"son_fin":true,
	"volumes":[80,60,50,90,70],"muet":false,"resolution":1,"plein":false,"vsync":true,"fps":60,"qualite":0,"adresse":"127.0.0.1","port":7777,"api":"http://127.0.0.1:8000","touches":[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_F1,KEY_ESCAPE,KEY_C,KEY_G],
	# Écran de connexion animé : boucle du Lieur et cinématique.
	"animations_connexion":true,
	# Barre de combat déplaçable : coin haut gauche, (-1, -1) = en bas à droite.
	"barre_position":Vector2(-1,-1),
	# Vidéos que le joueur a choisi de ne plus voir (identifiant par vidéo,
	# voir VideoOuverture) : une nouvelle vidéo s'affiche quand même.
	"videos_masquees":[]}
const TAILLES = [Vector2i(1024,576),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
var options := DEFAUT.duplicate(true)
var pistes := {}
var serveur := false

func _ready():
	serveur = "--serveur" in OS.get_cmdline_user_args()
	if serveur:
		return
	for bus in BUS:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	get_tree().node_added.connect(_lier)
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER)==OK:
		for cle in DEFAUT:
			options[cle] = cfg.get_value("options",cle,DEFAUT[cle])
		appliquer(options,false)
	else:
		volume(options)

func _lier(n:Node):
	if n is BaseButton and not n.mouse_entered.is_connected(signal_ui.bind("survol")):
		n.mouse_entered.connect(signal_ui.bind("survol"))
		n.pressed.connect(signal_ui.bind("clic"))

func volume(d:Dictionary):
	for i in BUS.size():
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS[i]),linear_to_db(maxf(0.00001,d.volumes[i]/100.0)))
	AudioServer.set_bus_mute(0,d.muet)

func appliquer(d:Dictionary,sauver:=true) -> bool:
	options = d.duplicate(true)
	volume(options)
	Engine.max_fps = d.fps
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][d.qualite]
	if DisplayServer.get_name()!="headless":
		var win := get_window()
		win.mode = Window.MODE_FULLSCREEN if d.plein else Window.MODE_WINDOWED
		if not d.plein:
			win.size = TAILLES[d.resolution]
			win.move_to_center()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if d.vsync else DisplayServer.VSYNC_DISABLED)
	return enregistrer() if sauver else true

func enregistrer() -> bool:
	var cfg := ConfigFile.new()
	for cle in options:
		cfg.set_value("options",cle,options[cle])
	return cfg.save(FICHIER)==OK

func signal_ui(cle:String):
	jouer(BANQUE.get(cle),"Interface")

func jouer(son:AudioStream,bus:="Effets"):
	if not son or serveur:
		return
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.stream = son
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func contexte(cle:String):
	if serveur:
		return
	var musique:AudioStream = BANQUE.get(cle)
	if cle=="selection" and not musique:
		musique = BANQUE.menu
	fondu("Musique",musique,cle in ["menu","selection","combat"])
	fondu("Ambiances",BANQUE.public if cle=="combat" else BANQUE.theatre,true)

func fondu(bus:String,son:AudioStream,boucle:bool):
	var ancien = pistes.get(bus)
	if is_instance_valid(ancien):
		if ancien.stream == son:
			return
		ancien.get_meta("entree").kill()
		var t = ancien.create_tween()
		t.tween_property(ancien,"volume_db",-65,0.65)
		t.tween_callback(ancien.queue_free)
	pistes.erase(bus)
	if not son:
		return
	var p := AudioStreamPlayer.new()
	p.stream = son
	p.bus = bus
	add_child(p)
	pistes[bus] = p
	p.volume_db = -55
	if boucle:
		p.finished.connect(func():
			if pistes.get(bus)==p:
				p.play())
	else:
		p.finished.connect(p.queue_free)
	p.play()
	var entree := p.create_tween()
	p.set_meta("entree",entree)
	entree.tween_property(p,"volume_db",0,0.65)
