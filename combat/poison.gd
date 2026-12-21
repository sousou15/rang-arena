class_name Poison
extends RefCounted

enum Moment {
	DEBUT_TOUR,
	FIN_TOUR
}

var auteur: WeakRef
var nom := "Poison"
var degats_min := 10
var degats_max := 15
var couleur := 3
var tours_restants := 3
var moment: Moment = Moment.DEBUT_TOUR

# Caractéristiques offensives mémorisées à l'application.
var multiplicateur := 1.0
var bonus_aura := 0


func calculer_degats(
	jet: int,
	coefficient_densite: float = 1.0
) -> int:
	var degats_bruts := (
		jet * multiplicateur + bonus_aura
	)

	return maxi(
		0,
		roundi(degats_bruts * coefficient_densite)
	)


func nom_moment() -> String:
	match moment:
		Moment.DEBUT_TOUR:
			return "Début du tour"

		Moment.FIN_TOUR:
			return "Fin du tour"

	return ""
