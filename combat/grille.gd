class_name Grille
extends RefCounted

const OBSTACLE := "#"
const TROU := "o"

var largeur: int
var hauteur: int
var obstacles: Array[Vector2i] = []
var trous: Array[Vector2i] = []
var hors_carte: Dictionary[Vector2i, bool] = {}
var astar := AStarGrid2D.new()


func _init(carte: Carte):
	largeur = carte.largeur()
	hauteur = carte.hauteur()
	astar.region = Rect2i(0, 0, largeur, hauteur)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	obstacles = carte.cases_de(OBSTACLE)
	trous = carte.cases_de(TROU)
	for cellule in obstacles + trous:
		astar.set_point_solid(cellule, true)

	# Une case hors carte n'est ni un obstacle ni de l'eau :
	# elle n'est jamais dessinée et reste définitivement inaccessible.
	for cellule in carte.cases_hors_carte():
		hors_carte[cellule] = true
		astar.set_point_solid(cellule, true)


func cellule_existe(cellule: Vector2i) -> bool:
	return astar.region.has_point(cellule) and not hors_carte.has(cellule)


func est_infranchissable(cellule: Vector2i) -> bool:
	return (
		not cellule_existe(cellule)
		or cellule in obstacles
		or cellule in trous
	)


func toutes_les_cellules() -> Array[Vector2i]:
	var cellules: Array[Vector2i] = []
	for x in largeur:
		for z in hauteur:
			var cellule := Vector2i(x, z)
			if cellule_existe(cellule):
				cellules.append(cellule)
	return cellules


func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func cellules_dans_rayon(
	centre: Vector2i, rayon_min: int, rayon_max: int
) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []
	if not cellule_existe(centre):
		return resultat

	for cellule in toutes_les_cellules():
		var d := distance(centre, cellule)
		if d >= rayon_min and d <= rayon_max:
			resultat.append(cellule)
	return resultat


# Cases dont l'intérieur est traversé par le trait reliant les centres de
# depart et arrivee (extrémités exclues). Un coin frôlé ne compte pas.
# Calcul en entiers : aucun problème d'arrondi.
func cellules_traversees(
	depart: Vector2i, arrivee: Vector2i
) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []
	var dx := absi(arrivee.x - depart.x)
	var dy := absi(arrivee.y - depart.y)
	var pas := (arrivee - depart).sign()
	var cellule := depart
	var ix := 0
	var iy := 0
	while cellule != arrivee:
		# < 0 : le trait sort par un côté vertical, > 0 : horizontal,
		# 0 : il passe pile par un coin
		var ecart := (1 + 2 * ix) * dy - (1 + 2 * iy) * dx
		if ecart <= 0:
			cellule.x += pas.x
			ix += 1
		if ecart >= 0:
			cellule.y += pas.y
			iy += 1
		if cellule != arrivee:
			resultat.append(cellule)
	return resultat


func vue_degagee(
	depart: Vector2i, arrivee: Vector2i, bloqueurs: Array[Vector2i]
) -> bool:
	if not cellule_existe(depart) or not cellule_existe(arrivee):
		return false

	for cellule in cellules_traversees(depart, arrivee):
		# Le décor situé en dehors du plateau coupe la ligne de vue.
		if not cellule_existe(cellule) or cellule in bloqueurs:
			return false
	return true


func bloquer(cellule: Vector2i, bloquee: bool):
	if not cellule_existe(cellule):
		return

	astar.set_point_solid(cellule, bloquee or est_infranchissable(cellule))


func chemin(depart: Vector2i, arrivee: Vector2i) -> Array[Vector2i]:
	if not cellule_existe(depart) or not cellule_existe(arrivee):
		return []

	return astar.get_id_path(depart, arrivee)


func accessibles(depart: Vector2i, pm: int) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []
	for cellule in toutes_les_cellules():
		var d := chemin(depart, cellule).size() - 1
		if d >= 1 and d <= pm:
			resultat.append(cellule)
	return resultat


func cellule_vers_position(cellule: Vector2i) -> Vector3:
	return Vector3(
		cellule.x - largeur / 2.0 + 0.5, 0, cellule.y - hauteur / 2.0 + 0.5
	)


func position_vers_cellule(pos: Vector3) -> Vector2i:
	return Vector2i(
		floori(pos.x + largeur / 2.0), floori(pos.z + hauteur / 2.0)
	)
