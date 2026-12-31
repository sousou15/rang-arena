class_name Plateau
extends Node3D
# Tout le visuel de la grille : dalles, joints, obstacles, eau, miasme,
# et la couleur des cases (portée, chemin, zone...).

# Les couleurs qu'on peut donner à une case.
enum Marque {
	ACCESSIBLE,
	CHEMIN,
	EMPRISE,
	EMPRISE_BLOQUEE,
	PORTEE,
	SANS_VUE,
	ZONE,
}

const NIVEAU_EAU := -0.12
const COULEUR_DALLE_CLAIRE := Color8(207, 159, 137)
const COULEUR_DALLE_FONCEE := Color8(185, 133, 122)
const COULEUR_JOINT := Color8(106, 71, 72)
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]
const SHADER_EAU := preload("res://vue/eau.gdshader")

var grille: Grille
var dalles := {}
var materiaux_base := {}
var materiaux_marques := {}

var mat_obstacle := StandardMaterial3D.new()
var mat_invisible := StandardMaterial3D.new()
var mat_bord := StandardMaterial3D.new()
var mat_dalle_claire := StandardMaterial3D.new()
var mat_dalle_foncee := StandardMaterial3D.new()
var mat_joint := StandardMaterial3D.new()
var mat_eau := ShaderMaterial.new()
var processus_miasme := ParticleProcessMaterial.new()
var forme_miasme := QuadMesh.new()


func construire(p_grille: Grille, decor_naturel := false) -> void:
	grille = p_grille
	preparer_materiaux()
	preparer_eau()
	preparer_miasme()

	for cellule in grille.toutes_les_cellules():
		var dalle := MeshInstance3D.new()
		var plan := PlaneMesh.new()
		plan.size = Vector2(0.95, 0.95)
		dalle.mesh = plan
		dalle.position = grille.cellule_vers_position(cellule)
		add_child(dalle)
		dalles[cellule] = dalle
		if decor_naturel:
			# Les marques tactiques restent utilisables. Le sol, l'eau et
			# les obstacles sont maintenant dessinés par DecorCarteRang.
			materiaux_base[cellule] = mat_invisible
			dalle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dalle.position.y = 0.012
			continue
		if cellule in grille.trous:
			materiaux_base[cellule] = mat_invisible
			creer_eau(cellule)
		else:
			var paire := (cellule.x + cellule.y) % 2 == 0
			materiaux_base[cellule] = (
				mat_dalle_claire if paire else mat_dalle_foncee
			)
			creer_joint(cellule)
		if cellule in grille.obstacles:
			creer_obstacle(cellule)

	effacer()


# Remet toutes les cases à leur couleur normale.
func effacer() -> void:
	for cellule in dalles:
		dalles[cellule].material_override = materiaux_base.get(cellule)


# Colore une case, ex. marquer(Vector2i(3, 5), Plateau.Marque.PORTEE).
func marquer(cellule: Vector2i, marque: Marque) -> void:
	if dalles.has(cellule):
		dalles[cellule].material_override = materiaux_marques[marque]


# 0 : case normale. 0.55 : case de PM. 1 : chemin, portée, zone de sort…
# Les glyphes peints au sol s'effacent d'autant (vue/zones_persistantes_vue.gd).
func poids_marque(cellule: Vector2i) -> float:
	if not dalles.has(cellule):
		return 0.0
	var materiau: Material = dalles[cellule].material_override
	if materiau == null or materiau == materiaux_base.get(cellule):
		return 0.0
	return 0.55 if materiau == materiaux_marques[Marque.ACCESSIBLE] else 1.0


func preparer_materiaux() -> void:
	materiaux_marques[Marque.ACCESSIBLE] = couleur_simple(
		Color(0.4, 0.75, 0.4)
	)
	materiaux_marques[Marque.CHEMIN] = couleur_simple(
		Color(0.95, 0.65, 0.25)
	)
	materiaux_marques[Marque.EMPRISE] = couleur_simple(
		Color(0.85, 0.82, 0.35)
	)
	materiaux_marques[Marque.EMPRISE_BLOQUEE] = couleur_simple(
		Color(0.85, 0.2, 0.2, 0.55)
	)
	materiaux_marques[Marque.EMPRISE_BLOQUEE].transparency = (
		BaseMaterial3D.TRANSPARENCY_ALPHA
	)
	materiaux_marques[Marque.PORTEE] = couleur_simple(
		Color(0.35, 0.55, 0.9)
	)
	materiaux_marques[Marque.SANS_VUE] = couleur_simple(
		Color(0.35, 0.42, 0.55)
	)
	materiaux_marques[Marque.ZONE] = couleur_simple(
		Color(0.9, 0.3, 0.3)
	)

	mat_obstacle.albedo_color = Color("#65405e")
	mat_invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_invisible.albedo_color = Color(1, 1, 1, 0)
	mat_bord.albedo_color = Color(0.45, 0.33, 0.22)
	preparer_couleur_unie(mat_dalle_claire, COULEUR_DALLE_CLAIRE)
	preparer_couleur_unie(mat_dalle_foncee, COULEUR_DALLE_FONCEE)
	preparer_couleur_unie(mat_joint, COULEUR_JOINT)


func couleur_simple(couleur: Color) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = couleur
	return materiau


# Couleur affichée telle quelle, sans effet de la lumière
func preparer_couleur_unie(materiau: StandardMaterial3D, couleur: Color):
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = couleur


# Plan sombre sous la dalle : visible dans l'espace entre les dalles
func creer_joint(cellule: Vector2i):
	var joint := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(1.0, 1.0)
	joint.mesh = plan
	joint.material_override = mat_joint
	joint.position = grille.cellule_vers_position(cellule) + Vector3(0, -0.01, 0)
	add_child(joint)


func creer_obstacle(cellule: Vector2i):
	var cube := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = Vector3(0.9, 0.6, 0.9)
	cube.mesh = boite
	cube.material_override = mat_obstacle
	cube.position = grille.cellule_vers_position(cellule) + Vector3(0, 0.3, 0)
	add_child(cube)
	# Couronnement en pierre claire et bande de laiton, sans changer l'occupation.
	for i in [0,1]:
		var bord := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.94,0.08,0.94) if i == 0 else Vector3(0.82,0.10,0.82)
		bord.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#c38b65") if i == 0 else Color("#87617e")
		bord.material_override = m
		add_child(bord)
		bord.position = grille.cellule_vers_position(cellule) + Vector3(0,0.55+i*0.075,0)


func preparer_eau():
	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.02
	var texture_bruit := NoiseTexture2D.new()
	texture_bruit.noise = bruit
	texture_bruit.seamless = true
	texture_bruit.width = 256
	texture_bruit.height = 256
	mat_eau.shader = SHADER_EAU
	mat_eau.set_shader_parameter("bruit", texture_bruit)


func preparer_miasme():
	processus_miasme.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	processus_miasme.emission_box_extents = Vector3(0.4, 0.0, 0.4)
	processus_miasme.direction = Vector3.UP
	processus_miasme.spread = 15.0
	processus_miasme.initial_velocity_min = 0.08
	processus_miasme.initial_velocity_max = 0.18
	processus_miasme.gravity = Vector3.ZERO
	processus_miasme.scale_min = 0.15
	processus_miasme.scale_max = 0.3

	var fondu := Gradient.new()
	fondu.set_color(0, Color(0.8, 0.55, 1.0, 0.0))
	fondu.set_color(1, Color(0.8, 0.55, 1.0, 0.0))
	fondu.add_point(0.4, Color(0.8, 0.55, 1.0, 0.45))
	var rampe := GradientTexture1D.new()
	rampe.gradient = fondu
	processus_miasme.color_ramp = rampe

	var degrade_rond := Gradient.new()
	degrade_rond.set_color(0, Color(1, 1, 1, 1))
	degrade_rond.set_color(1, Color(1, 1, 1, 0))
	var rond := GradientTexture2D.new()
	rond.gradient = degrade_rond
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(0.5, 0.0)

	var mat_particule := StandardMaterial3D.new()
	mat_particule.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_particule.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_particule.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat_particule.vertex_color_use_as_albedo = true
	mat_particule.albedo_texture = rond
	forme_miasme.material = mat_particule


func creer_eau(cellule: Vector2i):
	var centre := grille.cellule_vers_position(cellule)

	var surface := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(1.0, 1.0)
	surface.mesh = plan
	surface.material_override = mat_eau
	surface.position = centre + Vector3(0, NIVEAU_EAU, 0)
	add_child(surface)

	for direction in DIRECTIONS:
		if cellule + direction in grille.trous:
			continue
		var bord := MeshInstance3D.new()
		var boite := BoxMesh.new()
		if direction.x != 0:
			boite.size = Vector3(0.08, 0.2, 1.0)
		else:
			boite.size = Vector3(1.0, 0.2, 0.08)
		bord.mesh = boite
		bord.material_override = mat_bord
		bord.position = centre + Vector3(
			direction.x * 0.46, -0.08, direction.y * 0.46
		)
		add_child(bord)

	var miasme := GPUParticles3D.new()
	miasme.amount = 3
	miasme.lifetime = 4.0
	miasme.preprocess = 4.0
	miasme.process_material = processus_miasme
	miasme.draw_pass_1 = forme_miasme
	miasme.position = centre + Vector3(0, NIVEAU_EAU, 0)
	add_child(miasme)
