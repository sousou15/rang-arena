class_name EffetEtat
extends Effet

@export var nom := ""
@export var duree := 3
@export_enum("Tous:-1", "Rouge:0", "Bleu:1", "Jaune:2", "Vert:3", "Mauve:4") var couleur := 0
@export var bonus_degats := 10


func appliquer(_lanceur: Entite, cible: Entite) -> Coup:
	for existant in cible.etats.duplicate():
		if existant.nom == nom:
			cible.etats.erase(existant)
	cible.etats.append(Etat.new(nom, duree, couleur, bonus_degats))
	return null


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	var signe := "+" if bonus_degats >= 0 else "-"

	return {
		"type": "etat",
		"couleur": couleur,
		"texte": "%s : %s%d dégâts %s" % [
			nom,
			signe,
			absi(bonus_degats),
			"de base" if couleur == -1 else NOMS_COULEURS[couleur]
		],
		"detail": "Durée : %d tour(s)" % duree
	}
