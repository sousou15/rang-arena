class_name IlotDecor
extends Node3D
## Anime un îlot de classe (écrans Personnages et Création).
##
## Le dessus est à Y = 0 et le personnage se place sur « Emplacement ».
## « Decor » tourne avec l'îlot ; « Aura » reste derrière le personnage, face
## à la caméra. Chaque nœud dit ce qu'il fait par ses métadonnées :
## flotte (amplitude, vitesse, phase), tourne (degrés par seconde et par axe),
## balance (amplitude en degrés, vitesse, phase, sur Z), trappe (l'objet
## s'abaisse quand il passe devant le personnage).

@onready var _decor: Node3D = $Decor
@onready var _aura: Node3D = $Aura
var _flottants: Array = []
var _tournants: Array = []
var _balances: Array = []
var _trappes: Array = []
var _temps := 0.0

func _ready() -> void:
	_recenser(self)

func _recenser(noeud: Node) -> void:
	for enfant in noeud.get_children():
		if enfant is Node3D:
			if enfant.has_meta("flotte"):
				_flottants.append([enfant, enfant.position, enfant.get_meta("flotte")])
			if enfant.has_meta("tourne"):
				_tournants.append([enfant, enfant.get_meta("tourne")])
			if enfant.has_meta("balance"):
				_balances.append([enfant, enfant.rotation.z, enfant.get_meta("balance")])
			if enfant.has_meta("trappe"):
				_trappes.append(enfant)
			_recenser(enfant)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_temps += delta
	for f in _flottants:
		f[0].position = f[1] + Vector3(0, sin(_temps * f[2].y + f[2].z) * f[2].x, 0)
	for t in _tournants:
		var v: Vector3 = t[1]
		t[0].rotate_object_local(v.normalized(), deg_to_rad(v.length()) * delta)
	for b in _balances:
		b[0].rotation.z = b[1] + deg_to_rad(b[2].x) * sin(_temps * b[2].y + b[2].z)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var vers := camera.global_position - global_position
	var angle := atan2(vers.x, vers.z)
	_aura.global_rotation = Vector3(0, angle, 0)
	# Un objet haut qui passe devant le personnage s'abaisse, comme sur une
	# trappe de scène.
	var avant := Vector3(sin(angle), 0, cos(angle))
	var droite := Vector3(avant.z, 0, -avant.x)
	for n in _trappes:
		var p: Vector3 = n.global_position - global_position
		var devant := smoothstep(0.15, 0.5, p.dot(avant)) * (1.0 - smoothstep(0.75, 1.05, absf(p.dot(droite))))
		n.scale.y = lerpf(n.scale.y, 1.0 - devant * 0.66, minf(1.0, delta * 9.0))
