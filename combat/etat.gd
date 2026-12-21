class_name Etat
extends RefCounted

var nom: String
var tours_restants: int
var couleur: int
var bonus_degats: int


func _init(p_nom: String, p_duree: int, p_couleur: int, p_bonus: int):
	nom = p_nom
	tours_restants = p_duree
	couleur = p_couleur
	bonus_degats = p_bonus
