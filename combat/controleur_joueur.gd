class_name ControleurJoueur
extends Node
# Ce que fait le joueur local : clavier, clics, sort sélectionné,
# et la couleur des cases au survol (portée, zone, chemin).
# Ce qui est coloré et ce que le clic accepte viennent des mêmes listes.

var scene: SceneCombat
var etat: EtatCombat
var joueur_local: Entite
var camera: Camera3D
var grille: Grille
var plateau: Plateau
var animations: AnimationsCombat
var infos_survol: InfosSurvol

var sort_selectionne: Sort = null
var accessibles: Array[Vector2i] = []
var portee: Array[Vector2i] = []
var portee_sans_vue: Array[Vector2i] = []
var cache_previsualisations := {}
var derniere_case_survolee := Vector2i(-1, -1)
var dernier_alt_survol := false


func preparer(p_scene: SceneCombat) -> void:
	scene = p_scene
	etat = scene.etat
	joueur_local = scene.joueur_local
	camera = scene.camera
	grille = scene.grille
	plateau = scene.plateau
	animations = scene.animations
	infos_survol = scene.infos_survol


func _unhandled_input(event):
	if scene is SceneCombatMMO and scene.outils and scene.outils.fenetre:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if animations.en_mouvement or etat == null:
		return

	# PHASE DE PLACEMENT
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		if (
			event is InputEventKey
			and event.pressed
			and not event.echo
		):
			if event.keycode == Preferences.options.touches[10]:
				scene._on_fin_de_tour()

		elif (
			event is InputEventMouseButton
			and event.pressed
		):
			if event.button_index == MOUSE_BUTTON_LEFT:
				placer_joueur(
					clic_vers_cellule(event.position)
				)

		return

	# PHASE DE COMBAT
	if not scene.tour_du_joueur():
		return

	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
	):
		if event.keycode == Preferences.options.touches[10]:
			scene._on_fin_de_tour()

		elif Preferences.options.touches.slice(0,10).has(event.keycode):
			var index:int=Preferences.options.touches.find(event.keycode)
			if index < joueur_local.sorts.size():
				selectionner_sort(
					joueur_local.sorts[index]
				)

		elif event.keycode == Preferences.options.touches[11]:
			annuler_sort()

	elif (
		event is InputEventMouseButton
		and event.pressed
	):
		if event.button_index == MOUSE_BUTTON_RIGHT:
			annuler_sort()

		elif event.button_index == MOUSE_BUTTON_LEFT:
			clic_gauche(
				clic_vers_cellule(event.position)
			)


# Branché sur le signal sort_clique de la barre de sorts.
func sort_clique(sort: Sort):
	if animations.en_mouvement or not scene.tour_du_joueur():
		return
	selectionner_sort(sort)


func clic_gauche(cellule: Vector2i):
	if sort_selectionne != null:
		if cellule in portee:
			if etat.ciblage_valide(
				sort_selectionne,
				etat.entite_active(),
				cellule
			):
				lancer_sort(cellule)

		elif cellule not in portee_sans_vue:
			annuler_sort()

	elif cellule in accessibles:
		scene.deplacer_entite_active(cellule)


func selectionner_sort(sort: Sort):
	if not etat.peut_lancer(etat.entite_active(), sort):
		return
	sort_selectionne = sort
	scene.rafraichir()


func annuler_sort():
	sort_selectionne = null
	scene.rafraichir()


func lancer_sort(cellule: Vector2i):
	if not etat.lancer_sort(
		sort_selectionne,
		cellule
	):
		return

	sort_selectionne = null

	await scene.actualiser_apres_action()

	if (
		not etat.combat_termine()
		and not scene.tour_du_joueur()
	):
		await scene.jouer_tours_ia()


func placer_joueur(cellule: Vector2i) -> void:
	if not etat.placer_entite(joueur_local, cellule):
		return

	animations.placer(joueur_local)

	scene.rafraichir()


# Recalcule les cases de déplacement ou de portée du joueur
# (appelé à chaque rafraîchissement).
func calculer_cases() -> void:
	cache_previsualisations.clear()
	accessibles.clear()
	portee.clear()
	portee_sans_vue.clear()

	if not scene.tour_du_joueur():
		return

	if sort_selectionne != null:
		for cellule in etat.cellules_a_portee(
			sort_selectionne
		):
			if etat.a_ligne_de_vue(
				sort_selectionne,
				cellule
			):
				portee.append(cellule)
			else:
				portee_sans_vue.append(cellule)

	else:
		accessibles = etat.accessibles()


func actualiser_survol(force: bool = false) -> void:
	if etat.phase == EtatCombat.Phase.TERMINE:
		infos_survol.masquer()
		plateau.effacer()
		return

	if animations.en_mouvement:
		infos_survol.masquer()
		return

	var cellule := Vector2i(-1, -1)

	var souris := get_viewport().get_mouse_position()

	if (
		get_viewport().gui_get_hovered_control() == null
		and get_viewport().get_visible_rect().has_point(souris)
	):
		cellule = clic_vers_cellule(souris)

	var alt := Input.is_key_pressed(KEY_ALT)

	if (
		not force
		and cellule == derniere_case_survolee
		and alt == dernier_alt_survol
	):
		return

	derniere_case_survolee = cellule
	dernier_alt_survol = alt

	infos_survol.afficher(
		etat,
		cellule,
		sort_selectionne,
		scene.tour_du_joueur(),
		scene.definitions_participants
	)
	afficher_dalles(cellule)


func afficher_dalles(survol: Vector2i):
	plateau.effacer()

	if etat.phase == EtatCombat.Phase.TERMINE:
		return

	if animations.en_mouvement:
		return
	# Cases de placement avant combat.
	if etat.phase == EtatCombat.Phase.PLACEMENT:
		for cellule in etat.cases_placement_equipe(0):
			plateau.marquer(cellule, Plateau.Marque.PORTEE)

		for cellule in etat.cases_placement_equipe(1):
			plateau.marquer(cellule, Plateau.Marque.ZONE)

		return
	# Portée et zone du sort sélectionné.
	if sort_selectionne != null:
		for cellule in portee:
			plateau.marquer(cellule, Plateau.Marque.PORTEE)

		for cellule in portee_sans_vue:
			plateau.marquer(cellule, Plateau.Marque.SANS_VUE)

		if survol in portee:
			if etat.ciblage_valide(
				sort_selectionne,
				etat.entite_active(),
				survol
			):
				var zone := etat.cellules_zone(
					sort_selectionne,
					etat.entite_active().cellule,
					survol
				)

				for cellule in zone:
					plateau.marquer(cellule, Plateau.Marque.ZONE)

		return

	# Déplacements de l'entité survolée.
	var entite_survolee := etat.entite_sur(survol)

	if entite_survolee != null:
		afficher_previsualisation_deplacements(
			entite_survolee
		)
		return

	if not scene.tour_du_joueur():
		return

	var entite := etat.entite_active()

	afficher_previsualisation_deplacements(entite)

	# Chemin vers la case libre survolée.
	if survol in accessibles:
		var chemin := etat.chemin_deplacement(
			entite,
			survol
		)

		for cellule in chemin.slice(1):
			plateau.marquer(cellule, Plateau.Marque.CHEMIN)


func afficher_previsualisation_deplacements(entite: Entite) -> void:
	if not cache_previsualisations.has(entite):
		cache_previsualisations[entite] = (
			etat.previsualiser_deplacements(entite)
		)

	var previsualisation: Dictionary = cache_previsualisations[entite]

	for cellule in previsualisation:
		match previsualisation[cellule]:
			EtatCombat.TypeCaseDeplacement.NORMALE:
				plateau.marquer(cellule, Plateau.Marque.ACCESSIBLE)

			EtatCombat.TypeCaseDeplacement.AVEC_EMPRISE:
				plateau.marquer(cellule, Plateau.Marque.EMPRISE)

			EtatCombat.TypeCaseDeplacement.BLOQUEE_EMPRISE:
				plateau.marquer(cellule, Plateau.Marque.EMPRISE_BLOQUEE)


func clic_vers_cellule(pos_ecran: Vector2) -> Vector2i:
	var origine := camera.project_ray_origin(pos_ecran)
	var direction := camera.project_ray_normal(pos_ecran)
	var sol := Plane(Vector3.UP, 0)
	var point = sol.intersects_ray(origine, direction)
	if point == null:
		return Vector2i(-1, -1)
	return grille.position_vers_cellule(point)
