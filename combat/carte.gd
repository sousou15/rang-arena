@tool
class_name Carte
extends Resource

const HORS_CARTE := "x"

@export var nom := ""
@export_multiline var plan := ""


func lignes() -> PackedStringArray:
	var resultat := PackedStringArray()
	for ligne in plan.split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			resultat.append(propre)
	return resultat


func hauteur() -> int:
	return lignes().size()


func largeur() -> int:
	var plus_longue := 0
	for ligne in lignes():
		plus_longue = maxi(plus_longue, ligne.length())
	return plus_longue


func cases_de(symbole: String) -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []
	var lignes_plan := lignes()
	for z in lignes_plan.size():
		var ligne := lignes_plan[z]
		for x in ligne.length():
			if ligne[x] == symbole:
				resultat.append(Vector2i(x, z))
	return resultat


# Les x et les caractères manquants des lignes courtes n'existent pas.
# Le rectangle de stockage conserve ses dimensions et ses coordonnées.
func cases_hors_carte() -> Array[Vector2i]:
	var resultat: Array[Vector2i] = []
	var lignes_plan := lignes()
	var largeur_plan := largeur()

	for z in lignes_plan.size():
		var ligne := lignes_plan[z]
		for x in largeur_plan:
			if x >= ligne.length() or ligne[x] == HORS_CARTE:
				resultat.append(Vector2i(x, z))

	return resultat

func erreur_placement(
	nb_allies: int,
	nb_ennemis: int
) -> String:
	var cases_allies := cases_de("A")
	var cases_ennemis := cases_de("B")

	if nb_allies <= 0 or nb_ennemis <= 0:
		return "Chaque équipe doit avoir un combattant."

	if cases_allies.size() < nb_allies:
		return (
			"Pas assez de cases de placement alliées."
		)

	if cases_ennemis.size() < nb_ennemis:
		return (
			"Pas assez de cases de placement ennemies."
		)

	return ""
