class_name IconeVectorielle
extends Control
## Petites icônes au trait (v0.6.6), dessinées sur une grille de 24 unités et
## mises à l'échelle : nettes à toutes les tailles, sans fichier image.
## Formes : corbeille, copier, coller, envoyer, couronne, echange, sortie,
## coeur, globe, roue (cercle chromatique), coche, plus, chevron_g, chevron_d,
## stats, historique, epee, croix_soin, bouclier ; caractéristiques (v0.6.7) :
## vitalite, pa, pm, portee, intensite, critique, amplification, resistances,
## emprise, entrave, tenacite, concentration ; écran de connexion :
## enveloppe, cadenas, oeil, oeil_barre, son, son_coupe, pause, lecture, croix.

var forme := "corbeille"
var couleur := Color("f0b85a")
var epaisseur := 2.0


static func creer(nom: String, teinte: Color, taille: Vector2, largeur_trait := 2.0) -> IconeVectorielle:
	var i := IconeVectorielle.new()
	i.forme = nom
	i.couleur = teinte
	i.epaisseur = largeur_trait
	i.size = taille
	i.custom_minimum_size = taille
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _ligne(points: Array, k: float, fermer := false) -> void:
	var p := PackedVector2Array()
	for v in points:
		p.append(v * k)
	if fermer:
		p.append(points[0] * k)
	draw_polyline(p, couleur, epaisseur, true)


func _draw() -> void:
	var k := minf(size.x, size.y) / 24.0
	match forme:
		"de":
			var face := PackedVector2Array()
			for v in [Vector2(12,1),Vector2(23,12),Vector2(12,23),Vector2(1,12)]:
				face.append(v*k)
			draw_colored_polygon(face, couleur)
			for v in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_circle((Vector2(12,12) + v*5)*k, 1.45*k, Color("29132c"), true, -1, true)
		"restaurer":
			draw_arc(Vector2(12,12)*k, 8*k, -2.52, 2.39, 44, couleur, epaisseur, true)
			_ligne([Vector2(5,2),Vector2(5,8),Vector2(11,8)], k)
		"corbeille":
			_ligne([Vector2(4, 7), Vector2(20, 7)], k)
			_ligne([Vector2(9, 7), Vector2(9, 4.5), Vector2(15, 4.5), Vector2(15, 7)], k)
			_ligne([Vector2(6.5, 7), Vector2(7.5, 20), Vector2(16.5, 20), Vector2(17.5, 7)], k)
			_ligne([Vector2(10, 11), Vector2(10, 16.5)], k)
			_ligne([Vector2(14, 11), Vector2(14, 16.5)], k)
		"copier":
			_ligne([Vector2(9, 9), Vector2(20, 9), Vector2(20, 20), Vector2(9, 20)], k, true)
			_ligne([Vector2(5, 15), Vector2(4, 15), Vector2(4, 4), Vector2(15, 4), Vector2(15, 5)], k)
		"coller":
			_ligne([Vector2(16, 4), Vector2(18, 4), Vector2(19, 5), Vector2(19, 20), Vector2(5, 20),
				Vector2(5, 5), Vector2(6, 4), Vector2(8, 4)], k)
			_ligne([Vector2(8, 2.5), Vector2(16, 2.5), Vector2(16, 6), Vector2(8, 6)], k, true)
			_ligne([Vector2(9, 12), Vector2(15, 12)], k)
			_ligne([Vector2(9, 16), Vector2(13, 16)], k)
		"envoyer":
			_ligne([Vector2(22, 2), Vector2(11, 13)], k)
			_ligne([Vector2(22, 2), Vector2(15, 22), Vector2(11, 13), Vector2(2, 9)], k, true)
		"couronne":
			var p := PackedVector2Array()
			for v in [Vector2(3, 18), Vector2(4, 7), Vector2(9, 12), Vector2(12, 5), Vector2(15, 12),
					Vector2(20, 7), Vector2(21, 18)]:
				p.append(v * k)
			draw_colored_polygon(p, couleur)
			draw_rect(Rect2(Vector2(3, 19) * k, Vector2(18, 2.2) * k), couleur)
		"echange":
			_ligne([Vector2(4, 8), Vector2(20, 8)], k)
			_ligne([Vector2(16, 4), Vector2(20, 8), Vector2(16, 12)], k)
			_ligne([Vector2(20, 16), Vector2(4, 16)], k)
			_ligne([Vector2(8, 12), Vector2(4, 16), Vector2(8, 20)], k)
		"sortie":
			_ligne([Vector2(10, 4), Vector2(4, 4), Vector2(4, 20), Vector2(10, 20)], k)
			_ligne([Vector2(9, 12), Vector2(21, 12)], k)
			_ligne([Vector2(17, 8), Vector2(21, 12), Vector2(17, 16)], k)
		"coeur":
			var c := PackedVector2Array()
			for i in 33:
				var t := TAU * i / 32.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
				c.append((Vector2(12, 11) + Vector2(x, y) * 0.58) * k)
			draw_colored_polygon(c, couleur)
		"globe":
			draw_arc(Vector2(12, 12) * k, 9 * k, 0, TAU, 40, couleur, epaisseur, true)
			_ligne([Vector2(3, 12), Vector2(21, 12)], k)
			var meridien := PackedVector2Array()
			for i in 25:
				var a := -PI / 2 + PI * i / 24.0
				meridien.append((Vector2(12, 12) + Vector2(cos(a) * 4.2, sin(a) * 9)) * k)
			draw_polyline(meridien, couleur, epaisseur, true)
			var oppose := PackedVector2Array()
			for v in meridien:
				oppose.append(Vector2(24 * k - v.x, v.y))
			draw_polyline(oppose, couleur, epaisseur, true)
			_ligne([Vector2(5, 7.5), Vector2(19, 7.5)], k)
			_ligne([Vector2(5, 16.5), Vector2(19, 16.5)], k)
		"roue":
			var centre := size / 2.0
			var rayon := minf(size.x, size.y) / 2.0
			draw_circle(centre, rayon, Color(0.94, 0.72, 0.35, 0.7))
			draw_circle(centre, rayon - 1, Color("2a1430"))
			var segments := 48
			for i in segments:
				var a0 := TAU * i / segments - PI / 2
				var a1 := TAU * (i + 1) / segments - PI / 2
				var teinte := Color.from_hsv(float(i) / segments, 0.72, 1.0)
				var r := rayon - 3
				draw_colored_polygon(PackedVector2Array([centre, centre + Vector2(cos(a0), sin(a0)) * r,
					centre + Vector2(cos(a1), sin(a1)) * r]), teinte)
			draw_circle(centre, rayon * 0.36, Color(1, 1, 1, 0.85))
			draw_circle(centre, rayon * 0.28, Color("1d0c21"))
		"coche":
			_ligne([Vector2(5, 12.5), Vector2(10, 17.5), Vector2(19.5, 7)], k)
		"plus":
			_ligne([Vector2(12, 5), Vector2(12, 19)], k)
			_ligne([Vector2(5, 12), Vector2(19, 12)], k)
		"chevron_g":
			_ligne([Vector2(15, 5), Vector2(8, 12), Vector2(15, 19)], k)
		"chevron_d":
			_ligne([Vector2(9, 5), Vector2(16, 12), Vector2(9, 19)], k)
		"stats":
			for seg in [[4, 20, 4, 10], [10, 20, 10, 4], [16, 20, 16, 13], [22, 20, 2, 20]]:
				_ligne([Vector2(seg[0], seg[1]), Vector2(seg[2], seg[3])], k)
		"historique":
			draw_arc(Vector2(12, 12) * k, 9 * k, deg_to_rad(-140), deg_to_rad(180), 32, couleur, epaisseur, true)
			_ligne([Vector2(3, 4), Vector2(3, 9), Vector2(8, 9)], k)
			_ligne([Vector2(12, 7), Vector2(12, 12), Vector2(15, 14)], k)
		"epee":
			_ligne([Vector2(19, 3), Vector2(21, 3), Vector2(21, 5), Vector2(9, 17)], k)
			_ligne([Vector2(19, 3), Vector2(7, 15)], k)
			_ligne([Vector2(5, 13), Vector2(11, 19)], k)
			_ligne([Vector2(7.5, 16.5), Vector2(4, 20)], k)
		"croix_soin":
			var croix := PackedVector2Array()
			for v in [Vector2(9, 3), Vector2(15, 3), Vector2(15, 9), Vector2(21, 9), Vector2(21, 15),
					Vector2(15, 15), Vector2(15, 21), Vector2(9, 21), Vector2(9, 15), Vector2(3, 15),
					Vector2(3, 9), Vector2(9, 9)]:
				croix.append(v * k)
			draw_colored_polygon(croix, couleur)
		"brise":
			_ligne([Vector2(13,3),Vector2(10,11),Vector2(14,13),Vector2(12,21)],k)
			_ligne([Vector2(12, 3), Vector2(20, 6), Vector2(19, 13), Vector2(12, 21), Vector2(5, 13),
				Vector2(4, 6)], k, true)
		"bouclier":
			_ligne([Vector2(12, 3), Vector2(20, 6), Vector2(19, 13), Vector2(12, 21), Vector2(5, 13),
				Vector2(4, 6)], k, true)
		"enveloppe":
			_ligne([Vector2(2, 5), Vector2(22, 5), Vector2(22, 19), Vector2(2, 19)], k, true)
			_ligne([Vector2(2.5, 5.5), Vector2(12, 13), Vector2(21.5, 5.5)], k)
		"cadenas":
			_ligne([Vector2(4, 10), Vector2(20, 10), Vector2(20, 21), Vector2(4, 21)], k, true)
			draw_arc(Vector2(12, 10) * k, 5 * k, PI, TAU, 16, couleur, epaisseur, true)
			_ligne([Vector2(12, 14.5), Vector2(12, 17.5)], k)
		"oeil", "oeil_barre":
			var paupiere := PackedVector2Array()
			for i in 17:
				var t := PI * i / 16.0
				paupiere.append((Vector2(12, 12) + Vector2(-cos(t) * 10, -sin(t) * 6.5)) * k)
			for i in 17:
				var t := PI * i / 16.0
				paupiere.append((Vector2(12, 12) + Vector2(cos(t) * 10, sin(t) * 6.5)) * k)
			draw_polyline(paupiere, couleur, epaisseur, true)
			draw_arc(Vector2(12, 12) * k, 3 * k, 0, TAU, 20, couleur, epaisseur, true)
			if forme == "oeil_barre":
				_ligne([Vector2(4, 20), Vector2(20, 4)], k)
		"son", "son_coupe":
			_ligne([Vector2(2, 9), Vector2(6, 9), Vector2(12, 4), Vector2(12, 20), Vector2(6, 15), Vector2(2, 15)], k, true)
			if forme == "son":
				draw_arc(Vector2(13, 12) * k, 4.5 * k, -PI / 3, PI / 3, 12, couleur, epaisseur, true)
				draw_arc(Vector2(13, 12) * k, 8.5 * k, -PI / 3, PI / 3, 16, couleur, epaisseur, true)
			else:
				_ligne([Vector2(16, 9), Vector2(22, 15)], k)
				_ligne([Vector2(16, 15), Vector2(22, 9)], k)
		"pause":
			_ligne([Vector2(7, 4), Vector2(10, 4), Vector2(10, 20), Vector2(7, 20)], k, true)
			_ligne([Vector2(14, 4), Vector2(17, 4), Vector2(17, 20), Vector2(14, 20)], k, true)
		"lecture":
			_ligne([Vector2(6, 4), Vector2(20, 12), Vector2(6, 20)], k, true)
		"croix":
			_ligne([Vector2(5, 5), Vector2(19, 19)], k)
			_ligne([Vector2(5, 19), Vector2(19, 5)], k)
		"vitalite":
			var c := PackedVector2Array()
			for i in 33:
				var t := TAU * i / 32.0
				c.append((Vector2(12, 11.5) + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * 0.5) * k)
			draw_polyline(c, couleur, epaisseur, true)
		"pa":
			_ligne([Vector2(13, 2), Vector2(4, 14), Vector2(11, 14), Vector2(10, 22), Vector2(19, 10), Vector2(12, 10)], k, true)
		"pm":
			_ligne([Vector2(12, 3), Vector2(12, 21)], k)
			_ligne([Vector2(3, 12), Vector2(21, 12)], k)
			_ligne([Vector2(9, 6), Vector2(12, 3), Vector2(15, 6)], k)
			_ligne([Vector2(9, 18), Vector2(12, 21), Vector2(15, 18)], k)
			_ligne([Vector2(6, 9), Vector2(3, 12), Vector2(6, 15)], k)
			_ligne([Vector2(18, 9), Vector2(21, 12), Vector2(18, 15)], k)
		"portee":
			draw_arc(Vector2(12, 12) * k, 4 * k, 0, TAU, 24, couleur, epaisseur, true)
			_ligne([Vector2(12, 2), Vector2(12, 7)], k)
			_ligne([Vector2(12, 17), Vector2(12, 22)], k)
			_ligne([Vector2(2, 12), Vector2(7, 12)], k)
			_ligne([Vector2(17, 12), Vector2(22, 12)], k)
		"intensite":
			var flamme := PackedVector2Array()
			for v in [Vector2(12, 2), Vector2(13.5, 6), Vector2(17, 10), Vector2(17, 14), Vector2(15.5, 18), Vector2(12, 19.5),
					Vector2(8.5, 18), Vector2(7, 14), Vector2(8, 10.5), Vector2(9, 8), Vector2(11, 11), Vector2(12, 7), Vector2(12, 2)]:
				flamme.append(v * k)
			draw_polyline(flamme, couleur, epaisseur, true)
		"critique":
			var etoile := PackedVector2Array()
			for i in 11:
				var a := -PI / 2 + i * PI / 5
				var r := 9.5 if i % 2 == 0 else 4.2
				etoile.append((Vector2(12, 12.5) + Vector2(cos(a), sin(a)) * r) * k)
			draw_polyline(etoile, couleur, epaisseur, true)
		"amplification":
			_ligne([Vector2(6, 11), Vector2(12, 5), Vector2(18, 11)], k)
			_ligne([Vector2(6, 19), Vector2(12, 13), Vector2(18, 19)], k)
		"resistances":
			_ligne([Vector2(12, 3), Vector2(20, 6), Vector2(19, 13), Vector2(12, 21), Vector2(5, 13), Vector2(4, 6)], k, true)
			_ligne([Vector2(12, 7), Vector2(12, 16)], k)
		"emprise":
			draw_arc(Vector2(9, 15) * k, 4 * k, 0, TAU, 24, couleur, epaisseur, true)
			draw_arc(Vector2(15, 9) * k, 4 * k, 0, TAU, 24, couleur, epaisseur, true)
		"entrave":
			draw_arc(Vector2(12, 5.5) * k, 2.5 * k, 0, TAU, 20, couleur, epaisseur, true)
			_ligne([Vector2(12, 8), Vector2(12, 21)], k)
			_ligne([Vector2(8, 21), Vector2(16, 21)], k)
			draw_arc(Vector2(12, 13) * k, 7 * k, 0.15, PI - 0.15, 20, couleur, epaisseur, true)
		"tenacite":
			_ligne([Vector2(3, 20), Vector2(9, 10), Vector2(13, 16), Vector2(16, 12), Vector2(21, 20)], k, true)
		"concentration":
			var oeil := PackedVector2Array()
			for i in 25:
				var t := PI * i / 24.0
				oeil.append((Vector2(12, 12) + Vector2(-cos(t) * 10, -sin(t) * 6)) * k)
			for i in 25:
				var t := PI * i / 24.0
				oeil.append((Vector2(12, 12) + Vector2(cos(t) * 10, sin(t) * 6)) * k)
			draw_polyline(oeil, couleur, epaisseur, true)
			draw_arc(Vector2(12, 12) * k, 3 * k, 0, TAU, 20, couleur, epaisseur, true)
