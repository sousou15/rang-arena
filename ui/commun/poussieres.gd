class_name Poussieres
extends Control
## Poussières dorées qui flottent dans un faisceau de lumière (v0.6.6) :
## de petits points lumineux qui montent et redescendent lentement.

var nombre := 16
var _points: Array = []
var _temps := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in nombre:
		_points.append({
			"x": float((i * 97) % 300) / 300.0,
			"y": float((i * 53) % 400) / 400.0,
			"r": 1.0 + float(i % 3) * 0.6,
			"phase": float(i % 7) * 0.9,
		})


func _process(delta: float) -> void:
	_temps += delta
	queue_redraw()


func _draw() -> void:
	for p in _points:
		var k: float = 0.5 - 0.5 * cos((_temps + p.phase) * TAU / 7.0)
		var pos := Vector2(p.x * size.x + 6.0 * k, p.y * size.y - 26.0 * k)
		var alpha := 0.35 + 0.55 * k
		draw_circle(pos, p.r * 3.2, Color(1, 0.82, 0.48, 0.10 * alpha))
		draw_circle(pos, p.r, Color(1, 0.89, 0.66, alpha), true, -1.0, true)
