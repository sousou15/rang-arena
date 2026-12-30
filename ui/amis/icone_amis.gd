class_name IconeAmis
extends Control
# Icônes du menu Amis dessinées à la main (aucune image à importer) :
# silhouette façon MSN, ajout d'ami, cloche, épées croisées, pastille d'état.

enum Forme { PERSONNE, AJOUT, CLOCHE, EPEES, POINT, FERMER, POINTS }

const OR := Color("#eac18a")
const VERT := Color("#7ddc5c")
const GRIS := Color("#8d8296")

var forme := Forme.PERSONNE
var couleur := OR


static func creer(p_forme: Forme, p_couleur: Color, taille: Vector2) -> IconeAmis:
	var i := IconeAmis.new()
	i.forme = p_forme
	i.couleur = p_couleur
	i.custom_minimum_size = taille
	i.size = taille
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	var w := size.x
	var h := size.y
	match forme:
		Forme.PERSONNE:
			_personne(Vector2(w * 0.5, h * 0.5), minf(w, h))
		Forme.AJOUT:
			_personne(Vector2(w * 0.4, h * 0.5), minf(w, h) * 0.9)
			var c := Vector2(w * 0.8, h * 0.42)
			var l := h * 0.16
			draw_line(c - Vector2(l, 0), c + Vector2(l, 0), couleur, h * 0.09)
			draw_line(c - Vector2(0, l), c + Vector2(0, l), couleur, h * 0.09)
		Forme.CLOCHE:
			var pts := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				pts.append(Vector2(w * 0.5 + cos(a) * w * 0.26, h * 0.42 + sin(a) * h * 0.26))
			pts.append(Vector2(w * 0.8, h * 0.72))
			pts.append(Vector2(w * 0.2, h * 0.72))
			pts.append(pts[0])
			draw_polyline(pts, couleur, w * 0.067, true)
			draw_circle(Vector2(w * 0.5, h * 0.82), h * 0.09, couleur)
			draw_circle(Vector2(w * 0.5, h * 0.14), h * 0.06, couleur)
		Forme.EPEES:
			var e := h * 0.11
			draw_line(Vector2(w * 0.18, h * 0.18), Vector2(w * 0.8, h * 0.8), couleur, e)
			draw_line(Vector2(w * 0.82, h * 0.18), Vector2(w * 0.2, h * 0.8), couleur, e)
			draw_line(Vector2(w * 0.55, h * 0.85), Vector2(w * 0.85, h * 0.55), couleur, e)
			draw_line(Vector2(w * 0.15, h * 0.55), Vector2(w * 0.45, h * 0.85), couleur, e)
		Forme.POINT:
			draw_circle(Vector2(w, h) * 0.5, minf(w, h) * 0.4, couleur)
		Forme.FERMER:
			var m := w * 0.22
			draw_line(Vector2(m, m), Vector2(w - m, h - m), couleur, h * 0.08, true)
			draw_line(Vector2(w - m, m), Vector2(m, h - m), couleur, h * 0.08, true)
		Forme.POINTS:
			for i in 3:
				draw_circle(Vector2(w * (0.25 + 0.25 * i), h * 0.5), h * 0.08, couleur)


func _personne(centre: Vector2, taille: float) -> void:
	draw_circle(centre + Vector2(0, -taille * 0.18), taille * 0.18, couleur, false, taille * 0.074, true)
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(centre + Vector2(cos(a) * taille * 0.33, taille * 0.4 + sin(a) * taille * 0.36))
	pts.append(pts[0])
	draw_polyline(pts, couleur, taille * 0.074, true)
