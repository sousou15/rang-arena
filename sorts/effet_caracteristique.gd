class_name EffetCaracteristique
extends Effet

@export var caracteristique: Caracteristiques.Type = (
	Caracteristiques.Type.INTENSITE
)

@export var variation := 10

@export_range(1, 20, 1, "or_greater")
var duree := 2

## L'effet va au lanceur, une fois par lancer, quelle que soit la cible du sort.
@export var sur_lanceur := false
## Charges actives au plus (0 : sans limite). Au-delà, la plus ancienne part.
@export_range(0, 10) var cumul_max := 0


func appliquer(_lanceur: Entite, cible: Entite) -> Coup:
	if sur_lanceur:
		return null # voir appliquer_sur_case

	print("Cible : ", cible.nom)
	print("Caractéristique : ", Caracteristiques.nom_caracteristique(caracteristique))
	print("Avant : ", cible.caracteristiques.valeur(caracteristique))

	var applique := cible.ajouter_modificateur(
		caracteristique,
		variation,
		duree
	)

	print("Modificateur appliqué : ", applique)
	print("Après : ", cible.caracteristiques.valeur(caracteristique))

	return null


func appliquer_sur_case(_etat: EtatCombat, lanceur: Entite, _cellule: Vector2i) -> void:
	if not sur_lanceur or lanceur.pv <= 0:
		return
	if cumul_max > 0:
		var charges := charges_de(lanceur)
		if charges.size() >= cumul_max:
			var ancienne: ModificateurCaracteristique = charges[0]
			for m in charges:
				if m.tours_restants < ancienne.tours_restants:
					ancienne = m
			lanceur.modificateurs_caracteristiques.erase(ancienne)
	lanceur.ajouter_modificateur(caracteristique, variation, duree)


## Charges de cet effet encore actives sur une entité.
func charges_de(entite: Entite) -> Array:
	return entite.modificateurs_caracteristiques.filter(func(m):
		return m.caracteristique == caracteristique and m.variation == variation)


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	var signe := "+" if variation >= 0 else "-"

	var nom := Caracteristiques.nom_caracteristique(
		caracteristique
	)

	var unite := ""

	if caracteristique in [
		Caracteristiques.Type.CRITIQUE,
		Caracteristiques.Type.AMPLIFICATION
	]:
		unite = " %"

	var infos := {
		"type": "neutre",
		"texte": "%s%d%s %s (%d tour(s))" % [
			signe,
			absi(variation),
			unite,
			nom,
			duree
		],
		"detail": "Modification temporaire cumulable"
	}

	if sur_lanceur:
		infos["texte"] = "Sur soi : " + infos["texte"]
		infos["afficher_filtre"] = false
		if cumul_max > 0:
			infos["detail"] = "%d charges au plus, la plus ancienne est remplacée" % cumul_max

	match caracteristique:
		Caracteristiques.Type.ROUGE, \
		Caracteristiques.Type.DENSITE_ROUGE:
			infos["type"] = "etat"
			infos["couleur"] = 0

		Caracteristiques.Type.BLEU, \
		Caracteristiques.Type.DENSITE_BLEU:
			infos["type"] = "etat"
			infos["couleur"] = 1

		Caracteristiques.Type.JAUNE, \
		Caracteristiques.Type.DENSITE_JAUNE:
			infos["type"] = "etat"
			infos["couleur"] = 2

		Caracteristiques.Type.VERT, \
		Caracteristiques.Type.DENSITE_VERT:
			infos["type"] = "etat"
			infos["couleur"] = 3

		Caracteristiques.Type.MAUVE, \
		Caracteristiques.Type.DENSITE_MAUVE:
			infos["type"] = "etat"
			infos["couleur"] = 4

		Caracteristiques.Type.BONUS_PA:
			infos["type"] = "pa"

		Caracteristiques.Type.BONUS_PM:
			infos["type"] = "pm"

	return infos
