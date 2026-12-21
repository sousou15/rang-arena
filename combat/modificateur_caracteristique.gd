class_name ModificateurCaracteristique
extends RefCounted

var caracteristique: Caracteristiques.Type
var variation: int
var tours_restants: int


func _init(
	p_caracteristique: Caracteristiques.Type,
	p_variation: int,
	p_duree: int
):
	caracteristique = p_caracteristique
	variation = p_variation
	tours_restants = maxi(1, p_duree)
