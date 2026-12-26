class_name MedaillonVS
extends Control
## Médaillon « VS » de la salle d'attente (v0.6.6) : anneau dégradé azur, or
## puis carmin, cœur sombre, « VS » doré et le format en direct (3 v 3).

var format := "1 v 1":
	set(v):
		format = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var centre := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	for i in 6:
		draw_circle(centre, r + 4 + i * 5, Color(0.94, 0.72, 0.35, 0.045))
	var segments := 96
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		# Azur en haut à gauche, or au milieu, carmin en bas à droite.
		var k := 0.5 + 0.5 * cos(a0 + PI * 0.75)
		var c := StyleModerne.CARMIN.lerp(StyleModerne.OR, minf(1.0, k * 2.0)) if k < 0.5 \
			else StyleModerne.OR.lerp(StyleModerne.VICTOIRE, (k - 0.5) * 2.0)
		draw_colored_polygon(PackedVector2Array([centre,
			centre + Vector2(cos(a0), sin(a0)) * r, centre + Vector2(cos(a1), sin(a1)) * r]), c)
	var interieur := r - 4
	var couches := 24
	for i in couches:
		var k := float(i) / couches
		draw_circle(centre + Vector2(0, -interieur * 0.15 * k), interieur * (1.0 - k * 0.55),
			Color("170919").lerp(Color("3a1530"), k))
	var police := StyleModerne.police_grasse()
	var vs := "VS"
	var taille := int(r * 0.72)
	var largeur := police.get_string_size(vs, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var base := Vector2(centre.x - largeur / 2.0, centre.y + taille * 0.18)
	var penche := Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2(base.x + largeur * 0.1, base.y))
	draw_set_transform_matrix(penche)
	draw_string(police, Vector2(0, 3), vs, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color("7a4316"))
	draw_string(police, Vector2.ZERO, vs, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color("ffe1a6"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var tf := int(r * 0.2)
	var lf := police.get_string_size(format, HORIZONTAL_ALIGNMENT_LEFT, -1, tf).x
	draw_string(police, Vector2(centre.x - lf / 2.0, centre.y + r * 0.5), format, HORIZONTAL_ALIGNMENT_LEFT, -1, tf, Color.WHITE)
