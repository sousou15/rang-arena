class_name Sort
extends Resource

enum Ciblage {
	TOUTES_CASES,
	CASE_LIBRE,
	CASE_OCCUPEE,
	ENNEMI,
	ALLIE,
	LANCEUR,
	# Un allié autre que le lanceur (Contre-jour).
	ALLIE_AUTRE
}

@export var nom := ""
@export var identifiant := ""
@export_group("Présentation")
@export var animation_lanceur := ""
@export var animation_cible := ""
@export var son_lancement: AudioStream
@export var son_impact: AudioStream
@export var effet_lancement: PackedScene
@export var projectile: PackedScene
@export var effet_impact: PackedScene
@export var duree_visuelle := 0.35
@export_group("Règles")
@export_multiline var description := ""
@export var icone: Texture2D
@export var cout_pa := 3
@export var portee_min := 1
@export var portee_max := 1
@export var portee_flexible := false

@export var rayon_zone := 0
@export var zone_effet: ZoneEffet

@export var lancers_par_tour := 0
@export var relance := 0
## Identifiant d'un sort du même lanceur qui doit avoir été lancé pendant ce
## tour (Dernière prise après Flemme). Vide : aucune condition. La donnée vient
## de lancers_ce_tour : propre au lanceur, vidée à la fin de son tour et déjà
## transmise dans les instantanés (reconnexion comprise).
@export var apres_sort := ""
@export var ligne_de_vue := true
@export var lancer_en_ligne := false
@export var ciblage := Ciblage.TOUTES_CASES
@export var effets: Array[Effet] = []


func zone_effective() -> ZoneEffet:
	if zone_effet != null:
		return zone_effet

	# Compatibilité avec les anciens sorts.
	var zone := ZoneEffet.new()

	zone.forme = ZoneEffet.Forme.LOSANGE
	zone.rayon_max = rayon_zone

	return zone


## Vrai si la condition « après un sort ce tour » est remplie (ou absente).
func condition_remplie(lanceur: Entite) -> bool:
	if apres_sort.is_empty():
		return true
	for deja in lanceur.lancers_ce_tour:
		if deja is Sort and deja.identifiant == apres_sort and int(lanceur.lancers_ce_tour[deja]) > 0:
			return true
	return false
