class_name DecorTheatre
extends Decor
## Grand Théâtre (rediseño aprobado) : une seule malle de fond, fixée au monde,
## redresse l'illustration (gradins, rideaux, ciel, parquet et damier) sur la
## vraie grille ; les obstacles sont des reliefs bas de bois rouge, un module
## par case bloquée lue dans grille.obstacles. Les clics, les marques, les
## règles et le réseau ne changent pas : seule la vue de cette arène change.
## Les autres cartes gardent Decor (fond plat + plateforme en blocs).

const FOND_THEATRE := preload("res://assets/grand_theatre/parquet.png")
const MOTIFS := {
	"sol": preload("res://assets/grand_theatre/sol.png"),
	"mascara": preload("res://assets/grand_theatre/mascara.png"),
	"fanal": preload("res://assets/grand_theatre/fanal.png"),
}
const SHADER_DESSUS := preload("res://vue/relief_theatre_dessus.gdshader")
const SHADER_COTES := preload("res://vue/relief_theatre_cotes.gdshader")
const CARTE_THEATRE := "res://donnees/grand_theatre.tres"

## Illustration de référence et sa projection (apoyo/Alineacion.md).
const IMAGE := Vector2(1672.0, 941.0)
const CENTRE_X := 836.0
const HAUT_Y := 110.0
const DEMI_LARGEUR := 731.0
const DEMI_HAUTEUR := 349.0
const BOMBE := 61.0
## Hauteur du losange peint (869 - 110) : donne l'inclinaison de la caméra.
const HAUTEUR_LOSANGE := 759.0
## Canton des reliefs : ~11 px dans l'image de 1672 × 941.
const HAUTEUR_RELIEF := 0.26
## Recul de la bande de décor derrière le plateau, le long de la vue.
const RECUL_BANDE := 30.0
## La bande passe sous le bord du plateau (aucune fente au raccord).
const RECOUVREMENT := 0.12

const COULEUR_OMBRE := Color("#4c0d23")
const COULEUR_COTE_DROIT := Color("#602131")
const COULEUR_COTE_GAUCHE := Color("#8c3530")
const COULEUR_COTE_CACHE := Color("#4c1426")

var camera_theatre: Camera3D
var elevation := 0.0
var fond_theatre: MeshInstance3D
var reliefs: Node3D
var motifs_places := {}


## Vrai pour le Grand Théâtre de 21 × 21 (seule carte redessinée).
static func pour(carte: Carte) -> bool:
	if carte == null or carte.largeur() != 21 or carte.hauteur() != 21:
		return false
	return carte.resource_path == CARTE_THEATRE or carte.nom == "Grand Théâtre"


## Motif d'une case bloquée, comme dans datos/obstaculos.json : Fanaux en
## colonnes 2 et 18, masque sur les cases impaires hors colonne 10, sinon soleil.
static func motif(cellule: Vector2i) -> String:
	if cellule.x == 2 or cellule.x == 18:
		return "fanal"
	if (cellule.x + cellule.y) % 2 == 1 and cellule.x != 10:
		return "mascara"
	return "sol"


## UV de l'illustration pour un sommet (i, j) de la grille de n cases.
static func uv_image(i: float, j: float, n: float) -> Vector2:
	var a := i / n
	var b := j / n
	return Vector2(
		(CENTRE_X + DEMI_LARGEUR * (a - b)) / IMAGE.x,
		(HAUT_Y + DEMI_HAUTEUR * (a + b) + BOMBE * a * b) / IMAGE.y)


## Même azimut que Decor ; hauteur et échelle réglées pour que le losange
## occupe à 100 % la place qu'il a dans l'illustration.
func preparer(camera: Camera3D) -> void:
	camera_theatre = camera
	elevation = asin(HAUTEUR_LOSANGE / (2.0 * DEMI_LARGEUR))
	var direction := Vector3(cos(elevation) / sqrt(2.0), sin(elevation), cos(elevation) / sqrt(2.0))
	camera.look_at_from_position(direction * 40.0, Vector3.ZERO)
	camera.size = 21.0 * sqrt(2.0) * IMAGE.y / (2.0 * DEMI_LARGEUR)
	camera.h_offset = 0.0
	# Centre du losange peint : (110 + 869) / 2 = 489,5 px, centre de l'image 470,5 px.
	camera.v_offset = ((HAUT_Y + HAUTEUR_LOSANGE * 0.5) - IMAGE.y * 0.5) / pixels_par_unite()
	camera.far = 200.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#c9a3d4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d0b7d1")
	env.ambient_light_energy = 0.8
	camera.environment = env


func pixels_par_unite() -> float:
	return IMAGE.y / camera_theatre.size


## Point du monde, sur le plan de la vue reculé de `recul`, qui se projette au
## pixel p de l'illustration quand le zoom est à 100 %.
func point_ecran(p: Vector2, recul: float) -> Vector3:
	var base := camera_theatre.transform.basis
	var ppu := pixels_par_unite()
	var cx := (p.x - IMAGE.x * 0.5) / ppu + camera_theatre.h_offset
	var cy := (IMAGE.y * 0.5 - p.y) / ppu + camera_theatre.v_offset
	return base.x * cx + base.y * cy - base.z * recul


func construire(grille: Grille) -> void:
	_construire_fond(grille)
	_construire_reliefs(grille)


# --- Fond redressé : plateau (22 × 22 sommets) + bande jusqu'au cadre ---

func _construire_fond(grille: Grille) -> void:
	var n := float(grille.largeur)
	var demi := Vector2(grille.largeur, grille.hauteur) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sommet := func(i: float, j: float) -> Array:
		return [Vector3(i - demi.x, 0.0, j - demi.y), uv_image(i, j, n)]
	var ajouter := func(s: Array) -> void:
		st.set_uv(s[1])
		st.add_vertex(s[0])
	# Plateau : deux triangles par case, UV de l'illustration à chaque sommet.
	for j in grille.hauteur:
		for i in grille.largeur:
			var a: Array = sommet.call(i, j)
			var b: Array = sommet.call(i + 1, j)
			var c: Array = sommet.call(i + 1, j + 1)
			var d: Array = sommet.call(i, j + 1)
			for s in [a, b, c, a, c, d]:
				ajouter.call(s)
	# Bande : chaque côté du losange rejoint le coin de l'image qui lui fait
	# face, puis un triangle entre chaque pointe et les deux coins voisins.
	# Les sommets du bord sont un peu rentrés (sous le plateau) et reculés le
	# long de la vue : même place à l'écran, toujours derrière le jeu.
	var recul := camera_theatre.transform.basis.z * RECUL_BANDE
	var bord := func(i: float, j: float) -> Array:
		var ii := clampf(i, RECOUVREMENT, n - RECOUVREMENT)
		var jj := clampf(j, RECOUVREMENT, n - RECOUVREMENT)
		return [Vector3(ii - demi.x, 0.0, jj - demi.y) - recul, uv_image(ii, jj, n)]
	var coin := func(uv: Vector2) -> Array:
		return [point_ecran(uv * IMAGE, RECUL_BANDE), uv]
	var haut_gauche: Array = coin.call(Vector2(0, 0))
	var haut_droit: Array = coin.call(Vector2(1, 0))
	var bas_droit: Array = coin.call(Vector2(1, 1))
	var bas_gauche: Array = coin.call(Vector2(0, 1))
	# Côtés (i, j) parcourus dans le sens des aiguilles d'une montre à l'écran.
	var cotes := [
		[Vector2(0, 0), Vector2(1, 0), haut_droit],   # pointe haute → droite
		[Vector2(n, 0), Vector2(0, 1), bas_droit],    # droite → bas
		[Vector2(n, n), Vector2(-1, 0), bas_gauche],  # bas → gauche
		[Vector2(0, n), Vector2(0, -1), haut_gauche], # gauche → pointe haute
	]
	for cote in cotes:
		var depart: Vector2 = cote[0]
		var pas: Vector2 = cote[1]
		for k in int(n):
			var p0 := depart + pas * k
			var p1 := depart + pas * (k + 1)
			for s in [bord.call(p0.x, p0.y), bord.call(p1.x, p1.y), cote[2]]:
				ajouter.call(s)
	var pointes := [
		[bord.call(0, 0), haut_gauche, haut_droit],
		[bord.call(n, 0), haut_droit, bas_droit],
		[bord.call(n, n), bas_droit, bas_gauche],
		[bord.call(0, n), bas_gauche, haut_gauche],
	]
	for triangle in pointes:
		for s in triangle:
			ajouter.call(s)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = FOND_THEATRE
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	fond_theatre = MeshInstance3D.new()
	fond_theatre.name = "FondTheatre"
	fond_theatre.mesh = st.commit()
	fond_theatre.material_override = mat
	fond_theatre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fond_theatre)


# --- Reliefs : un module par case bloquée, maillage et matériaux partagés ---

func _construire_reliefs(grille: Grille) -> void:
	reliefs = Node3D.new()
	reliefs.name = "Reliefs"
	add_child(reliefs)
	var maillage := maillage_relief()
	var cotes := ShaderMaterial.new()
	cotes.shader = SHADER_COTES
	cotes.set_shader_parameter("hauteur", HAUTEUR_RELIEF)
	var dessus := {}
	for nom in MOTIFS:
		var m := ShaderMaterial.new()
		m.shader = SHADER_DESSUS
		m.set_shader_parameter("motif", MOTIFS[nom])
		m.set_shader_parameter("sin_elevation", sin(elevation))
		dessus[nom] = m
	motifs_places.clear()
	for cellule in grille.obstacles:
		var nom := motif(cellule)
		var module := MeshInstance3D.new()
		module.name = "Relief_%d_%d" % [cellule.x, cellule.y]
		module.mesh = maillage
		module.set_surface_override_material(0, dessus[nom])
		module.set_surface_override_material(1, cotes)
		module.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		module.position = grille.cellule_vers_position(cellule)
		reliefs.add_child(module)
		motifs_places[cellule] = nom
	reliefs.add_child(ombre_contact(grille))


## Une case exactement (1 × 1), dessus à HAUTEUR_RELIEF : des cases voisines
## se touchent arête contre arête, sans jour ni chevauchement.
static func maillage_relief() -> ArrayMesh:
	var h := HAUTEUR_RELIEF
	var maillage := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var dessus := [Vector3(-0.5, h, -0.5), Vector3(0.5, h, -0.5), Vector3(0.5, h, 0.5), Vector3(-0.5, h, 0.5)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[k])
		st.add_vertex(dessus[k])
	st.commit(maillage)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Côtés : u le long de l'arête, v de bas (0) en haut (1). Couleur par face :
	# les deux faces vues par la caméra (+x et +z) ont les teintes du SVG.
	var faces := [
		[Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3.RIGHT, COULEUR_COTE_DROIT],
		[Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5), Vector3.BACK, COULEUR_COTE_GAUCHE],
		[Vector3(-0.5, 0, 0.5), Vector3(-0.5, 0, -0.5), Vector3.LEFT, COULEUR_COTE_CACHE],
		[Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3.FORWARD, COULEUR_COTE_CACHE],
	]
	for f in faces:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var quad := [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [b + Vector3.UP * h, Vector2(1, 1)], [a + Vector3.UP * h, Vector2(0, 1)]]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_color(f[3])
			st.set_normal(f[2])
			st.set_uv(quad[k][1])
			st.add_vertex(quad[k][0])
	st.commit(maillage)
	return maillage


## Ombre de contact courte, une seule couche pour tout le plateau : les ombres
## des modules voisins ne s'additionnent pas. Décalée vers le bas de l'écran.
func ombre_contact(grille: Grille) -> MeshInstance3D:
	var par_case := 24
	var taille := Vector2i(grille.largeur, grille.hauteur) * par_case
	var image := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(COULEUR_OMBRE, 0.0))
	var decalage := 0.08
	var marge := 0.05
	var flou := 0.05
	for cellule in grille.obstacles:
		var x0 := cellule.x + decalage - marge
		var x1 := cellule.x + 1 + decalage + marge
		var z0 := cellule.y + decalage - marge
		var z1 := cellule.y + 1 + decalage + marge
		for py in range(maxi(0, floori((z0 - flou) * par_case)), mini(taille.y, ceili((z1 + flou) * par_case))):
			for px in range(maxi(0, floori((x0 - flou) * par_case)), mini(taille.x, ceili((x1 + flou) * par_case))):
				var x := (px + 0.5) / par_case
				var z := (py + 0.5) / par_case
				var dx := maxf(maxf(x0 - x, x - x1), 0.0)
				var dz := maxf(maxf(z0 - z, z - z1), 0.0)
				var alpha := 0.3 * (1.0 - smoothstep(0.0, flou, Vector2(dx, dz).length()))
				if alpha > image.get_pixel(px, py).a:
					image.set_pixel(px, py, Color(COULEUR_OMBRE, alpha))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(image)
	var plan := PlaneMesh.new()
	plan.size = Vector2(grille.largeur, grille.hauteur)
	var ombre := MeshInstance3D.new()
	ombre.name = "OmbreContact"
	ombre.mesh = plan
	ombre.material_override = mat
	ombre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ombre.position = Vector3(0, 0.004, 0)
	return ombre
