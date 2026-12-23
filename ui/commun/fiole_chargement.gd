class_name FioleChargement
extends Control
## Indicateur de chargement minimaliste : une fiole blanche dessinée au trait,
## qui se remplit puis se vide d'un liquide blanc ondulé (v0.6.5).
##
## Sans dépendance au menu : utilisable dans un écran de chargement, un bouton,
## une file d'attente… La taille suit celle du contrôle (carrée de préférence).

const PERIODE := 2.4

@export var couleur := Color.WHITE
@export var epaisseur := 0.0

var _temps := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_temps += delta
		queue_redraw()

func _draw() -> void:
	var cote := minf(size.x, size.y)
	if cote <= 0.0:
		return
	var epaisseur_trait := epaisseur if epaisseur > 0.0 else maxf(1.5, cote * 0.035)
	var centre := Vector2(size.x / 2.0, size.y / 2.0 + cote * 0.12)
	var r := cote * 0.3
	var col_haut := size.y / 2.0 - cote * 0.42
	var demi_col := r * 0.32
	var depart := centre.y - sqrt(maxf(0.0, r * r - demi_col * demi_col))

	# Niveau du liquide : monte puis redescend, avec une petite vague.
	var phase := fmod(_temps, PERIODE) / PERIODE
	var niveau := 0.5 - 0.5 * cos(phase * TAU)
	var surface := centre.y + r - niveau * r * 1.75
	var amplitude := r * 0.07
	# Liquide en bandes verticales (pas de triangulation, donc aucun polygone
	# dégénéré quand la surface touche le bord de la panse).
	var pas := 32
	var remplissage := Color(couleur, 0.85)
	var couleurs := PackedColorArray([remplissage, remplissage, remplissage, remplissage])
	var precedent := Vector2.ZERO
	var interieur := r - epaisseur_trait * 0.5
	for i in pas + 1:
		var x := -interieur + 2.0 * interieur * i / pas
		var bord := sqrt(maxf(0.0, interieur * interieur - x * x))
		var haut := clampf(surface + sin(_temps * 4.0 + x / r * 3.0) * amplitude - centre.y, -bord, bord)
		var colonne := Vector2(haut, bord)
		if i > 0 and niveau > 0.02:
			var x0 := x - 2.0 * interieur / pas
			if precedent.y - precedent.x > 0.3 or colonne.y - colonne.x > 0.3:
				draw_primitive(PackedVector2Array([
					centre + Vector2(x0, precedent.x), centre + Vector2(x, colonne.x),
					centre + Vector2(x, colonne.y), centre + Vector2(x0, precedent.y)]),
					couleurs, PackedVector2Array())
		precedent = colonne

	# Contour : panse ronde ouverte en haut, col et rebord.
	var ouverture := asin(clampf(demi_col / r, 0.0, 1.0))
	draw_arc(centre, r, -PI / 2.0 + ouverture, 1.5 * PI - ouverture, 48, couleur, epaisseur_trait, true)
	draw_line(Vector2(centre.x - demi_col, depart), Vector2(centre.x - demi_col, col_haut), couleur, epaisseur_trait, true)
	draw_line(Vector2(centre.x + demi_col, depart), Vector2(centre.x + demi_col, col_haut), couleur, epaisseur_trait, true)
	draw_line(Vector2(centre.x - demi_col * 1.5, col_haut), Vector2(centre.x + demi_col * 1.5, col_haut), couleur, epaisseur_trait, true)
