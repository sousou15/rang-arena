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


func _ready() -> void:
	var verre := ColorRect.new()
	verre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verre.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/commun/cristal.gdshader")
	verre.material = mat
	add_child(verre)
	verre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	var centre := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	var police := StyleModerne.police_grasse()
	var vs := "VS"
	var taille := int(r * 0.72)
	var largeur := police.get_string_size(vs, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var base := Vector2(centre.x - largeur / 2.0, centre.y + taille * 0.18)
	var penche := Transform2D(Vector2(1, 0), Vector2(-0.18, 1), Vector2(base.x + largeur * 0.035, base.y))
	draw_set_transform_matrix(penche)
	draw_string(police, Vector2(0, 3), vs, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color("7a4316"))
	draw_string(police, Vector2.ZERO, vs, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color("ffe1a6"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var tf := int(r * 0.2)
	var lf := police.get_string_size(format, HORIZONTAL_ALIGNMENT_LEFT, -1, tf).x
	draw_string(police, Vector2(centre.x - lf / 2.0, centre.y + r * 0.5), format, HORIZONTAL_ALIGNMENT_LEFT, -1, tf, Color.WHITE)
