class_name InfosSurvol
extends RefCounted
# Ce qui s'affiche quand la souris passe sur la grille :
# les infobulles au-dessus des têtes (PV, aperçu des dégâts)
# et la fiche tactique du combattant survolé.

var calque: CanvasLayer
var camera: Camera3D
var noeuds: Dictionary
var cadre_hud: CadreHud
var infobulles := {}
var fiche_tactique := FicheTactique.new()


func _init(
	p_calque: CanvasLayer,
	p_camera: Camera3D,
	p_noeuds: Dictionary,
	p_cadre_hud: CadreHud
):
	calque = p_calque
	camera = p_camera
	noeuds = p_noeuds
	cadre_hud = p_cadre_hud
	calque.add_child(fiche_tactique)


func afficher(
	etat: EtatCombat,
	cellule: Vector2i,
	sort_selectionne: Sort,
	tour_du_joueur: bool,
	definitions: Dictionary
) -> void:
	masquer()

	# Nettoyer les cadres des entités disparues.
	for entite in infobulles.keys():
		if not noeuds.has(entite):
			infobulles[entite].queue_free()
			infobulles.erase(entite)

	var apercus := {}

	if sort_selectionne != null and tour_du_joueur:
		apercus = etat.previsualiser_degats(
			sort_selectionne,
			cellule,
			Input.is_key_pressed(KEY_ALT)
		)

	# Conserver le survol habituel, même sans sort.
	var entite_survolee := etat.entite_sur(cellule)

	if entite_survolee != null:
		if not apercus.has(entite_survolee):
			apercus[entite_survolee] = {}

		# Afficher la fiche de caractéristiques.
		fiche_tactique.afficher(
			entite_survolee,
			definitions.get(entite_survolee),
			cadre_hud
		)

	# Afficher toutes les entités concernées.
	for entite in apercus:
		if not noeuds.has(entite):
			continue

		if not infobulles.has(entite):
			var nouveau := InfoSurvol.new()
			calque.add_child(nouveau)
			infobulles[entite] = nouveau

		var info: InfoSurvol = infobulles[entite]
		var vue: EntiteVue = noeuds[entite]

		var tete := (
			vue.global_position
			+ Vector3.UP * vue.hauteur()
		)

		info.afficher(
			entite,
			camera.unproject_position(tete),
			apercus[entite]
		)


func masquer() -> void:
	for info in infobulles.values():
		info.masquer()

	fiche_tactique.masquer()
