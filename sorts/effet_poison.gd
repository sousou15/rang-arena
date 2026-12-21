class_name EffetPoison
extends Effet

@export var nom := "Poison"

@export var degats_min := 10
@export var degats_max := 15

@export_enum("Rouge", "Bleu", "Jaune", "Vert", "Mauve")
var couleur := 3

@export_range(1, 99)
var duree := 3

@export var moment: Poison.Moment = Poison.Moment.DEBUT_TOUR

@export var cumulable := true


func creer_poison(lanceur: Entite) -> Poison:
	var poison := Poison.new()

	poison.auteur = weakref(lanceur)
	poison.nom = nom
	poison.couleur = couleur
	poison.tours_restants = duree
	poison.moment = moment

	poison.degats_min = maxi(
		0, mini(degats_min, degats_max)
	)

	poison.degats_max = maxi(
		0, maxi(degats_min, degats_max)
	)

	var puissance := (
		lanceur.caracteristiques.puissance(couleur)
	)

	var intensite := lanceur.caracteristiques.intensite

	poison.multiplicateur = maxf(
		0.0,
		(100.0 + puissance + intensite) / 100.0
	)

	poison.bonus_aura = lanceur.bonus_degats(couleur)

	return poison


func appliquer(lanceur: Entite, cible: Entite) -> Coup:
	if cible.pv <= 0 or duree <= 0:
		return null

	var poison := creer_poison(lanceur)

	if not cumulable:
		for existant in cible.poisons.duplicate():
			if (
				existant.nom == poison.nom
				and existant.couleur == poison.couleur
			):
				cible.poisons.erase(existant)

	cible.poisons.append(poison)

	# Aucun dégât immédiat.
	return null


func infos_infobulle(lanceur: Entite) -> Dictionary:
	var poison := creer_poison(lanceur)

	var minimum := poison.calculer_degats(
		poison.degats_min
	)

	var maximum := poison.calculer_degats(
		poison.degats_max
	)

	return {
		"type": "poison",
		"couleur": couleur,
		"texte": "%d–%d dégâts / tour\n%d tour(s) — %s" % [
			minimum,
			maximum,
			duree,
			poison.nom_moment()
		],
		"detail": "%s — avant résistances, sans critique" % (
			"Cumulable" if cumulable
			else "Non cumulable"
		)
	}
