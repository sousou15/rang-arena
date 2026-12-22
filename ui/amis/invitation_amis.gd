class_name InvitationAmis
extends CanvasLayer
# « Nom#0042 t’invite dans son salon » : Rejoindre / Refuser, 60 s au plus.
# Une invitation à la fois ; une nouvelle remplace la précédente.

signal rejoindre(code: String)

const OR := Color("#eac18a")
const TEXTE := Color("#f7e4d7")
const CUIVRE := Color("#a56b43")
const POLICE := preload("res://ui/rang/LiberationSerif-Bold.ttf")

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
	_cadre = Panel.new()
	_cadre.position = Vector2(660, 110)
	_cadre.size = Vector2(600, 190)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#251a30")
	s.border_color = OR
	s.set_border_width_all(3)
	s.set_corner_radius_all(14)
	s.shadow_color = Color(0.55, 0.25, 0.65, 0.45)
	s.shadow_size = 16
	_cadre.add_theme_stylebox_override("panel", s)
	racine.add_child(_cadre)
	_texte = Label.new()
	_texte.add_theme_font_override("font", POLICE)
	_texte.add_theme_font_size_override("font_size", 28)
	_texte.add_theme_color_override("font_color", TEXTE)
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texte.position = Vector2(20, 22)
	_texte.size = Vector2(560, 50)
	_cadre.add_child(_texte)
	var oui := Button.new()
	oui.text = "Rejoindre"
	oui.position = Vector2(60, 96)
	oui.size = Vector2(220, 62)
	oui.pressed.connect(func(): hide(); rejoindre.emit(_code))
	_cadre.add_child(oui)
	var non := Button.new()
	non.text = "Refuser"
	non.position = Vector2(320, 96)
	non.size = Vector2(220, 62)
	non.pressed.connect(hide)
	_cadre.add_child(non)
	_barre = ColorRect.new()
	_barre.color = CUIVRE
	_barre.position = Vector2(20, 172)
	_barre.size = Vector2(560, 6)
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
	_barre.size.x = 560.0 * reste / _duree_ms
