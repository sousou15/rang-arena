class_name EffetCaracteristique
extends Effet

@export var caracteristique: Caracteristiques.Type = (
	Caracteristiques.Type.INTENSITE
)

@export var variation := 10

@export_range(1, 20, 1, "or_greater")
var duree := 2


func appliquer(_lanceur: Entite, cible: Entite) -> Coup:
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
