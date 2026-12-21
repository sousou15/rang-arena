class_name Decor
extends Node3D
const FOND = preload("res://assets/theatre.png")
var fond_3d: MeshInstance3D
func preparer(camera: Camera3D) -> void:
	camera.position = Vector3(26,26,26)
	camera.look_at(Vector3.ZERO)
	camera.size = 23.8
	camera.v_offset = -1.35
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d0b7d1")
	env.ambient_light_energy = 0.8
	camera.environment = env
	var plan := QuadMesh.new()
	plan.size = Vector2(camera.size * 16.0 / 9.0, camera.size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = FOND
	fond_3d = MeshInstance3D.new()
	fond_3d.mesh = plan
	fond_3d.material_override = mat
	fond_3d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(fond_3d)
	fond_3d.position = Vector3(0,camera.v_offset,-200)
	bloc(Vector3(21.3,1.9,21.3),Vector3(0,-0.98,0),Color("#492c49"))
	bloc(Vector3(21.65,0.22,21.65),Vector3(0,-0.17,0),Color("#bf804b"))
	bloc(Vector3(21.55,0.18,21.55),Vector3(0,-1.8,0),Color("#c98d5a"))
	bloc(Vector3(21.48,0.18,21.48),Vector3(0,-1.47,0),Color("#9860c2"))
	for x in [-10.65,10.65]:
		for z in range(-10,11,2):
			bloc(Vector3(0.35,1.1,0.32),Vector3(x,-0.85,z),Color("#ba8154"))
	for z in [-10.65,10.65]:
		for x in range(-10,11,2):
			bloc(Vector3(0.32,1.1,0.35),Vector3(x,-0.85,z),Color("#ba8154"))
	for x in [-8.0,8.0]:
		for z in [-8.0,8.0]:
			bloc(Vector3(1.7,1.4,1.7),Vector3(x,-2.5,z),Color("#62405f"))
			bloc(Vector3(1.92,0.22,1.92),Vector3(x,-3.15,z),Color("#b77949"))

func bloc(taille: Vector3,pos: Vector3,couleur: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = taille
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	m.material_override = mat
	add_child(m)
	m.position = pos
