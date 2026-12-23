class_name InvitationAmis
extends CanvasLayer
# « Nom#0042 t’invite dans son salon » : Rejoindre / Refuser, 60 s au plus.
# Une invitation à la fois ; une nouvelle remplace la précédente.

signal rejoindre(code: String)

const OR := Color("#eac18a")
const TEXTE := Color("#f7e4d7")

var menu: Control
var _cadre: Panel
var _texte: Label
var _barre: ColorRect
var _code := ""
var _fin_ms := 0
var _duree_ms := 60000


func _init(p_menu: Control) -> void:
	menu = p_menu
	layer = 6


func _ready() -> void:
	var racine := Control.new()
	racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = menu.theme
	add_child(racine)
	# Style moderne (v0.6.5.1), comme les autres fenêtres du menu.
	_cadre = Panel.new()
	_cadre.position = Vector2(680, 110)
	_cadre.size = Vector2(560, 196)
	_cadre.add_theme_stylebox_override("panel", StyleModerne.panneau_fenetre())
	racine.add_child(_cadre)
	StyleModerne.filet_lumineux(_cadre, 480, 40)
	var etiquette := Label.new()
	etiquette.text = "INVITATION"
	etiquette.add_theme_font_override("font", StyleModerne.police_grasse())
	etiquette.add_theme_font_size_override("font_size", 14)
	etiquette.add_theme_color_override("font_color", Color("f0c27a"))
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.position = Vector2(20, 20)
	etiquette.size = Vector2(520, 22)
	_cadre.add_child(etiquette)
	_texte = Label.new()
	_texte.add_theme_font_override("font", StyleModerne.police_grasse())
	_texte.add_theme_font_size_override("font_size", 24)
	_texte.add_theme_color_override("font_color", StyleModerne.TEXTE)
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texte.clip_text = true
	_texte.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_texte.position = Vector2(20, 46)
	_texte.size = Vector2(520, 40)
	_cadre.add_child(_texte)
	var non := Button.new()
	non.name = "Refuser"
	non.text = "Refuser"
	non.position = Vector2(40, 106)
	non.size = Vector2(230, 58)
	StyleModerne.bouton(non, "secondaire")
	non.pressed.connect(hide)
	_cadre.add_child(non)
	var oui := Button.new()
	oui.name = "Rejoindre"
	oui.text = "Rejoindre"
	oui.position = Vector2(290, 106)
	oui.size = Vector2(230, 58)
	StyleModerne.bouton(oui, "principal")
	oui.add_theme_font_size_override("font_size", 22)
	oui.pressed.connect(func(): hide(); rejoindre.emit(_code))
	_cadre.add_child(oui)
	# Temps restant : fine barre dorée en bas du panneau.
	_barre = ColorRect.new()
	_barre.color = Color(0.94, 0.72, 0.35, 0.7)
	_barre.position = Vector2(40, 180)
	_barre.size = Vector2(480, 3)
	_cadre.add_child(_barre)
	hide()


func afficher(d: Dictionary) -> void:
	_code = str(d.get("code", ""))
	_duree_ms = int(d.get("duree_ms", 60000))
	_fin_ms = Time.get_ticks_msec() + _duree_ms
	_texte.text = "%s t’invite dans son salon" % d.get("de", "Un ami")
	show()


func _process(_delta: float) -> void:
	if not visible:
		return
	var reste := _fin_ms - Time.get_ticks_msec()
	if reste <= 0 or is_instance_valid(menu.combat):
		hide()
		return
	_barre.size.x = 480.0 * reste / _duree_ms
