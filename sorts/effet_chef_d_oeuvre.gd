class_name EffetChefDOeuvre
extends Effet
## Chef-d'œuvre (Kinnik) : active immédiatement tous les glyphes actifs du
## lanceur (voir EtatCombat.activer_glyphes). Sans glyphe à lui, la case est
## invalide : le lancer est refusé avant toute dépense. Les glyphes d'un autre
## Kinnik et les pièges ne sont jamais activés.


func _init():
	filtre = Filtre.TOUS


static func a_des_glyphes(etat: EtatCombat, lanceur: Entite) -> bool:
	for zone in etat.zones_persistantes:
		if zone.lanceur == lanceur and zone.type == ZonePersistante.Type.GLYPHE:
			return true
	return false


func appliquer_sur_case(etat: EtatCombat, lanceur: Entite, _cellule: Vector2i) -> void:
	etat.activer_glyphes(lanceur)


func case_valide(etat: EtatCombat, lanceur: Entite, cellule: Vector2i) -> bool:
	return cellule == lanceur.cellule and a_des_glyphes(etat, lanceur)


func infos_infobulle(_lanceur: Entite) -> Dictionary:
	return {
		"type": "zone_persistante",
		"texte": "Active tout de suite tous tes glyphes",
		"afficher_filtre": false,
		"detail": "Une fois par glyphe et par occupant ; ne consomme ni ne prolonge rien ; pas les pièges"
	}
