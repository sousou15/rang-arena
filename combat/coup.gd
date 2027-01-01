class_name Coup
extends RefCounted

enum Nature { PV, PA, PM, BOUCLIER }

var cible: Entite
var valeur: int
var couleur: int
var soin: bool
var critique: bool
var nature: Nature
var gain: bool
var bouclier_absorbe := 0
var points_resistes := 0
## Coups nés de celui-ci, affichés juste après (vol de vie : soin du lanceur).
var coups_lies: Array[Coup] = []

func _init(
	p_cible: Entite,
	p_valeur: int,
	p_couleur: int,
	p_soin := false,
	p_critique := false,
	p_nature: Nature = Nature.PV,
	p_gain := false
):
	cible = p_cible
	valeur = p_valeur
	couleur = p_couleur
	soin = p_soin
	critique = p_critique
	nature = p_nature
	gain = p_gain


static func variation(
	p_cible: Entite,
	p_nature: Nature,
	p_variation: int
) -> Coup:
	return Coup.new(
		p_cible,
		absi(p_variation),
		0,
		false,
		false,
		p_nature,
		p_variation > 0
	)
