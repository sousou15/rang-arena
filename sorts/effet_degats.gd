class_name EffetDegats
extends Effet

@export var degats_min := 12
@export var degats_max := 15
@export var bonus_sous_moitie := 0
@export_range(0,100) var vol_vie := 0
@export_enum("Rouge", "Bleu", "Jaune", "Vert", "Mauve") var couleur := 0


static func multiplicateur_densite(densite: int) -> float:
	if densite >= 0:
		return 100.0 / (100.0 + densite)

	return 2.0 - 100.0 / (100.0 + absf(densite))


func calculer_degats(
	lanceur: Entite,
	cible: Entite,
	jet: int,
	critique: bool = false
) -> int:
	# Invocation : dégâts fixes stricts, le jet plus son bonus fixe. Ni stats,
	# ni critique, ni renfort, ni résistance de la cible.
	if lanceur.invocateur != null:
		return maxi(0, jet + lanceur.bonus_fixe)

	var puissance := lanceur.caracteristiques.puissance(couleur)
	var intensite := lanceur.caracteristiques.intensite
	var densite := 0

	if cible != null:
		densite = cible.caracteristiques.densite(couleur)

	var bonus_aura := lanceur.bonus_degats(couleur)

	var multiplicateur := maxf(
		0.0, (100.0 + puissance + intensite) / 100.0
	)

	var base_bonus := bonus_sous_moitie if lanceur.pv * 2 < lanceur.pv_max else 0
	var degats_bruts := (jet + bonus_aura + base_bonus) * multiplicateur

	var degats := (
		degats_bruts * multiplicateur_densite(densite)
	)

	if critique:
		var amplification := lanceur.caracteristiques.amplification
		degats *= 1.0 + maxf(0.0, amplification) / 100.0

	return maxi(0, roundi(degats))


func infos_infobulle(lanceur: Entite) -> Dictionary:
	var minimum := calculer_degats(
		lanceur, null, degats_min
	)

	var maximum := calculer_degats(
		lanceur, null, degats_max
	)

	var critique_min := calculer_degats(
		lanceur, null, degats_min, true
	)

	var critique_max := calculer_degats(
		lanceur, null, degats_max, true
	)

	var infos := {
		"type": "degats",
		"couleur": couleur,
		"texte": "%d à %d dégâts" % [
			minimum,
			maximum
		],
		"detail": "Base : %d–%d | Critique : %d–%d" % [
			degats_min,
			degats_max,
			critique_min,
			critique_max
		]
	}
	if vol_vie > 0:
		infos["vol_vie"] = {
			"pourcentage": vol_vie,
			"minimum": soin_vol_vie(minimum),
			"maximum": soin_vol_vie(maximum),
			"critique_min": soin_vol_vie(critique_min),
			"critique_max": soin_vol_vie(critique_max),
		}
	return infos


func appliquer(lanceur: Entite, cible: Entite) -> Coup:
	var jet := randi_range(degats_min, degats_max)

	var chance := clampi(
		lanceur.caracteristiques.critique, 0, 100
	)

	var critique := randi_range(1, 100) <= chance and lanceur.invocateur == null

	var degats := calculer_degats(
		lanceur, cible, jet, critique
	)

	var absorbes := cible.recevoir_degats(degats,lanceur)

	var coup := Coup.new(
		cible,
		degats - absorbes,
		couleur,
		false,
		critique
	)

	coup.bouclier_absorbe = absorbes
	if vol_vie > 0:
		var avant := lanceur.pv
		lanceur.pv = mini(lanceur.pv_max, lanceur.pv + soin_vol_vie(degats - absorbes))

		lanceur.bilan[1]+=lanceur.pv-avant
		# Chiffre vert sur le lanceur et ligne « +N PV » dans le journal.
		if lanceur.pv > avant:
			coup.coups_lies.append(Coup.new(lanceur, lanceur.pv - avant, EffetSoin.COULEUR_SOIN, true))
	return coup


## PV rendus au lanceur pour des dégâts passés après le bouclier (règle du
## vol de vie, avant le plafond des PV max du lanceur).
func soin_vol_vie(degats_passes: int) -> int:
	return roundi(float(maxi(0, degats_passes)) * vol_vie / 100.0)
