class_name EffetDeplacement
extends Effet

enum TypeDeplacement {
	POUSSEE,
	ATTRACTION,
	TELEPORTATION,
	RAPPROCHEMENT,
	ECHANGE,
	# Élan du lanceur en ligne droite jusqu'à la case libre ciblée (En roue
	# libre) : arrêté par les obstacles et les occupants, sans PM.
	ELAN
}

@export var type_deplacement := TypeDeplacement.POUSSEE
@export var nombre_cases := 2
## Échange joué avant les dégâts du même sort (Mirage) : les places changent
## même si le coup est mortel. Ranger alors cet effet avant EffetDegats.
@export var avant_degats := false


func appliquer_en_combat(
	etat: EtatCombat,
	lanceur: Entite,
	cible: Entite
) -> Coup:
	if cible == lanceur or cible.pv <= 0 or lanceur.pv <= 0:
		return null

	if type_deplacement == TypeDeplacement.ECHANGE and avant_degats:
		if concerne(lanceur, cible):
			etat.echanger_positions(lanceur, cible)
		return null

	# Ces effets utilisent directement la case ciblée.
	if type_deplacement in [
		TypeDeplacement.TELEPORTATION,
		TypeDeplacement.ECHANGE,
		TypeDeplacement.ELAN
	]:
		return null

	var direction := direction_forcee(lanceur.cellule, cible.cellule)
	var cases := cases_forcees(lanceur.cellule, cible.cellule)

	match type_deplacement:
		TypeDeplacement.POUSSEE:
			etat.deplacer_en_ligne(
				cible, direction, cases
			)

		TypeDeplacement.ATTRACTION:
			etat.deplacer_en_ligne(
				cible, -direction, cases
			)

		TypeDeplacement.RAPPROCHEMENT:
			etat.deplacer_en_ligne(
				lanceur, direction, cases
			)

	return null


func appliquer_sur_case(
	etat: EtatCombat,
	lanceur: Entite,
	cellule: Vector2i
) -> void:
	if lanceur.pv <= 0:
		return

	match type_deplacement:
		TypeDeplacement.TELEPORTATION:
			etat.deplacer_force(lanceur, cellule, true)

		TypeDeplacement.ELAN:
			var ecart := cellule - lanceur.cellule
			etat.deplacer_en_ligne(lanceur, ecart.sign(), absi(ecart.x) + absi(ecart.y))

		TypeDeplacement.ECHANGE:
			if avant_degats:
				return # déjà fait avec les dégâts

			var cible := etat.entite_sur(cellule)

			if cible == null or cible == lanceur:
				return

			if cible.pv <= 0:
				return

			if not concerne(lanceur, cible):
				return

			etat.echanger_positions(lanceur, cible)


func case_valide(
	etat: EtatCombat,
	lanceur: Entite,
	cellule: Vector2i
) -> bool:
	match type_deplacement:
		TypeDeplacement.TELEPORTATION:
			return etat.cellule_libre(cellule)

		TypeDeplacement.ELAN:
			return chemin_elan_libre(etat, lanceur.cellule, cellule)

		TypeDeplacement.ECHANGE:
			var cible := etat.entite_sur(cellule)

			return (
				cible != null
				and cible != lanceur
				and cible.pv > 0
				and concerne(lanceur, cible)
			)

	return true


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	var texte := ""

	match type_deplacement:
		TypeDeplacement.POUSSEE:
			texte = "Pousse de %d case(s)" % nombre_cases

		TypeDeplacement.ATTRACTION:
			texte = "Attire de %d case(s)" % nombre_cases

		TypeDeplacement.RAPPROCHEMENT:
			texte = "Rapproche de %d case(s)" % nombre_cases

		TypeDeplacement.ELAN:
			return {
				"type": "neutre",
				"texte": "Élan en ligne droite jusqu’à la case ciblée",
				"afficher_filtre": false,
				"detail": "Arrêté par les obstacles et les occupants, sans PM"
			}

		TypeDeplacement.TELEPORTATION:
			return {
				"type": "neutre",
				"texte": "Téléporte sur la case ciblée",
				"afficher_filtre": false,
				"detail": "Destination libre obligatoire"
			}

		TypeDeplacement.ECHANGE:
			return {
				"type": "neutre",
				"texte": "Échange de positions",
				"detail": "Permutation instantanée avec la cible"
			}

	return {
		"type": "neutre",
		"texte": texte,
		"detail": "Sans PM. En diagonale : %d case(s), arrêté par un obstacle voisin" % ceili(nombre_cases / 2.0)
			if type_deplacement in [TypeDeplacement.POUSSEE, TypeDeplacement.ATTRACTION] else "Déplacement sans consommation de PM"
	}


## Sens d'un déplacement forcé, mêmes règles que Dofus pour toutes les classes :
## en ligne, tout droit ; sur la diagonale exacte, en diagonale ; ailleurs, tout
## droit sur l'axe où les deux cases sont le plus éloignées.
static func direction_forcee(origine: Vector2i, cible: Vector2i) -> Vector2i:
	var ecart := cible - origine
	if absi(ecart.x) == absi(ecart.y):
		return ecart.sign()
	if absi(ecart.x) > absi(ecart.y):
		return Vector2i(signi(ecart.x), 0)
	return Vector2i(0, signi(ecart.y))


## Une case en diagonale en vaut deux : la distance y est divisée par deux et
## arrondie au supérieur. Une attraction ne dépasse jamais l'autre combattant.
func cases_forcees(origine: Vector2i, cible: Vector2i) -> int:
	var ecart := (cible - origine).abs()
	if ecart.x == ecart.y:
		return ceili(nombre_cases / 2.0)
	if type_deplacement == TypeDeplacement.POUSSEE:
		return nombre_cases
	return mini(nombre_cases, maxi(ecart.x, ecart.y))


## Élan : case d'arrivée libre, alignée avec le départ, et toutes les cases
## traversées libres (ni obstacle ni occupant).
static func chemin_elan_libre(etat: EtatCombat, depart: Vector2i, arrivee: Vector2i) -> bool:
	var ecart := arrivee - depart
	if ecart == Vector2i.ZERO or (ecart.x != 0 and ecart.y != 0):
		return false
	var direction := ecart.sign()
	var case_suivante := depart
	for i in absi(ecart.x) + absi(ecart.y):
		case_suivante += direction
		if not etat.cellule_libre(case_suivante):
			return false
	return true
