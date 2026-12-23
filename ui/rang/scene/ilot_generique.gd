class_name IlotGenerique
extends Node3D
## Îlot provisoire des écrans Personnages et Création (v0.6.4).
##
## Utilisé tant qu'une classe n'a pas de `scene_ilot`. Même forme pour toutes
## les classes (dessus plat, liseré, rocher en pointe) : seules les couleurs,
## tirées de la teinte de la classe, changent. Rendu toon avec contour.

const RAYON := 1.35
const EPAISSEUR := 0.16

## Crée l'îlot aux couleurs de `teinte`. Le Marker3D « Emplacement » est au
## centre du dessus, à Y = 0.
static func creer(teinte: Color) -> IlotGenerique:
	var ilot := IlotGenerique.new()
	ilot.name = "IlotGenerique"
	ilot._construire(teinte)
	return ilot

static func couleurs_de(teinte: Color) -> Dictionary:
	var h := teinte.h
	var s := teinte.s
	return {
		"dessus": Color.from_hsv(h, s * 0.5, 0.58),
		"flanc": Color.from_hsv(h, s * 0.55, 0.33),
		"roche": Color.from_hsv(h, s * 0.45, 0.27),
		"accent": Color.from_hsv(h, minf(1.0, s * 0.85 + 0.1), 1.0),
		"contour": Color.from_hsv(h, s * 0.6, 0.07),
	}

func _construire(teinte: Color) -> void:
	var c := couleurs_de(teinte)
	var contour := _materiau_contour(c.contour)

	var dessus := CylinderMesh.new()
	dessus.top_radius = RAYON
	dessus.bottom_radius = RAYON - 0.04
	dessus.height = EPAISSEUR
	dessus.radial_segments = 48
	dessus.rings = 1
	_piece(dessus, Vector3(0, -EPAISSEUR / 2.0, 0), _materiau_toon(c.dessus), contour)

	var lisere := CylinderMesh.new()
	lisere.top_radius = RAYON + 0.015
	lisere.bottom_radius = RAYON + 0.015
	lisere.height = 0.035
	lisere.radial_segments = 48
	var lumineux := StandardMaterial3D.new()
	lumineux.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lumineux.albedo_color = c.accent
	_piece(lisere, Vector3(0, -0.02, 0), lumineux, null)

	_piece(_rocher(c.roche, hash(teinte.to_html())), Vector3.ZERO, _materiau_toon(c.roche), contour)

	var emplacement := Marker3D.new()
	emplacement.name = "Emplacement"
	add_child(emplacement)

## Rocher à facettes sous le dessus : trois anneaux irréguliers puis la pointe.
func _rocher(_couleur: Color, graine: int) -> ArrayMesh:
	var aleatoire := RandomNumberGenerator.new()
	aleatoire.seed = graine
	var cotes := 11
	var anneaux := [
		{"y": -EPAISSEUR, "r": RAYON - 0.05, "jeu": 0.03},
		{"y": -0.62, "r": 0.98, "jeu": 0.12},
		{"y": -1.08, "r": 0.52, "jeu": 0.12},
	]
	var points: Array = []
	for anneau in anneaux:
		var ligne: Array[Vector3] = []
		for i in cotes:
			var angle := TAU * i / cotes + aleatoire.randf_range(-0.12, 0.12)
			var r: float = anneau.r + aleatoire.randf_range(-anneau.jeu, anneau.jeu)
			var y: float = anneau.y + aleatoire.randf_range(-0.05, 0.05)
			ligne.append(Vector3(cos(angle) * r, y, sin(angle) * r))
		points.append(ligne)
	var pointe := Vector3(aleatoire.randf_range(-0.1, 0.1), -1.6, aleatoire.randf_range(-0.1, 0.1))

	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	outil.set_smooth_group(-1)
	for a in points.size() - 1:
		var haut: Array = points[a]
		var bas: Array = points[a + 1]
		for i in cotes:
			var j := (i + 1) % cotes
			_triangle(outil, haut[i], bas[i], haut[j])
			_triangle(outil, haut[j], bas[i], bas[j])
	var dernier: Array = points.back()
	for i in cotes:
		_triangle(outil, dernier[i], pointe, dernier[(i + 1) % cotes])
	outil.generate_normals()
	return outil.commit()

func _triangle(outil: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Ordre vérifié au rendu : faces visibles de l'extérieur.
	outil.add_vertex(a)
	outil.add_vertex(b)
	outil.add_vertex(c)

func _piece(mesh: Mesh, pos: Vector3, mat: Material, contour: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	if contour:
		m.material_overlay = contour
	m.position = pos
	add_child(m)
	return m

func _materiau_toon(couleur: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0
	return mat

## Contour façon toon : coque gonflée vue de l'intérieur.
func _materiau_contour(couleur: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = couleur
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.grow = true
	mat.grow_amount = 0.03
	return mat
