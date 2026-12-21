class_name Bouclier
extends RefCounted

var points: int
var tours_restants: int


func _init(p_points: int, p_duree: int):
	points = maxi(0, p_points)
	tours_restants = maxi(1, p_duree)
