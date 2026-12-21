class_name Socles
extends Node3D
# Les octogones sous les combattants : bleu allié, rouge ennemi,
# doré pour celui dont c'est le tour.

const HAUTEUR := 0.02
const COULEUR_ALLIE := Color(0.3, 0.55, 0.9)
const COULEUR_ENNEMI := Color(0.85, 0.3, 0.3)
const COULEUR_ACTIF := Color(1.0, 0.85, 0.3)

var socles := {}
var forme_octogone := creer_forme_octogone()


func ajouter(entite: Entite) -> void:
	var socle := MeshInstance3D.new()
	socle.mesh = forme_octogone
	var materiau := StandardMaterial3D.new()
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.vertex_color_use_as_albedo = true
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	socle.material_override = materiau
	add_child(socle)
	socles[entite] = socle


func retirer(entite: Entite) -> void:
	if socles.has(entite):
		socles[entite].queue_free()
		socles.erase(entite)


# Chaque socle se place sous le modèle de son combattant (appelé à chaque image).
func suivre(noeuds: Dictionary) -> void:
	for entite in socles:
		if noeuds.has(entite):
			socles[entite].position = (
				noeuds[entite].position + Vector3(0, HAUTEUR, 0)
			)


func actualiser_couleurs(etat: EtatCombat) -> void:
	for entite in socles:
		var couleur := (
			COULEUR_ALLIE
			if entite.equipe == 0
			else COULEUR_ENNEMI
		)

		if (
			etat.phase == EtatCombat.Phase.COMBAT
			and entite == etat.entite_active()
		):
			couleur = COULEUR_ACTIF

		socles[entite].material_override.albedo_color = couleur


func creer_forme_octogone() -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rayon_ext := 0.44
	var rayon_int := 0.36
	var remplissage := Color(1, 1, 1, 0.25)
	var contour := Color(1, 1, 1, 0.95)
	for i in 8:
		var angle_1 := deg_to_rad(22.5 + 45.0 * i)
		var angle_2 := deg_to_rad(22.5 + 45.0 * (i + 1))
		var dir_1 := Vector3(cos(angle_1), 0, sin(angle_1))
		var dir_2 := Vector3(cos(angle_2), 0, sin(angle_2))

		outil.set_color(remplissage)
		outil.add_vertex(Vector3.ZERO)
		outil.add_vertex(dir_1 * rayon_int)
		outil.add_vertex(dir_2 * rayon_int)

		outil.set_color(contour)
		outil.add_vertex(dir_1 * rayon_int)
		outil.add_vertex(dir_1 * rayon_ext)
		outil.add_vertex(dir_2 * rayon_ext)
		outil.add_vertex(dir_1 * rayon_int)
		outil.add_vertex(dir_2 * rayon_ext)
		outil.add_vertex(dir_2 * rayon_int)
	return outil.commit()
