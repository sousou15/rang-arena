class_name EffetZonePersistante
extends Effet

@export var nom := ""

@export var type: ZonePersistante.Type = (
	ZonePersistante.Type.PIEGE
)

@export var visibilite: ZonePersistante.Visibilite = (
	ZonePersistante.Visibilite.AUTOMATIQUE
)

@export_range(1, 99)
var duree := 3

@export_flags(
	"Entrée:1",
	"Sortie:2",
	"Début du tour:4",
	"Fin du tour:8",
	"Sort reçu:16"
)
var declencheurs: int = 1

@export var cibles: ZonePersistante.Cibles = (
	ZonePersistante.Cibles.ZONE_ENTIERE
)

@export var effets_associes: Array[Effet] = []


func poser(
	etat: EtatCombat,
	lanceur: Entite,
	cellules: Array[Vector2i]
) -> void:
	if lanceur.pv <= 0:
		return

	var zone := ZonePersistante.new()

	zone.nom = nom
	zone.type = type
	zone.visibilite = visibilite
	zone.lanceur = lanceur
	zone.declencheurs = declencheurs
	zone.cibles = cibles
	zone.filtre = filtre

	zone.round_expiration = (
		etat.numero_tour + maxi(1, duree)
	)

	zone.effets.assign(effets_associes)

	for cellule in cellules:
		if etat.grille.est_infranchissable(cellule):
			continue

		zone.cellules.append(cellule)

	if zone.cellules.is_empty():
		return

	etat.zones_persistantes.append(zone)


func case_valide(
	_etat: EtatCombat,
	_lanceur: Entite,
	_cellule: Vector2i
) -> bool:
	if declencheurs == 0:
		return false

	if effets_associes.is_empty():
		return false

	for effet in effets_associes:
		if effet == null:
			return false

		# Pas de création récursive de zones.
		if effet is EffetZonePersistante:
			return false

		# La téléportation nécessite une destination
		# explicitement choisie.
		if effet is EffetDeplacement:
			if effet.type_deplacement in [
				EffetDeplacement.TypeDeplacement.TELEPORTATION,
				EffetDeplacement.TypeDeplacement.ECHANGE
			]:
				return false

	return true


func noms_declencheurs() -> String:
	var noms := PackedStringArray()

	if declencheurs & ZonePersistante.Declencheur.ENTREE:
		noms.append("Entrée")

	if declencheurs & ZonePersistante.Declencheur.SORTIE:
		noms.append("Sortie")

	if declencheurs & ZonePersistante.Declencheur.DEBUT_TOUR:
		noms.append("Début de tour")

	if declencheurs & ZonePersistante.Declencheur.FIN_TOUR:
		noms.append("Fin de tour")

	if declencheurs & ZonePersistante.Declencheur.SORT_RECU:
		noms.append("Sort reçu")

	return ", ".join(noms)


func infos_infobulle(lanceur: Entite) -> Dictionary:
	var type_zone := (
		"Piège" if type == ZonePersistante.Type.PIEGE
		else "Glyphe"
	)

	var titre := type_zone

	if not nom.is_empty():
		titre += " : " + nom

	var lignes := PackedStringArray()

	lignes.append("%s — %d round(s)" % [titre, duree])
	lignes.append(noms_declencheurs())

	for effet in effets_associes:
		if effet == null:
			continue

		if effet is EffetZonePersistante:
			continue

		var infos := effet.infos_infobulle(lanceur)

		lignes.append(
			str(infos.get("texte", "Effet"))
		)

	return {
		"type": "zone_persistante",
		"texte": "\n".join(lignes),
		"detail": (
			"Usage unique"
			if type == ZonePersistante.Type.PIEGE
			else "Déclenchements multiples"
		),
		"afficher_filtre": false
	}
