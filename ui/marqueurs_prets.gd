class_name MarqueursPrets
extends Node2D

var positions: Array[Vector2] = []
var animation := 0.0


func _ready() -> void:
	z_index = 30


func actualiser(
	etat: EtatCombat,
	camera: Camera3D,
	noeuds: Dictionary,
	delta: float
) -> void:
	positions.clear()

	animation += delta * 3.0

	if etat.phase != EtatCombat.Phase.PLACEMENT:
		queue_redraw()
		return

	for entite in etat.entites:
		if not etat.est_pret(entite):
			continue

		if not noeuds.has(entite):
			continue

		var vue: EntiteVue = noeuds[entite]

		var tete := (
			vue.global_position
			+ Vector3.UP * vue.hauteur()
		)

		if camera.is_position_behind(tete):
			continue

		var point := camera.unproject_position(tete)

		point.y -= 32.0
		point.y += sin(animation) * 4.0

		positions.append(point)

	queue_redraw()


func _draw() -> void:
	for point in positions:
		draw_set_transform(
			point,
			deg_to_rad(-25.0),
			Vector2(0.85, 0.85)
		)

		# Forme de la palette.
		var forme := PackedVector2Array([
			Vector2(-21, -6),
			Vector2(-19, -14),
			Vector2(-10, -20),
			Vector2(3, -21),
			Vector2(15, -16),
			Vector2(21, -7),
			Vector2(21, 5),
			Vector2(15, 15),
			Vector2(4, 20),
			Vector2(-9, 18),
			Vector2(-19, 11),
			Vector2(-21, 5),
			Vector2(-12, 4),
			Vector2(-10, -1),
			Vector2(-14, -5)
		])

		# Bois et contour.
		draw_colored_polygon(forme, Color("#d4ad75"))

		var contour := forme.duplicate()
		contour.append(forme[0])

		draw_polyline(
			contour,
			Color("#68462e"),
			2.5,
			true
		)

		# Trou du pouce.
		draw_circle(Vector2(-3, 10), 4.5, Color("#68462e"))

		# Les cinq couleurs.
		var couleurs: Array[Color] = [
			Color("#e34c50"),
			Color("#f2d34b"),
			Color("#459de0"),
			Color("#63c45d"),
			Color("#b66be5")
		]

		var taches: Array[Vector2] = [
			Vector2(-10, -12),
			Vector2(1, -14),
			Vector2(12, -9),
			Vector2(14, 2),
			Vector2(8, 12)
		]

		for i in couleurs.size():
			draw_circle(taches[i], 4.8, couleurs[i].darkened(0.3))
			draw_circle(taches[i], 4.0, couleurs[i])

			draw_circle(
				taches[i] + Vector2(-1, -1.5),
				1.3,
				couleurs[i].lightened(0.4)
			)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
