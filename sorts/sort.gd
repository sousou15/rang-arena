class_name Sort
extends Resource

enum Ciblage {
	TOUTES_CASES,
	CASE_LIBRE,
	CASE_OCCUPEE,
	ENNEMI,
	ALLIE,
	LANCEUR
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
