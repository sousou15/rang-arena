@tool
class_name ZoneEffet
extends Resource

enum Forme {
	MONOCIBLE,
	LOSANGE,
	CROIX,
	LIGNE,
	CONE,
	ANNEAU,
	CARRE,
	DIAGONALES,
	TROIS_CASES_FRONT,
	DOUBLE_FRONT,
	CONSTELLATION,
	ONDE_DIVERGENTE,
	PERSONNALISEE,
	# Rangées parallèles vers l'avant, du centre à rayon_max ; largeur = rangées
	# de chaque côté. Un obstacle arrête sa rangée (EtatCombat.cellules_zone).
	COULOIRS
}

enum Origine {
	CIBLE,
	LANCEUR
}

const NOMS := [
	"Monocible",
	"Losange",
	"Croix",
	"Ligne",
	"Cône",
	"Anneau",
	"Carré",
	"Diagonales",
	"Front transversal",
	"Double front",
	"Constellation",
	"Onde divergente",
	"Personnalisée",
	"Couloirs parallèles"
]

@export var forme: Forme = Forme.LOSANGE:
	set(valeur):
		forme = valeur
		emit_changed()

@export_range(0, 12, 1, "or_greater")
var rayon_min := 0:
	set(valeur):
		rayon_min = maxi(0, valeur)
		emit_changed()

@export_range(0, 12, 1, "or_greater")
var rayon_max := 1:
	set(valeur):
		rayon_max = maxi(0, valeur)
		emit_changed()

@export_range(1, 12)
var largeur := 1:
	set(valeur):
		largeur = maxi(1, valeur)
		emit_changed()

@export_range(1, 12)
var espacement := 2:
	set(valeur):
		espacement = maxi(1, valeur)
		emit_changed()

@export var orientation_automatique := true:
	set(valeur):
		orientation_automatique = valeur
		emit_changed()

@export var origine: Origine = Origine.CIBLE:
	set(valeur):
		origine = valeur
		emit_changed()

@export var cases_personnalisees: Array[Vector2i] = []:
	set(valeur):
		cases_personnalisees = valeur
		emit_changed()


func nom_forme() -> String:
	return NOMS[forme]


func decalages() -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []

	if forme == Forme.PERSONNALISEE:
		for cellule in cases_personnalisees:
			if cellule not in resultat:
				resultat.append(cellule)

		return resultat

	if forme == Forme.MONOCIBLE:
		resultat.append(Vector2i.ZERO)
		return resultat

	var minimum := mini(rayon_min, rayon_max)
	var maximum := rayon_max

	var limite := maxi(maximum, largeur)

	for x in range(-limite, limite + 1):
		for y in range(-limite, limite + 1):
			if contient(x, y, minimum, maximum):
				resultat.append(Vector2i(x, y))

	return resultat


func contient(
	x: int,
	y: int,
	minimum: int,
	maximum: int
) -> bool:
	var ax := absi(x)
	var ay := absi(y)
	var distance := ax + ay

	match forme:
		Forme.LOSANGE:
			return (
				distance >= minimum
				and distance <= maximum
			)

		Forme.CROIX:
			return (
				(x == 0 or y == 0)
				and distance >= minimum
				and distance <= maximum
			)

		Forme.LIGNE:
			return (
				y == 0
				and x >= minimum
				and x <= maximum
			)

		Forme.CONE:
			return (
				x >= minimum
				and x <= maximum
				and ay <= x
			)

		Forme.ANNEAU:
			var interieur := (
				maximum if minimum == 0 else minimum
			)

			return (
				distance >= interieur
				and distance <= maximum
			)

		Forme.CARRE:
			var rayon := maxi(ax, ay)

			return (
				rayon >= minimum
				and rayon <= maximum
			)

		Forme.DIAGONALES:
			return (
				ax == ay
				and ax >= minimum
				and ax <= maximum
			)

		Forme.TROIS_CASES_FRONT:
			return (
				x == 0
				and ay >= minimum
				and ay <= maximum
			)

		Forme.DOUBLE_FRONT:
			return (
				x >= minimum
				and x <= maximum
				and ay == largeur
			)

		Forme.CONSTELLATION:
			return (
				x % espacement == 0
				and y % espacement == 0
				and distance >= minimum
				and distance <= maximum
			)

		Forme.COULOIRS:
			return (
				x >= minimum
				and x <= maximum
				and ay <= largeur
			)

		Forme.ONDE_DIVERGENTE:
			return (
				x >= minimum
				and x <= maximum
				and ay == x
			)

	return false


func direction_zone(
	lanceur: Vector2i,
	cible: Vector2i
) -> Vector2i:
	if not orientation_automatique:
		return Vector2i.RIGHT

	var difference := cible - lanceur

	if difference == Vector2i.ZERO:
		return Vector2i.RIGHT

	if absi(difference.x) >= absi(difference.y):
		return Vector2i(signi(difference.x), 0)

	return Vector2i(0, signi(difference.y))


func cellules(
	lanceur: Vector2i,
	cible: Vector2i
) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []

	var centre := (
		lanceur if origine == Origine.LANCEUR
		else cible
	)

	var direction := direction_zone(lanceur, cible)

	var perpendiculaire := Vector2i(
		-direction.y,
		direction.x
	)

	for decalage in decalages():
		var cellule := (
			centre
			+ direction * decalage.x
			+ perpendiculaire * decalage.y
		)

		resultat.append(cellule)

	return resultat
