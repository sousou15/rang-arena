class_name PastilleEtat
extends Control
## Pastille d'état (v0.6.6) : vert connecté, orange en cours (clignote),
## rouge déconnecté, gris hors ligne ou mode local. Petit halo de la même
## couleur.

enum Etat { CONNECTE, EN_COURS, DECONNECTE, NEUTRE }

const COULEURS := {
	Etat.CONNECTE: Color("3ddc84"),
	Etat.EN_COURS: Color("ffb03b"),
	Etat.DECONNECTE: Color("ff5a6a"),
	Etat.NEUTRE: Color("9a8fa0"),
}

var etat := Etat.NEUTRE:
	set(v):
		etat = v
		queue_redraw()
var _temps := 0.0


func _init(depart := Etat.NEUTRE) -> void:
	etat = depart
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(10, 10)


func _process(delta: float) -> void:
	if etat == Etat.EN_COURS:
		_temps += delta
		queue_redraw()


func _draw() -> void:
	var c: Color = COULEURS[etat]
	var alpha := 1.0
	if etat == Etat.EN_COURS:
		alpha = 0.45 + 0.55 * (0.5 + 0.5 * cos(_temps * TAU / 1.1))
	var centre := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	if etat != Etat.NEUTRE:
		draw_circle(centre, r * 1.9, Color(c, 0.14 * alpha))
	draw_circle(centre, r, Color(c, alpha), true, -1.0, true)
