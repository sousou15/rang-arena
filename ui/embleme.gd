class_name Embleme
extends Node2D

enum Forme {
	ETOILE,
	BOTTE,
	BOUCLIER,
	COEUR,
	ANCRE,
	ENTRAVE,
	TENACITE,
	GOUTTE
}

const REMPLISSAGE := Color(1.0, 0.96, 0.85, 0.5)
const REVERS := Color(1.0, 0.96, 0.85, 0.75)
const SEMELLE := Color(0.25, 0.13, 0.06, 0.75)
const CONTOUR := Color(0.25, 0.13, 0.06, 0.8)
const EPAISSEUR := 14.0
const RAYON_ETOILE := 220.0
const RAYON_CREUX := 105.0

var forme: Forme
var teinte := Color.TRANSPARENT


func _init(p_forme: Forme):
	forme = p_forme


func _draw():
	match forme:
		Forme.ETOILE:
			dessiner_etoile()

		Forme.BOTTE:
			dessiner_botte()

		Forme.BOUCLIER:
			dessiner_bouclier()

		Forme.COEUR:
			dessiner_coeur()

		Forme.ANCRE:
			dessiner_ancre()

		Forme.ENTRAVE:
			dessiner_entrave()

		Forme.TENACITE:
			dessiner_tenacite()

		Forme.GOUTTE:
			dessiner_goutte()


func dessiner_etoile():
	var points := PackedVector2Array()

	for i in 10:
		var rayon := RAYON_ETOILE if i % 2 == 0 else RAYON_CREUX

		points.append(
			Vector2.from_angle(
				-PI / 2.0 + i * PI / 5.0
			) * rayon
		)

	dessiner_piece(points, REMPLISSAGE)


func dessiner_botte():
	# Tige et pied.
	dessiner_piece(PackedVector2Array([
		Vector2(-120, -130),
		Vector2(50, -130),
		Vector2(38, -50),
		Vector2(45, 5),
		Vector2(80, 35),
		Vector2(145, 50),
		Vector2(190, 72),
		Vector2(212, 105),
		Vector2(215, 140),
		Vector2(-125, 140),
		Vector2(-135, 85),
		Vector2(-112, 20),
		Vector2(-110, -50)
	]), REMPLISSAGE)

	# Revers.
	dessiner_piece(PackedVector2Array([
		Vector2(-145, -200),
		Vector2(75, -200),
		Vector2(65, -125),
		Vector2(-135, -125)
	]), REVERS)

	# Semelle et talon.
	dessiner_piece(PackedVector2Array([
		Vector2(-135, 140),
		Vector2(220, 140),
		Vector2(215, 178),
		Vector2(5, 178),
		Vector2(-10, 165),
		Vector2(-40, 165),
		Vector2(-45, 195),
		Vector2(-135, 195)
	]), SEMELLE)

	# Lacets.
	for y in [-80.0, -35.0, 10.0]:
		draw_line(
			Vector2(-5, y),
			Vector2(42, y + 12),
			CONTOUR,
			EPAISSEUR,
			true
		)


func dessiner_bouclier() -> void:
	dessiner_piece(PackedVector2Array([
		Vector2(-170, -180),
		Vector2(170, -180),
		Vector2(155, 20),
		Vector2(100, 120),
		Vector2(0, 200),
		Vector2(-100, 120),
		Vector2(-155, 20)
	]), REMPLISSAGE)


func dessiner_coeur() -> void:
	dessiner_piece(PackedVector2Array([
		Vector2(0, -100),
		Vector2(-70, -175),
		Vector2(-150, -175),
		Vector2(-205, -120),
		Vector2(-210, -40),
		Vector2(-165, 40),
		Vector2(0, 200),
		Vector2(165, 40),
		Vector2(210, -40),
		Vector2(205, -120),
		Vector2(150, -175),
		Vector2(70, -175)
	]), Color("#ff7777"))


func dessiner_ancre() -> void:
	var couleur := (
		teinte if teinte.a > 0.0
		else Color("#f0d4a3")
	)

	# Anneau supérieur.
	draw_arc(
		Vector2(0, -155),
		45.0,
		0.0,
		TAU,
		32,
		couleur,
		38.0,
		true
	)

	# Tige centrale.
	draw_line(
		Vector2(0, -110),
		Vector2(0, 175),
		couleur,
		45.0,
		true
	)

	# Traverse.
	draw_line(
		Vector2(-100, -65),
		Vector2(100, -65),
		couleur,
		38.0,
		true
	)

	# Partie inférieure.
	draw_arc(
		Vector2(0, 25),
		150.0,
		0.0,
		PI,
		32,
		couleur,
		45.0,
		true
	)

	# Pointes.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-205, 45),
			Vector2(-145, -55),
			Vector2(-85, 45)
		]),
		couleur
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(205, 45),
			Vector2(145, -55),
			Vector2(85, 45)
		]),
		couleur
	)


func dessiner_entrave() -> void:
	var vert := Color("#79c96a")
	var sombre := Color("#201729")
	var clair := Color("#bceaa0")

	# Variante B : flèche freinée.
	dessiner_piece(PackedVector2Array([
		Vector2(-210, -70),
		Vector2(25, -70),
		Vector2(25, -165),
		Vector2(215, 0),
		Vector2(25, 165),
		Vector2(25, 70),
		Vector2(-210, 70)
	]), vert)

	# Deux freins en chevron.
	for x in [-110.0, -25.0]:
		draw_polyline(
			PackedVector2Array([
				Vector2(x + 25, -70),
				Vector2(x - 25, 0),
				Vector2(x + 25, 70)
			]),
			sombre,
			38.0,
			true
		)

	# Reflet sur la pointe.
	draw_polyline(
		PackedVector2Array([
			Vector2(65, -75),
			Vector2(150, 0),
			Vector2(65, 75)
		]),
		clair,
		14.0,
		true
	)


func dessiner_tenacite() -> void:
	# Bouclier distinct de celui des points de protection.
	dessiner_bouclier()

	# Coche centrale.
	draw_polyline(
		PackedVector2Array([
			Vector2(-95, -10),
			Vector2(-25, 65),
			Vector2(100, -85)
		]),
		Color("#201729"),
		48.0,
		true
	)


func dessiner_goutte() -> void:
	dessiner_piece(PackedVector2Array([
		Vector2(0, -220),
		Vector2(55, -130),
		Vector2(120, -45),
		Vector2(165, 30),
		Vector2(175, 95),
		Vector2(145, 160),
		Vector2(85, 205),
		Vector2(0, 220),
		Vector2(-85, 205),
		Vector2(-145, 160),
		Vector2(-175, 95),
		Vector2(-165, 30),
		Vector2(-120, -45),
		Vector2(-55, -130)
	]), REMPLISSAGE)

	# Reflet dans la goutte.
	draw_polyline(
		PackedVector2Array([
			Vector2(-85, 15),
			Vector2(-110, 75),
			Vector2(-90, 130)
		]),
		Color(1.0, 1.0, 1.0, 0.65),
		22.0,
		true
	)


func dessiner_piece(
	points: PackedVector2Array,
	couleur: Color
):
	var remplissage := couleur
	var bord := CONTOUR
	var epaisseur := EPAISSEUR

	if teinte.a > 0.0:
		remplissage = teinte
		bord = Color(0.1, 0.06, 0.12)
		epaisseur = 28.0

		if couleur == SEMELLE:
			remplissage = teinte.darkened(0.35)

	draw_colored_polygon(points, remplissage)

	var contour := points.duplicate()
	contour.append(points[0])

	draw_polyline(
		contour,
		bord,
		epaisseur,
		true
	)
