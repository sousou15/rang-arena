class_name Effet
extends Resource

enum Filtre { ENNEMIS, ALLIES, TOUS }

@export var filtre := Filtre.ENNEMIS

const NOMS_COULEURS := [
	"rouges", "bleus", "jaunes", "verts", "mauves"
]


func concerne(lanceur: Entite, entite: Entite) -> bool:
	match filtre:
		Filtre.ENNEMIS:
			return entite.equipe != lanceur.equipe
		Filtre.ALLIES:
			return entite.equipe == lanceur.equipe
	return true


func appliquer(_lanceur: Entite, _cible: Entite) -> Coup:
	return null


func appliquer_en_combat(
	_etat: EtatCombat, lanceur: Entite, cible: Entite
) -> Coup:
	return appliquer(lanceur, cible)


func appliquer_sur_case(
	_etat: EtatCombat, _lanceur: Entite, _cellule: Vector2i
) -> void:
	pass


func case_valide(
	_etat: EtatCombat, _lanceur: Entite, _cellule: Vector2i
) -> bool:
	return true


func nom_filtre() -> String:
	match filtre:
		Filtre.ENNEMIS:
			return "Ennemis"
		Filtre.ALLIES:
			return "Alliés"
		Filtre.TOUS:
			return "Tous"
	return ""


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return {
		"type": "neutre",
		"texte": "Effet non renseigné"
	}
