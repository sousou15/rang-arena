class_name CadreHud
extends Control
# Barre de combat compacte (option A) : un seul bloc de 86 px qui porte le
# cadran du tour, les fioles (qui dépassent vers le haut) et les 10 sorts.
# Le joueur la déplace par sa poignée ; elle reste dans l'écran, se colle aux
# bords proches et sa place est retenue dans les préférences (barre_position,
# Vector2(-1, -1) = en bas à droite, sur les nuages, là où elle ne cache
# aucune case du Grand Théâtre). Paramètres › Combat la remet en place.

const HAUTEUR := 86.0
const RAYON := 16
const ECHELLE_FIOLES := 0.8
const MARGE_GAUCHE := 8.0
const LARGEUR_POIGNEE := 22.0
const HAUTEUR_POIGNEE := 62.0
const ECART := 10.0
const MARGE_DROITE := 14.0
# Pied des fioles au-dessus du bas du cadre
const MARGE_BAS_FIOLES := 5.0
# Marge au bord de l'écran, et distance sous laquelle la barre s'y colle
const MARGE_ECRAN := 6.0
const AIMANT := 24.0
const POSITION_DEFAUT := Vector2(-1, -1)

const COULEUR_FOND := Color("31233f")
const COULEUR_CUIVRE := Color("b98a3e")
const COULEUR_ANNEAU := Color("1a1024")
const COULEUR_REFLET := Color(0.95, 0.81, 0.54, 0.55)
const COULEUR_POIGNEE := Color("2a1d38")
const COULEUR_POINTS := Color("e3b868")

var elements: Array = []
var poignee := Control.new()
var glisse := false
var debut_souris := Vector2.ZERO
var debut_position := Vector2.ZERO
var x_separateur := 0.0
# Hauteur des fioles au-dessus du cadre : la barre ne monte pas plus haut que
# l'écran ne peut les montrer.
var debordement_haut := 0.0

var style_fond := StyleBoxFlat.new()
var style_anneau := StyleBoxFlat.new()
var style_reflet := StyleBoxFlat.new()
var style_poignee := StyleBoxFlat.new()


func _ready():
	# Le cadre arrête la souris : un clic sur la barre ne part pas vers le plateau.
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)

	style_fond.bg_color = COULEUR_FOND
	style_fond.border_color = COULEUR_CUIVRE
	style_fond.set_border_width_all(2)
	style_fond.set_corner_radius_all(RAYON)
	style_fond.shadow_color = Color(0, 0, 0, 0.6)
	style_fond.shadow_size = 14
	style_fond.shadow_offset = Vector2(0, 6)
	style_fond.anti_aliasing = true

	style_anneau.draw_center = false
	style_anneau.border_color = COULEUR_ANNEAU
	style_anneau.set_border_width_all(3)
	style_anneau.set_corner_radius_all(RAYON - 2)

	style_reflet.draw_center = false
	style_reflet.border_color = COULEUR_REFLET
	style_reflet.border_width_top = 1
	style_reflet.set_corner_radius_all(RAYON - 5)

	style_poignee.bg_color = COULEUR_POIGNEE
	style_poignee.border_color = Color(COULEUR_CUIVRE, 0.55)
	style_poignee.set_border_width_all(1)
	style_poignee.set_corner_radius_all(8)

	poignee.name = "Poignee"
	poignee.mouse_filter = Control.MOUSE_FILTER_STOP
	poignee.mouse_default_cursor_shape = Control.CURSOR_MOVE
	poignee.gui_input.connect(_glisser)
	poignee.draw.connect(_dessiner_poignee)
	add_child(poignee)

	get_viewport().size_changed.connect(placer)


# Range les éléments de gauche à droite dans le cadre
func ranger(p_elements: Array):
	elements = p_elements
	for element: Control in elements:
		element.reparent(self, false)
		element.set_anchors_preset(Control.PRESET_TOP_LEFT)
		element.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if element is Hud:
			element.scale = Vector2.ONE * ECHELLE_FIOLES
	disposer()


func taille_element(element: Control) -> Vector2:
	return element.get_combined_minimum_size() * element.scale


func disposer():
	var x := MARGE_GAUCHE
	poignee.position = Vector2(x, (HAUTEUR - HAUTEUR_POIGNEE) / 2.0)
	poignee.size = Vector2(LARGEUR_POIGNEE, HAUTEUR_POIGNEE)
	x += LARGEUR_POIGNEE + ECART
	for element: Control in elements:
		if element is BarreSorts:
			# Filet de cuivre entre les fioles et les sorts
			x_separateur = x
			x += 2.0 + ECART
		element.size = element.get_combined_minimum_size()
		var taille := taille_element(element)
		if element is Hud:
			element.position = Vector2(x, HAUTEUR - MARGE_BAS_FIOLES - taille.y)
			debordement_haut = maxf(0.0, -element.position.y)
		else:
			element.position = Vector2(x, (HAUTEUR - taille.y) / 2.0)
		x += taille.x + ECART
	size = Vector2(x - ECART + MARGE_DROITE, HAUTEUR)
	custom_minimum_size = size
	placer()
	queue_redraw()


## Place la barre à la position retenue (ou en bas à droite), dans l'écran.
func placer() -> void:
	var voulu: Vector2 = Preferences.options.get("barre_position", POSITION_DEFAUT)
	position = borner(position_defaut() if voulu.x < 0.0 else voulu)


func position_defaut() -> Vector2:
	var ecran := get_viewport_rect().size
	return Vector2(ecran.x - size.x - MARGE_ECRAN, ecran.y - size.y - MARGE_ECRAN)


## Garde la barre entière dans l'écran ; la colle aux bords proches.
func borner(p: Vector2, aimant := false) -> Vector2:
	var ecran := get_viewport_rect().size
	var minimum := Vector2(MARGE_ECRAN, MARGE_ECRAN + debordement_haut)
	var maximum := Vector2(
		maxf(minimum.x, ecran.x - size.x - MARGE_ECRAN),
		maxf(minimum.y, ecran.y - size.y - MARGE_ECRAN))
	p = p.clamp(minimum, maximum)
	if aimant:
		if p.x - minimum.x < AIMANT:
			p.x = minimum.x
		elif maximum.x - p.x < AIMANT:
			p.x = maximum.x
		if p.y - minimum.y < AIMANT:
			p.y = minimum.y
		elif maximum.y - p.y < AIMANT:
			p.y = maximum.y
	return p


## Appui sur la poignée : la barre suit ensuite la souris jusqu'au relâchement
## (suivi global dans _input, même si la souris quitte la poignée).
func _glisser(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		glisse = true
		debut_souris = get_global_mouse_position()
		debut_position = position
		poignee.accept_event()


func _input(e: InputEvent) -> void:
	if not glisse:
		return
	if e is InputEventMouseMotion:
		position = borner(debut_position + get_global_mouse_position() - debut_souris)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		glisse = false
		position = borner(position, true)
		Preferences.options.barre_position = position
		Preferences.enregistrer()
		get_viewport().set_input_as_handled()


## Remet la barre en bas à droite (Paramètres › Combat).
func reinitialiser() -> void:
	Preferences.options.barre_position = POSITION_DEFAUT
	placer()


func _draw():
	var cadre := Rect2(Vector2.ZERO, size)
	draw_style_box(style_fond, cadre)
	draw_style_box(style_anneau, cadre.grow(-2.0))
	draw_style_box(style_reflet, cadre.grow(-5.0))
	if x_separateur > 0.0:
		var haut := HAUTEUR * 0.18
		draw_line(Vector2(x_separateur + 1, haut), Vector2(x_separateur + 1, HAUTEUR - haut), Color(COULEUR_CUIVRE, 0.85), 2.0)


func _dessiner_poignee() -> void:
	poignee.draw_style_box(style_poignee, Rect2(Vector2.ZERO, poignee.size))
	var cote := 4.0
	var depart := Vector2(poignee.size.x / 2.0 - cote - 2.0, poignee.size.y / 2.0 - cote * 1.5 - 5.0)
	for rangee in 3:
		for colonne in 2:
			var centre := depart + Vector2(colonne * (cote + 4.0) + cote / 2.0, rangee * (cote + 5.0) + cote / 2.0)
			poignee.draw_circle(centre, cote / 2.0, COULEUR_POINTS)
