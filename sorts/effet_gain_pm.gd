class_name EffetGainPM
extends EffetVariationPoints

@export_range(0, 20, 1, "or_greater")
var nombre_pm := 2


func _init():
	filtre = Filtre.ALLIES


func appliquer(lanceur: Entite, cible: Entite) -> Coup:
	return appliquer_points(
		lanceur,
		cible,
		Coup.Nature.PM,
		maxi(0, nombre_pm)
	)

func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return infos_points(Coup.Nature.PM,nombre_pm)
