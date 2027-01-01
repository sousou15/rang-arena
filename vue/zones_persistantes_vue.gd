class_name ZonesPersistantesVue
extends Node3D

const COULEUR_PIEGE := Color("#e5a84f")
const COULEUR_GLYPHE := Color("#b375df")

const HAUTEUR := 0.012
const DEMI_CASE := 0.43
const EPAISSEUR := 0.055


## Skins : motif de la zone → numéro de dessin dans glyphes.gdshader. Pour en
## ajouter un, écrire sa branche dans le shader puis l'inscrire ici.
const SKINS := {1: 1, 2: 2, 3: 3, 4: 4}
const SHADER := preload("res://vue/glyphes.gdshader")
const HAUTEUR_PEINTURE := 0.016
const DUREE_POSE := 0.65
const DUREE_DEPART := 0.45

## Le plateau, pour savoir quelles cases sont marquées (PM, portée, zone…).
var plateau: Plateau
## Vrai pendant que le pinceau n'a pas encore touché le sol : les nouveaux
## glyphes et les disparitions attendent l'impact du sort.
var retenu := false

var peintures := {}
var simples: Array[Node] = []
var premier := true


func actualiser(
	etat: EtatCombat,
	equipe_observateur: int
) -> void:
	for enfant in simples:
		remove_child(enfant)
		enfant.queue_free()
	simples.clear()

	var niveau := 0
	var presentes := {}

	for zone in etat.zones_persistantes:
		if not zone.visible_pour(equipe_observateur):
			continue

		if SKINS.has(zone.motif):
			var cle := _cle(zone)
			presentes[cle] = true
			if not peintures.has(cle) or peintures[cle].part:
				_peindre(cle, zone, etat.grille)
			peintures[cle].noeud.position.y = HAUTEUR_PEINTURE + niveau * 0.0008
		else:
			creer_zone(
				zone,
				etat.grille,
				niveau
			)

		niveau += 1

	for cle in peintures:
		if not presentes.has(cle):
			peintures[cle].part = true
	premier = false


func _cle(zone: ZonePersistante) -> String:
	if zone.id > 0:
		return str(zone.id)
	return "%s|%d|%d" % [zone.cellules, zone.type, zone.motif]


## Un seul plan par zone ; le dessin, l'apparition et l'effacement sont dans le shader.
func _peindre(cle: String, zone: ZonePersistante, grille: Grille) -> void:
	if peintures.has(cle):
		peintures[cle].noeud.queue_free()
	var bas: Vector2i = zone.cellules[0]
	var haut := bas
	for cellule in zone.cellules:
		bas = Vector2i(mini(bas.x, cellule.x), mini(bas.y, cellule.y))
		haut = Vector2i(maxi(haut.x, cellule.x), maxi(haut.y, cellule.y))
	var cote := maxi(haut.x - bas.x, haut.y - bas.y) + 1
	var image := Image.create_empty(cote, cote, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 1))
	for cellule in zone.cellules:
		image.set_pixelv(cellule - bas, Color(0, 1, 0, 1))
	var materiau := ShaderMaterial.new()
	materiau.shader = SHADER
	materiau.render_priority = -1 # sous les socles des combattants
	materiau.set_shader_parameter("motif", SKINS[zone.motif])
	materiau.set_shader_parameter("cote", float(cote))
	# Le dessin est centré sur la case visée et prend la taille de la zone,
	# même si un mur ou le bord de la carte en coupe une partie.
	var milieu := zone.centre if zone.centre.x >= 0 else bas + Vector2i.ONE * (cote / 2)
	materiau.set_shader_parameter("rayon", float(zone.rayon))
	materiau.set_shader_parameter("centre", Vector2(milieu - bas) - Vector2.ONE * ((cote - 1) * 0.5))
	materiau.set_shader_parameter("graine", fposmod(bas.x * 1.37 + bas.y * 2.71, 5.0))
	var texture := ImageTexture.create_from_image(image)
	materiau.set_shader_parameter("cases", texture)
	var pose := 1.0 if premier else 0.0
	materiau.set_shader_parameter("pose", pose)
	var plan := PlaneMesh.new()
	plan.size = Vector2(cote, cote)
	var noeud := MeshInstance3D.new()
	noeud.mesh = plan
	noeud.material_override = materiau
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(noeud)
	noeud.position = (
		grille.cellule_vers_position(bas) + grille.cellule_vers_position(bas + Vector2i(cote - 1, cote - 1))
	) * 0.5 + Vector3.UP * HAUTEUR_PEINTURE
	peintures[cle] = {"noeud": noeud, "mat": materiau, "image": image, "texture": texture, "bas": bas,
		"cellules": zone.cellules.duplicate(), "lanceur": zone.lanceur, "marques": {},
		"pose": pose, "depart": 0.0, "eclat": 0.0, "part": false}


## Sursaut de lumière sur les glyphes d'un lanceur (Chef-d'œuvre).
func eclater(lanceur: Entite) -> void:
	for p in peintures.values():
		if p.lanceur == lanceur:
			p.eclat = 1.0


func _process(delta: float) -> void:
	for cle in peintures.keys():
		var p: Dictionary = peintures[cle]
		if not retenu:
			if p.part:
				p.depart += delta / DUREE_DEPART
				if p.depart >= 1.0:
					p.noeud.queue_free()
					peintures.erase(cle)
					continue
			elif p.pose < 1.0:
				p.pose = minf(1.0, p.pose + delta / DUREE_POSE)
		p.eclat = maxf(0.0, p.eclat - delta * 1.6)
		p.mat.set_shader_parameter("pose", p.pose)
		p.mat.set_shader_parameter("depart", p.depart)
		p.mat.set_shader_parameter("eclat", p.eclat)
		_lire_marques(p, delta)


## La peinture cède la place aux couleurs du plateau, case par case. Les PM la
## laissent en transparence ; le chemin, la portée et la zone d'un sort presque pas.
func _lire_marques(p: Dictionary, delta: float) -> void:
	if plateau == null:
		return
	var change := false
	for cellule in p.cellules:
		var voulu := plateau.poids_marque(cellule)
		var ancien: float = p.marques.get(cellule, 0.0)
		if is_equal_approx(voulu, ancien):
			continue
		var valeur := move_toward(ancien, voulu, delta * 9.0)
		p.marques[cellule] = valeur
		p.image.set_pixelv(cellule - p.bas, Color(valeur, 1, 0, 1))
		change = true
	if change:
		p.texture.update(p.image)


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
	simples.append(instance)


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
	simples.append(instance)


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
