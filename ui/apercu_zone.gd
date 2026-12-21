@tool
class_name ApercuZone
extends Control

signal case_cliquee(cellule: Vector2i)

const COULEUR_VIDE := Color("#35263f")
const COULEUR_ZONE := Color("#a855c4")
const COULEUR_CENTRE := Color("#e4ad55")
const COULEUR_BORD := Color("#574263")
const COULEUR_BORD_ZONE := Color("#dc8df1")

var cases: Array[Vector2i] = []
var rayon_affichage := 2
var modifiable := false


func _init(p_cases: Array[Vector2i] = []):
	cases.assign(p_cases)

	custom_minimum_size = Vector2(110, 110)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	resized.connect(queue_redraw)
	queue_redraw()


func configurer(
	p_cases: Array[Vector2i],
	p_rayon: int = 2,
	p_modifiable: bool = false
) -> void:
	cases.assign(p_cases)

	rayon_affichage = maxi(2, p_rayon)
	modifiable = p_modifiable

	mouse_filter = (
		Control.MOUSE_FILTER_STOP if modifiable
		else Control.MOUSE_FILTER_IGNORE
	)

	queue_redraw()


func demi_grille() -> int:
	var demi := rayon_affichage

	for cellule in cases:
		demi = maxi(demi, absi(cellule.x))
		demi = maxi(demi, absi(cellule.y))

	return demi


func taille_case() -> float:
	var dimension := demi_grille() * 2 + 1

	return minf(
		size.x,
		size.y
	) / float(dimension)


func coin_grille() -> Vector2:
	var dimension := demi_grille() * 2 + 1

	return (
		size
		- Vector2.ONE * taille_case() * dimension
	) / 2.0


func _draw() -> void:
	var demi := demi_grille()
	var taille := taille_case()

	if taille <= 0.0:
		return

	var coin := coin_grille()
	var marge := minf(1.0, taille * 0.08)

	for x in range(-demi, demi + 1):
		for y in range(-demi, demi + 1):
			var cellule := Vector2i(x, y)
			var dans_zone := cellule in cases

			var couleur := (
				COULEUR_ZONE if dans_zone
				else COULEUR_VIDE
			)

			var bord := (
				COULEUR_BORD_ZONE if dans_zone
				else COULEUR_BORD
			)

			var position_case := (
				coin
				+ Vector2(x + demi, y + demi) * taille
				+ Vector2.ONE * marge
			)

			var rectangle := Rect2(
				position_case,
				Vector2.ONE * (taille - marge * 2.0)
			)

			draw_rect(rectangle, couleur)
			draw_rect(rectangle, bord, false, 1.0)

			# L'origine n'est pas forcément affectée.
			if cellule == Vector2i.ZERO:
				draw_rect(
					rectangle,
					COULEUR_CENTRE,
					false,
					2.0
				)


func _gui_input(event: InputEvent) -> void:
	if not modifiable:
		return

	if not event is InputEventMouseButton:
		return

	var souris := event as InputEventMouseButton

	if not souris.pressed:
		return

	if souris.button_index != MOUSE_BUTTON_LEFT:
		return

	var taille := taille_case()

	if taille <= 0.0:
		return

	var position_grille := (
		souris.position - coin_grille()
	) / taille

	var demi := demi_grille()

	var cellule := Vector2i(
		floori(position_grille.x) - demi,
		floori(position_grille.y) - demi
	)

	if absi(cellule.x) > demi:
		return

	if absi(cellule.y) > demi:
		return

	case_cliquee.emit(cellule)
	accept_event()
