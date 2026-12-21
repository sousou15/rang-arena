class_name EffetVariationPoints
extends Effet


static func probabilite_retrait(
	lanceur: Entite,
	cible: Entite
) -> float:
	var entrave := lanceur.caracteristiques.entrave
	var tenacite := cible.caracteristiques.tenacite

	return clampf(
		100.0 + entrave - tenacite,
		5.0,
		100.0
	)


func calculer_retrait(
	lanceur: Entite,
	cible: Entite,
	_nature: Coup.Nature,
	quantite: int
) -> int:
	var chance := probabilite_retrait(lanceur, cible)
	var retrait := 0

	# Un tirage indépendant pour chaque point.
	for i in range(maxi(0, quantite)):
		if chance >= 100.0 or randf() * 100.0 < chance:
			retrait += 1

	return retrait


func appliquer_points(
	lanceur: Entite,
	cible: Entite,
	nature: Coup.Nature,
	variation: int
) -> Coup:
	if cible.pv <= 0 or variation == 0:
		return null

	var avant: int

	match nature:
		Coup.Nature.PA:
			avant = cible.pa
		Coup.Nature.PM:
			avant = cible.pm
		_:
			return null

	var variation_effective := variation
	var points_resistes := 0

	if variation < 0:
		# Ne tenter de retirer que les points disponibles.
		var tentatives := mini(
			absi(variation),
			maxi(0, avant)
		)
		var plafond := 6 if nature == Coup.Nature.PA else 3
		var maximum := cible.pa_max if nature == Coup.Nature.PA else cible.pm_max
		tentatives = mini(tentatives, maxi(0, plafond - (maximum - avant)))

		if tentatives == 0:
			return null

		var retrait := calculer_retrait(
			lanceur,
			cible,
			nature,
			tentatives
		)

		points_resistes = tentatives - retrait
		variation_effective = -retrait

	if variation_effective == 0 and points_resistes == 0:
		return null

	match nature:
		Coup.Nature.PA:
			cible.retrait_pa+=maxi(0,-variation_effective)
			cible.pa += variation_effective
		Coup.Nature.PM:
			cible.retrait_pm+=maxi(0,-variation_effective)
			cible.pm += variation_effective

	var coup := Coup.variation(
		cible,
		nature,
		variation_effective
	)

	coup.points_resistes = points_resistes

	return coup


func infos_points(
	nature: Coup.Nature,
	variation: int
) -> Dictionary:
	var unite := "PA" if nature == Coup.Nature.PA else "PM"

	var signe := "+" if variation >= 0 else "-"

	var detail := "Variation immédiate"

	if variation < 0:
		detail = "Retrait soumis à l'Entrave et à la Ténacité"

	return {
		"type": unite.to_lower(),
		"texte": "%s%d %s" % [
			signe,
			absi(variation),
			unite
		],
		"detail": detail
	}
