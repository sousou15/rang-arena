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
	# Glyphes et pièges de Kinnik : couleur propre et motif distinct.
	if zone.couleur.a > 0.0:
		couleur = Color(zone.couleur, 1.0)
		_fond(zone, grille, niveau, couleur)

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
		dessiner_motif(mesh, centre, zone.motif)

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


## Fond translucide sous le contour (pigment), toujours sous les personnages.
func _fond(zone: ZonePersistante, grille: Grille, niveau: int, couleur: Color) -> void:
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = Color(couleur, 0.2)
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, materiau)
	for cellule in zone.cellules:
		var centre := grille.cellule_vers_position(cellule)
		centre.y = HAUTEUR * 0.5 + float(niveau) * 0.001
		ajouter_rectangle(mesh, centre, -DEMI_CASE, -DEMI_CASE, DEMI_CASE, DEMI_CASE)
	mesh.surface_end()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Motif par case : 1 spirale (croix), 2 ondes (carré intérieur), 3 soleil
## (losange plein), 4 piège (coins). 0 : contour seul.
func dessiner_motif(mesh: ImmediateMesh, centre: Vector3, motif: int) -> void:
	var e := EPAISSEUR * 0.8
	match motif:
		1:
			for k in 6:
				var t := -0.24 + k * 0.09
				ajouter_rectangle(mesh, centre, t, t, t + e, t + e)
				ajouter_rectangle(mesh, centre, t, -t - e, t + e, -t)
		2:
			var r := 0.2
			ajouter_rectangle(mesh, centre, -r, -r, r, -r + e)
			ajouter_rectangle(mesh, centre, -r, r - e, r, r)
			ajouter_rectangle(mesh, centre, -r, -r + e, -r + e, r - e)
			ajouter_rectangle(mesh, centre, r - e, -r + e, r, r - e)
		3:
			var a := centre + Vector3(0, 0, -0.16)
			var b := centre + Vector3(0.16, 0, 0)
			var c := centre + Vector3(0, 0, 0.16)
			var d := centre + Vector3(-0.16, 0, 0)
			for v in [a, b, c, a, c, d]:
				mesh.surface_add_vertex(v)
		4:
			var d := DEMI_CASE - 0.06
			for signe: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var x0: float = signe.x * d
				var z0: float = signe.y * d
				ajouter_rectangle(mesh, centre, minf(x0, x0 - signe.x * 0.14), minf(z0, z0 - signe.y * e),
					maxf(x0, x0 - signe.x * 0.14), maxf(z0, z0 - signe.y * e))
				ajouter_rectangle(mesh, centre, minf(x0, x0 - signe.x * e), minf(z0, z0 - signe.y * 0.14),
					maxf(x0, x0 - signe.x * e), maxf(z0, z0 - signe.y * 0.14))
