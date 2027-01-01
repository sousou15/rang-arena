class_name ScenePersonnage
extends Control
## Scène « rideau fermé + îlot flottant » des écrans Personnages et Création
## (v0.6.4).
##
## Le rideau et le plancher sont l'image de fond du menu. Cette scène dessine
## par-dessus le projecteur, la lueur de l'îlot et son ombre au sol, puis la
## vue 3D transparente : îlot de la classe (ou IlotGenerique) et personnage
## posé sur le Marker3D « Emplacement » (modèle qui joue `idle_classe`, sinon
## son illustration). Glisser à la souris fait tourner l'îlot.

const COULEURS := ["color_1", "color_2", "color_3", "color_4", "color_5"]
const HAUTEUR_ILLUSTRATION := 2.05
const AMPLITUDE_FLOTTEMENT := 0.06

var classe: ClassePersonnage
var _vue: SubViewport
var _camera: Camera3D
var _flottant: Node3D
var _rotation: Node3D
var _personnage: Node3D
var _halo: StandardMaterial3D
var _lumieres: _Lumieres
var _temps := 0.0

class _Lumieres extends Control:
	var accent := Color.WHITE
	var ilot := Vector2(-1, -1)
	var pointe := Vector2(-1, -1)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if ilot.x < 0:
			return
		var cx := ilot.x
		var chaud := Color(1.0, 0.92, 0.75)
		# Faisceau du projecteur, du haut de la scène jusqu'au plancher.
		draw_polygon(
			PackedVector2Array([Vector2(cx - 70, 0), Vector2(cx + 70, 0), Vector2(cx + w * 0.24, h), Vector2(cx - w * 0.24, h)]),
			PackedColorArray([Color(chaud, 0.22), Color(chaud, 0.22), Color(chaud, 0.0), Color(chaud, 0.0)]))
		_ellipse(Vector2(cx, ilot.y - h * 0.06), Vector2(w * 0.3, h * 0.36), Color(1.0, 0.82, 0.6, 0.16))
		_ellipse(Vector2(cx, h * 0.95), Vector2(w * 0.3, h * 0.07), Color(chaud, 0.22))
		# Lueur de la classe sous l'îlot et ombre portée sur le plancher.
		_ellipse(Vector2(cx, lerpf(ilot.y, pointe.y, 0.45)), Vector2(w * 0.17, h * 0.13), Color(accent, 0.38))
		_ellipse(Vector2(cx, h * 0.955), Vector2(w * 0.13, h * 0.026), Color(0, 0, 0, 0.5))

	func _ellipse(centre: Vector2, rayons: Vector2, couleur: Color) -> void:
		var points := PackedVector2Array([centre])
		var teintes := PackedColorArray([couleur])
		for i in 33:
			var a := TAU * i / 32.0
			points.append(centre + Vector2(cos(a) * rayons.x, sin(a) * rayons.y))
			teintes.append(Color(couleur, 0.0))
		var indices := PackedInt32Array()
		for i in 32:
			indices.append_array([0, i + 1, i + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, teintes)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	_lumieres = _Lumieres.new()
	_lumieres.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lumieres)
	var conteneur := SubViewportContainer.new()
	conteneur.stretch = true
	conteneur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(conteneur)
	_vue = SubViewport.new()
	_vue.own_world_3d = true
	_vue.transparent_bg = true
	_vue.msaa_3d = Viewport.MSAA_4X
	conteneur.add_child(_vue)
	for enfant in [_lumieres, conteneur]:
		enfant.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## (Re)construit la scène pour la classe `c` avec les couleurs du personnage
## (clés color_1 à color_5, valeurs « #RRGGBB »).
func installer(c: ClassePersonnage, couleurs: Dictionary = {}) -> void:
	classe = c
	for enfant in _vue.get_children():
		_vue.remove_child(enfant)
		enfant.queue_free()
	var monde := Node3D.new()
	_vue.add_child(monde)

	var environnement := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5a3a4a")
	env.ambient_light_energy = 0.9
	environnement.environment = env
	monde.add_child(environnement)

	_camera = Camera3D.new()
	_camera.fov = 28.0
	monde.add_child(_camera)
	_camera.position = Vector3(0, 1.35, 8.3)
	_camera.look_at(Vector3(0, 0.3, 0))
	if not c.classe_fx.is_empty():
		_camera.fov = 30.0
		_camera.look_at(Vector3(0, 0.70, 0))

	var projecteur := DirectionalLight3D.new()
	projecteur.light_color = Color("#ffe6c4")
	projecteur.light_energy = 1.5
	monde.add_child(projecteur)
	projecteur.rotation_degrees = Vector3(-55, -25, 0)
	var contre := DirectionalLight3D.new()
	contre.light_color = c.teinte.lightened(0.3)
	contre.light_energy = 0.9
	monde.add_child(contre)
	contre.rotation_degrees = Vector3(-20, 160, 0)

	_flottant = Node3D.new()
	monde.add_child(_flottant)
	_rotation = Node3D.new()
	_flottant.add_child(_rotation)
	var ilot := c.ilot()
	if ilot == null:
		ilot = IlotGenerique.creer(c.teinte)
	else:
		_jouer_boucle(ilot, "")
	_rotation.add_child(ilot)

	var emplacement: Node3D = ilot.find_child("Emplacement", true, false) as Node3D
	if emplacement == null:
		emplacement = Node3D.new()
		ilot.add_child(emplacement)

	var disque := CylinderMesh.new()
	disque.top_radius = 0.5
	disque.bottom_radius = 0.5
	disque.height = 0.01
	disque.radial_segments = 40
	_halo = StandardMaterial3D.new()
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var halo := MeshInstance3D.new()
	halo.mesh = disque
	halo.material_override = _halo
	emplacement.add_child(halo)
	halo.position.y = 0.012

	_personnage = c.modele(true)
	if _personnage:
		_jouer_boucle(_personnage, c.idle_classe, c.idle_combat, c.vitesse_idle)
	elif c.illustration:
		_personnage = _illustration(c.illustration)
	else:
		_personnage = c.creer_vue()
		_personnage.scale = Vector3.ONE * c.taille_menu
	emplacement.add_child(_personnage)

	_lumieres.accent = c.teinte.lightened(0.25)
	appliquer_couleurs(couleurs)
	_temps = 0.0

## Aperçu en direct : halo sous le personnage et matériaux couleur_1 à
## couleur_5 du modèle (« personnalisable » reçoit la couleur 1).
func appliquer_couleurs(couleurs: Dictionary) -> void:
	var c1 := Color.from_string(str(couleurs.get("color_1", "#FFFFFF")), Color.WHITE)
	if _halo:
		_halo.albedo_color = Color(c1, 0.55)
	if _personnage:
		if not preload("res://rang_fx/repere.gd").peindre(_personnage,classe.classe_fx,couleurs):
			teinter(_personnage, couleurs)

static func teinter(noeud: Node, couleurs: Dictionary) -> void:
	for maille in noeud.find_children("*", "MeshInstance3D", true, false):
		var mi := maille as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if not mat is BaseMaterial3D:
				continue
			var cle := ""
			var nom := str(mat.get_meta("zone_couleur", mat.resource_name))
			if nom == "personnalisable":
				cle = "color_1"
			elif nom.begins_with("couleur_"):
				cle = "color_" + nom.trim_prefix("couleur_")
			if cle not in couleurs:
				continue
			var copie := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
			copie.set_meta("zone_couleur", nom)
			copie.albedo_color = Color.from_string(str(couleurs[cle]), copie.albedo_color)
			# Modèle en géométrie Godot : la teinte d'origine est multipliée.
			if mat.has_meta("couleur_base"):
				copie.set_meta("couleur_base", mat.get_meta("couleur_base"))
				copie.albedo_color = (mat.get_meta("couleur_base") as Color) * copie.albedo_color
			if mi.material_override == mat:
				mi.material_override = copie
			else:
				mi.set_surface_override_material(i, copie)

func _illustration(texture: Texture2D) -> Node3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.pixel_size = HAUTEUR_ILLUSTRATION / maxf(1.0, texture.get_height())
	sprite.position.y = HAUTEUR_ILLUSTRATION / 2.0
	var pivot := Node3D.new()
	pivot.add_child(sprite)
	return pivot

## Joue en boucle la première animation trouvée parmi `clips` (ou l'animation
## en lecture automatique / la première, si `clips` est vide).
func _jouer_boucle(noeud: Node, premier: String, second := "", vitesse := 1.0) -> void:
	for lecteur in noeud.find_children("*", "AnimationPlayer", true, false):
		var ap := lecteur as AnimationPlayer
		var liste := [premier, second].filter(func(x): return x != "")
		if liste.is_empty():
			if ap.autoplay or ap.get_animation_list().is_empty():
				continue
			liste = [ap.get_animation_list()[0]]
		for clip in liste:
			if ap.has_animation(clip):
				ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				ap.play(clip, -1, vitesse)
				return

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _flottant == null:
		return
	_temps += delta
	_flottant.position.y = sin(_temps * 1.1) * AMPLITUDE_FLOTTEMENT
	var ilot := _camera.unproject_position(Vector3(0, 0, 0))
	var pointe := _camera.unproject_position(Vector3(0, -1.6, 0))
	if ilot.distance_to(_lumieres.ilot) > 0.5:
		_lumieres.ilot = ilot
		_lumieres.pointe = pointe
		_lumieres.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if _rotation and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_rotation.rotate_y(event.relative.x * 0.012)
		accept_event()
