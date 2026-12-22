class_name Timeline
extends HBoxContainer
signal inspecter(entite: Entite)

const SHADER_DESATURATION := preload("res://ui/desaturation.gdshader")
const TAILLE_NORMALE := 65
const TAILLE_ACTIF := 85
const LARGEUR_BARRE := 8
const ESPACE := 3
const MARGE := 16
const COULEUR_FOND := Color(0.15, 0.15, 0.18)
const COULEUR_BORD := Color("bb7943")
const COULEUR_ACTIF := Color(1.0, 0.85, 0.3)
const COULEUR_ALLIE := Color(0.3, 0.55, 0.9)
const COULEUR_ENNEMI := Color(0.85, 0.3, 0.3)
const COULEUR_FOND_VIE := Color(0, 0, 0, 0.6)
const DELAI_INFOBULLE := 0.25
const COULEUR_TEXTE_DECONNECTE := Color("#eac18a")

var infobulle: InfobulleEntite
var entite_survolee: Entite = null
var cases_entites := {}
## Entités dont le joueur est déconnecté : portrait voilé et pastille « Hors ligne ».
var deconnectes := {}

var temps_survol := 0.0
var actualiser_infobulle := true

func _ready():
	add_theme_constant_override("separation", 6)


func afficher(ordre: Array[Entite], portraits: Dictionary):
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()

	cases_entites.clear()

	for i in ordre.size():
		var entite := ordre[i]

		var case_entite := creer_case(
			entite,
			i == 0,
			portraits.get(entite)
		)

		cases_entites[entite] = case_entite

		add_child(case_entite)

	set_anchors_and_offsets_preset(
		Control.PRESET_TOP_LEFT,
		Control.PRESET_MODE_MINSIZE,
		MARGE
	)

	actualiser_infobulle = true


func creer_case(entite: Entite, actif: bool, image: Texture2D) -> Panel:
	var taille := TAILLE_ACTIF if actif else TAILLE_NORMALE
	var bord := 4 if actif else 2
	var ratio := float(entite.pv) / entite.pv_max

	var case_entite := Panel.new()
	case_entite.custom_minimum_size = Vector2(
		bord * 2 + taille + ESPACE + LARGEUR_BARRE, bord * 2 + taille
	)
	case_entite.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = COULEUR_FOND
	style.shadow_size=6 if actif else 3
	style.shadow_color=Color("f79837") if actif else Color("240e1b")
	style.set_corner_radius_all(4)
	style.set_border_width_all(bord)
	style.border_color = COULEUR_ACTIF if actif else COULEUR_BORD
	case_entite.add_theme_stylebox_override("panel", style)

	if image != null:
		var portrait := TextureRect.new()
		portrait.texture = image
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.position = Vector2(bord, bord)
		portrait.size = Vector2(taille, taille)
		var materiau := ShaderMaterial.new()
		materiau.shader = SHADER_DESATURATION
		materiau.set_shader_parameter("saturation", ratio)
		portrait.material = materiau
		case_entite.add_child(portrait)
	else:
		var initiale := Label.new()
		initiale.text = entite.nom.left(1)
		initiale.position = Vector2(bord, bord)
		initiale.size = Vector2(taille, taille)
		initiale.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initiale.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		initiale.add_theme_font_size_override("font_size", 24)
		case_entite.add_child(initiale)

	var fond_vie := ColorRect.new()
	fond_vie.color = COULEUR_FOND_VIE
	fond_vie.position = Vector2(bord + taille + ESPACE, bord)
	fond_vie.size = Vector2(LARGEUR_BARRE, taille)
	case_entite.add_child(fond_vie)

	var vie := ColorRect.new()
	if entite.equipe == 0:
		vie.color = COULEUR_ALLIE
	else:
		vie.color = COULEUR_ENNEMI
	vie.position = Vector2(0, taille * (1.0 - ratio))
	vie.size = Vector2(LARGEUR_BARRE, taille * ratio)
	fond_vie.add_child(vie)

	if deconnectes.has(entite):
		_marquer_deconnecte(case_entite, bord, taille)

	for enfant in case_entite.get_children():
		enfant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	case_entite.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			inspecter.emit(entite))
	return case_entite


func _marquer_deconnecte(case_entite: Panel, bord: int, taille: int) -> void:
	var voile := ColorRect.new()
	voile.color = Color(0.1, 0.05, 0.13, 0.55)
	voile.position = Vector2(bord, bord)
	voile.size = Vector2(taille, taille)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	case_entite.add_child(voile)
	var pastille := Label.new()
	pastille.text = "Hors ligne"
	pastille.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pastille.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pastille.add_theme_font_size_override("font_size", 12)
	pastille.add_theme_color_override("font_color", COULEUR_TEXTE_DECONNECTE)
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color("#392740")
	fond.border_color = COULEUR_BORD
	fond.set_border_width_all(1)
	fond.set_corner_radius_all(3)
	pastille.add_theme_stylebox_override("normal", fond)
	pastille.position = Vector2(bord + 2, bord + taille - 20)
	pastille.size = Vector2(taille - 4, 18)
	pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	case_entite.add_child(pastille)


func initialiser_infobulle(parent: Node) -> void:
	if infobulle != null:
		return

	infobulle = InfobulleEntite.new()
	parent.add_child(infobulle)


func _process(delta: float) -> void:
	if infobulle == null:
		return

	if not is_visible_in_tree():
		masquer_infobulle()
		return

	var souris := get_global_mouse_position()

	var survole: Entite = null
	var case_survolee: Panel = null

	for entite in cases_entites:
		var panneau: Panel = cases_entites[entite]

		if panneau.get_global_rect().has_point(souris):
			survole = entite
			case_survolee = panneau
			break

	if survole == null:
		masquer_infobulle()
		return

	if survole != entite_survolee:
		entite_survolee = survole
		temps_survol = 0.0
		actualiser_infobulle = true

		infobulle.hide()

	temps_survol += delta

	if temps_survol < DELAI_INFOBULLE:
		return

	if actualiser_infobulle or not infobulle.visible:
		infobulle.afficher(entite_survolee)
		actualiser_infobulle = false

	positionner_infobulle(case_survolee)


func masquer_infobulle() -> void:
	entite_survolee = null
	temps_survol = 0.0

	if infobulle != null:
		infobulle.hide()


func positionner_infobulle(panneau: Panel) -> void:
	var rectangle := panneau.get_global_rect()
	var ecran := get_viewport_rect().size

	var x := (
		rectangle.position.x
		+ rectangle.size.x / 2.0
		- infobulle.size.x / 2.0
	)

	# Sous le portrait, car la timeline est en haut.
	var y := rectangle.end.y + 10.0

	x = clampf(
		x,
		8.0,
		maxf(8.0, ecran.x - infobulle.size.x - 8.0)
	)

	y = clampf(
		y,
		8.0,
		maxf(8.0, ecran.y - infobulle.size.y - 8.0)
	)

	infobulle.global_position = Vector2(x, y)
