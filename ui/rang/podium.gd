extends SubViewportContainer

var pivot: Node3D

func disque(parent: Node3D, r: float, y: float, h: float, couleur: Color, x := 0.0, z := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var forme := CylinderMesh.new()
	forme.radial_segments = 96
	forme.height = h
	forme.top_radius = r
	forme.bottom_radius = r
	m.mesh = forme
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.roughness = 0.5
	m.material_override = mat
	parent.add_child(m)
	m.position = Vector3(x,y,z)
	return m

## `accent` (v0.6.7, accueil) : si sa transparence n'est pas nulle, l'anneau
## intérieur du socle brille dans cette couleur (couleur de la classe).
func installer(c: ClassePersonnage, accent := Color(0,0,0,0), couleurs: Dictionary = {}) -> bool:
	stretch = true
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	add_child(vp)
	var scene := Node3D.new()
	vp.add_child(scene)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = c.cadrage
	cam.position = Vector3(0,c.hauteur_camera+2,10)
	cam.look_at(Vector3.UP*c.hauteur_camera)
	var soleil := DirectionalLight3D.new()
	scene.add_child(soleil)
	soleil.rotation_degrees = Vector3(-48,-35,0)
	soleil.light_color = c.lumiere
	soleil.light_energy = 1.65
	var reflet := DirectionalLight3D.new()
	scene.add_child(reflet)
	reflet.rotation_degrees = Vector3(-25,105,0)
	reflet.light_color = Color("ffc5ff")
	var or_fin := Color("ffbe59")
	disque(scene,1.52,-0.13,0.22,Color("56233b"))
	disque(scene,1.53,-0.226,0.03,or_fin)
	disque(scene,1.56,-0.04,0.065,or_fin)
	disque(scene,1.50,-0.012,0.024,Color("833939"))
	disque(scene,1.30,0,0.006,or_fin)
	disque(scene,1.28,0.004,0.006,Color("552137"))
	var anneau := disque(scene,0.96,0.008,0.004,or_fin)
	if accent.a > 0.0:
		var lumiere := StandardMaterial3D.new()
		lumiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lumiere.albedo_color = accent.lightened(0.15)
		anneau.material_override = lumiere
		anneau.name = "AnneauAccent"
	disque(scene,0.94,0.011,0.004,Color("763545"))
	for i in 32:
		var a := i*TAU/32
		disque(scene,0.039,0.01,0.018,Color("fff5ac"),1.405*cos(a),1.405*sin(a))
		disque(scene,0.054,-0.125,0.155,Color("ba6b42"),1.49*cos(a),1.49*sin(a))
	disque(scene,c.rayon_ombre,0.015,0.003,Color("361828"))
	var modele := c.modele(true)
	if modele == null and c.illustration:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		return false
	pivot = Node3D.new()
	scene.add_child(pivot)
	if not modele:
		modele = c.creer_vue()
		modele.scale = Vector3.ONE*c.taille_menu
	pivot.add_child(modele)
	preload("res://rang_fx/repere.gd").peindre(modele,c.classe_fx,couleurs)
	pivot.position.y = 0.018
	for clip in [c.idle_classe,c.idle_combat]:
		for lecteur in modele.find_children("*","AnimationPlayer",true,false):
			if lecteur.has_animation(clip):
				lecteur.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				lecteur.play(clip,-1,c.vitesse_idle)
				return true
	return true

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotate_y(event.relative.x*0.012)
