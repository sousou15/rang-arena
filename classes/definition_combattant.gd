class_name DefinitionCombattant
extends Resource

const SCRIPT_VUE := preload("res://vue/entite_vue.gd")

@export var nom := ""
@export var pv := 50
@export var pa := 8
@export var pm := 4
@export var portrait: Texture2D
@export var scene: PackedScene
@export var sorts: Array[Sort] = []
@export var caracteristiques: Caracteristiques = Caracteristiques.new()
## Cible préférée de l'IA quand cette fiche est une invocation : "" (la plus
## proche) ou "fragile" (l'ennemi accessible qui a le moins de PV).
@export var ia_cible := ""


func creer_entite(
	cellule: Vector2i,
	equipe: int
) -> Entite:
	var entite := Entite.new(
		nom,
		pv,
		pa,
		pm,
		cellule,
		equipe,
		caracteristiques
	)

	# Un tableau de sorts propre à chaque instance.
	# Les Resources de définition des sorts restent partagées.
	entite.sorts.assign(sorts)

	return entite


func creer_vue() -> EntiteVue:
	if scene == null or not scene.can_instantiate():
		return null

	var noeud := scene.instantiate()

	if not (noeud is Node3D):
		noeud.free()
		return null

	# Les scènes de modèles sans script utilisent la vue standard.
	# Une scène possédant déjà EntiteVue conserve ses réglages d'animation.
	if noeud.get_script() == null:
		noeud.set_script(SCRIPT_VUE)

	var vue := noeud as EntiteVue

	if vue == null:
		noeud.free()
		return null

	return vue
