class_name ZonesPersistantesVue
extends Node3D

const COULEUR_PIEGE := Color("#e5a84f")
const COULEUR_GLYPHE := Color("#b375df")

const HAUTEUR := 0.012
const DEMI_CASE := 0.43
const EPAISSEUR := 0.055


func actualiser(
	etat: EtatCombat,
	equipe_observateur: int
) -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()

	var niveau := 0

	for zone in etat.zones_persistantes:
		if not zone.visible_pour(equipe_observateur):
			continue

		creer_zone(
			zone,
			etat.grille,
			niveau
		)

		niveau += 1


func creer_zone(
	zone: ZonePersistante,
	grille: Grille,
	niveau: int
) -> void:
	var couleur := (
		COULEUR_PIEGE
		if zone.type == ZonePersistante.Type.PIEGE
		else COULEUR_GLYPHE
	)

	var materiau := StandardMaterial3D.new()

	materiau.albedo_color = couleur
	materiau.shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	materiau.cull_mode = (
		BaseMaterial3D.CULL_DISABLED
	)

	var mesh := ImmediateMesh.new()

	mesh.surface_begin(
		Mesh.PRIMITIVE_TRIANGLES,
		materiau
	)

	var hauteur := HAUTEUR + float(niveau) * 0.001

	for cellule in zone.cellules:
		var centre := grille.cellule_vers_position(
			cellule
		)

		centre.y = hauteur

		dessiner_contour(mesh, centre)

	mesh.surface_end()

	var instance := MeshInstance3D.new()

	instance.mesh = mesh

	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	add_child(instance)


func dessiner_contour(
	mesh: ImmediateMesh,
	centre: Vector3
) -> void:
	var d := DEMI_CASE
	var e := EPAISSEUR

	ajouter_rectangle(
		mesh, centre,
		-d, -d, d, -d + e
	)

	ajouter_rectangle(
		mesh, centre,
		-d, d - e, d, d
	)

	ajouter_rectangle(
		mesh, centre,
		-d, -d + e, -d + e, d - e
	)

	ajouter_rectangle(
		mesh, centre,
		d - e, -d + e, d, d - e
	)


func ajouter_rectangle(
	mesh: ImmediateMesh,
	centre: Vector3,
	x_min: float,
	z_min: float,
	x_max: float,
	z_max: float
) -> void:
	var a := centre + Vector3(x_min, 0, z_min)
	var b := centre + Vector3(x_max, 0, z_min)
	var c := centre + Vector3(x_max, 0, z_max)
	var d := centre + Vector3(x_min, 0, z_max)

	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_add_vertex(c)

	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(c)
	mesh.surface_add_vertex(d)
