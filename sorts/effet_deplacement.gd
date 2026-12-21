class_name EffetDeplacement
extends Effet

enum TypeDeplacement {
	POUSSEE,
	ATTRACTION,
	TELEPORTATION,
	RAPPROCHEMENT,
	ECHANGE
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

	# Ces deux effets utilisent directement la case ciblée.
	if type_deplacement in [
		TypeDeplacement.TELEPORTATION,
		TypeDeplacement.ECHANGE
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
