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


func appliquer_en_combat(
	etat: EtatCombat,
	lanceur: Entite,
	cible: Entite
) -> Coup:
	if cible == lanceur or cible.pv <= 0 or lanceur.pv <= 0:
		return null

	# Ces effets utilisent directement la case ciblée.
	if type_deplacement in [
		TypeDeplacement.TELEPORTATION,
		TypeDeplacement.ECHANGE,
		TypeDeplacement.ELAN
	]:
		return null

	var difference := cible.cellule - lanceur.cellule

	# Les déplacements forcés se font en ligne droite.
	if difference.x != 0 and difference.y != 0:
		return null

	var direction := difference.sign()

	match type_deplacement:
		TypeDeplacement.POUSSEE:
			etat.deplacer_en_ligne(
				cible, direction, nombre_cases
			)

		TypeDeplacement.ATTRACTION:
			etat.deplacer_en_ligne(
				cible, -direction, nombre_cases
			)

		TypeDeplacement.RAPPROCHEMENT:
			etat.deplacer_en_ligne(
				lanceur, direction, nombre_cases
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
		"detail": "Déplacement sans consommation de PM"
	}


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
