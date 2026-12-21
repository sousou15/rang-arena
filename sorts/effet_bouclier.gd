class_name EffetBouclier
extends Effet

@export_range(1, 10000, 1, "or_greater")
var points := 50

@export_range(1, 20, 1, "or_greater")
var duree := 2


func _init():
	filtre = Filtre.ALLIES


func appliquer(_lanceur: Entite, cible: Entite) -> Coup:
	var gain := cible.ajouter_bouclier(
		points, duree
	)

	_lanceur.bilan[3]+=gain
	if gain <= 0:
		return null

	return Coup.variation(
		cible,
		Coup.Nature.BOUCLIER,
		gain
	)


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return {
		"type": "bouclier",
		"texte": "+%d bouclier (%d tour(s))" % [
			points,
			duree
		],
		"detail": "Absorbe les dégâts avant les PV"
	}
