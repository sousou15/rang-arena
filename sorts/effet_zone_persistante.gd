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

@export_group("Kinnik")
## Durée en tours du lanceur (0 : durée en manches avec « duree »). La zone
## expire au début de ce tour du lanceur, après ses propres déclenchements.
@export_range(0, 20) var duree_lanceur := 0
@export var couleur := Color(0, 0, 0, 0)
@export_enum("Contour", "Spirale", "Ondes", "Soleil", "Piège") var motif := 0


func poser(
	etat: EtatCombat,
	lanceur: Entite,
	cellules: Array[Vector2i],
	centre := Vector2i(-1, -1)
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
	if duree_lanceur > 0:
		zone.round_expiration = 1 << 30
		zone.expire_lanceur = lanceur.tours_commences + duree_lanceur
	zone.centre = centre
	zone.couleur = couleur
	zone.motif = motif
	if centre.x >= 0:
		for cellule in cellules:
			zone.rayon = maxi(zone.rayon, etat.grille.distance(centre, cellule))

	zone.effets.assign(effets_associes)

	for cellule in cellules:
		if etat.grille.est_infranchissable(cellule):
			continue

		zone.cellules.append(cellule)

	if zone.cellules.is_empty():
		return

	zone.id = etat.nouvel_id_zone()
	etat.zones_persistantes.append(zone)


func case_valide(
	etat: EtatCombat,
	lanceur: Entite,
	cellule: Vector2i
) -> bool:
	if declencheurs == 0:
		return false

	# Un seul piège par case et par lanceur (les pièges d'une autre équipe,
	# invisibles, n'empêchent rien : aucune information ne fuit).
	if type == ZonePersistante.Type.PIEGE and etat != null:
		for zone in etat.zones_persistantes:
			if zone.lanceur == lanceur and zone.type == ZonePersistante.Type.PIEGE and cellule in zone.cellules:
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

	if duree_lanceur > 0:
		lignes.append("%s — %d tour(s) du lanceur" % [titre, duree_lanceur])
	else:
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
