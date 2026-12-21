class_name EffetGainPA
extends EffetVariationPoints

@export_range(0, 20, 1, "or_greater")
var nombre_pa := 2


func _init():
	filtre = Filtre.ALLIES


func appliquer(lanceur: Entite, cible: Entite) -> Coup:
	return appliquer_points(
		lanceur,
		cible,
		Coup.Nature.PA,
		maxi(0, nombre_pa)
	)

func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return infos_points(Coup.Nature.PA,nombre_pa)
