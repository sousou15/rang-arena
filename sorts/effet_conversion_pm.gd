class_name EffetConversionPM
extends Effet
## Convertit tous les PM restants du lanceur en PA, 1 pour 1, en une seule
## opération (Flemme). Les PM pris en compte sont ceux qui restent après les
## déplacements et les retraits. Les PA gagnés peuvent dépasser le maximum
## pendant ce tour ; la fin de tour remet PA et PM à leur maximum, donc rien
## n'est reporté au tour suivant. Sans PM, la case n'est pas valide : le
## lancer est refusé avant toute dépense.


func _init():
	filtre = Filtre.ALLIES


func appliquer_en_combat(_etat: EtatCombat, lanceur: Entite, cible: Entite) -> Coup:
	if cible != lanceur or lanceur.pv <= 0 or lanceur.pm <= 0:
		return null
	var points := lanceur.pm
	lanceur.pm = 0
	lanceur.pa += points
	return Coup.variation(lanceur, Coup.Nature.PA, points)


func case_valide(_etat: EtatCombat, lanceur: Entite, cellule: Vector2i) -> bool:
	return cellule == lanceur.cellule and lanceur.pm >= 1


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return {
		"type": "pa",
		"texte": "Convertit les PM restants en PA (1 pour 1)",
		"afficher_filtre": false,
		"detail": "Tous les PM d’un coup ; les PA en plus sont perdus en fin de tour"
	}
