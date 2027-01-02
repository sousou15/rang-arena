extends Node3D
## Plaques de grès portées par Mili tant que « Peau de grès » est active.
## Purement visuel : lit les charges de l'entité, n'en change aucune.

const Maillages = preload("res://personnages/mili/vfx/sable/maillages.gd")
const ROCHE = preload("res://personnages/mili/vfx/sable/roche.gdshader")
const NOM := "GresTenu"
## [part du coude vers le poignet, angle autour du bras, taille]
const PLAQUES := [[0.10, -0.75, 0.155], [0.14, 0.55, 0.165], [0.42, -0.10, 0.175], [0.45, 1.15, 0.140], [0.47, -1.35, 0.140], [0.74, -0.65, 0.140], [0.76, 0.60, 0.145]]
const RAYON := 0.085

var vue: EntiteVue
var entite: Entite
var temps := 0.0
var fin := INF
var depuis := 0.0
var lot := MultiMesh.new()
var matiere := ShaderMaterial.new()


static func poser(sur: EntiteVue, porteur: Entite, attente: float) -> void:
	var ancien := sur.get_node_or_null(NOM)
	if ancien:
		ancien.raviver(attente)
		return
	var n: Node3D = new()
	n.name = NOM
	n.vue = sur
	n.entite = porteur
	n.raviver(attente)
	sur.add_child(n)


func raviver(attente: float) -> void:
	depuis = temps + attente
	fin = INF
	for i in lot.instance_count:
		lot.set_instance_custom_data(i, Color(depuis + 0.05 * i, 900.0, 0.0, i * 0.137))


func _ready() -> void:
	top_level = true
	global_transform = Transform3D()
	process_priority = 81
	lot.transform_format = MultiMesh.TRANSFORM_3D
	lot.use_colors = true
	lot.use_custom_data = true
	lot.mesh = Maillages.obtenir("plaque")
	lot.instance_count = PLAQUES.size()
	matiere.shader = ROCHE
	matiere.set_shader_parameter("pose", 1.0)
	var n := MultiMeshInstance3D.new()
	n.multimesh = lot
	n.material_override = matiere
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-30, -3, -30), Vector3(60, 14, 60))
	add_child(n)
	raviver(depuis)


func _process(delta: float) -> void:
	temps += delta
	if not is_instance_valid(vue) or vue.rig == null or temps > fin + 0.4:
		queue_free()
		return
	# L'instantané du serveur arrive avant le geste : on attend qu'il soit joué.
	if fin == INF and temps > depuis + 1.5 and (entite == null or entite.pv <= 0 or not _protegee()):
		fin = temps
		for i in lot.instance_count:
			lot.set_instance_custom_data(i, Color(temps - 2.6, 3.0, 0.0, i * 0.137))
	matiere.set_shader_parameter("t", temps)
	# Fissures vives à la pose, puis une braise discrète qui respire.
	matiere.set_shader_parameter("ardeur", 0.42 + 0.12 * sin(temps * 2.6) + 1.1 * exp(-maxf(temps - depuis - 0.3, 0.0) * 2.2))
	var s: Skeleton3D = vue.rig.squelette
	var os := ["mixamorig_LeftForeArm", "mixamorig_LeftHand"].map(func(n): return s.global_transform * s.get_bone_global_pose(s.find_bone(n)))
	var axe: Vector3 = os[1].origin - os[0].origin
	var long := axe.normalized()
	# Le dos du bras, dans le repère de l'os, tourne avec lui.
	var dos: Vector3 = os[0].basis.x.normalized()
	dos = (dos - long * dos.dot(long)).normalized()
	for i in PLAQUES.size():
		var p: Array = PLAQUES[i]
		var v := dos.rotated(long, p[1])
		var e: float = p[2]
		lot.set_instance_transform(i, Transform3D(Basis(long.cross(v) * e, long * e, v * e), os[0].origin + axe * p[0] + v * RAYON))


func _protegee() -> bool:
	return entite.modificateurs_caracteristiques.any(func(m): return m.caracteristique == Caracteristiques.Type.DENSITE_GENERALE and m.variation > 0)
