class_name EffetSoin
extends Effet

@export var soins_min := 10
@export var soins_max := 15

const COULEUR_SOIN := 3


func _init():
	filtre = Filtre.ALLIES


func appliquer(lanceur: Entite, cible: Entite) -> Coup:
	if cible.pv <= 0:
		return null

	var minimum := maxi(0, soins_min)
	var maximum := maxi(minimum, soins_max)

	var jet := roundi(randi_range(minimum, maximum) * (1.0 + lanceur.caracteristiques.intensite / 100.0))
	var pv_manquants := maxi(0, cible.pv_max - cible.pv)
	var soin := mini(jet, pv_manquants)

	if soin == 0:
		return null

	cible.pv += soin
	lanceur.bilan[1]+=soin

	return Coup.new(
		cible,
		soin,
		COULEUR_SOIN,
		true
	)


func infos_infobulle(lanceur: Entite) -> Dictionary:
	var minimum := maxi(0, soins_min)
	var maximum := maxi(minimum, soins_max)

	return {
		"type": "soin",
		"texte": "+%d à %d PV" % [
			roundi(minimum * (1.0 + lanceur.caracteristiques.intensite / 100.0)), roundi(maximum * (1.0 + lanceur.caracteristiques.intensite / 100.0))
		],
		"detail": "Limité aux PV manquants"
	}
