class_name AnimationsCombat
extends Node
# Tout ce qui bouge sur le plateau : la marche case par case,
# les déplacements forcés (poussée, attirance, téléportation),
# les animations de repos et le retrait des combattants morts.

const DUREE_PAR_CASE := 0.25

var grille: Grille
var noeuds: Dictionary
var socles: Socles
var plateau: Plateau
# true tant qu'une animation de déplacement est en cours
var en_mouvement := false
# entité -> true si le déplacement forcé est instantané (téléportation)
var deplacements_forces := {}


func preparer(
	p_grille: Grille,
	p_noeuds: Dictionary,
	p_socles: Socles,
	p_plateau: Plateau
) -> void:
	grille = p_grille
	noeuds = p_noeuds
	socles = p_socles
	plateau = p_plateau


# Pose le modèle directement sur la case de son entité, sans animation.
func placer(entite: Entite) -> void:
	if noeuds.has(entite):
		noeuds[entite].position = grille.cellule_vers_position(entite.cellule)


# Fait marcher le modèle d'une case vers la case voisine.
func animer_pas(entite: Entite, arrivee: Vector2i) -> void:
	var vue: EntiteVue = noeuds[entite]

	vue.jouer_marche()
	vue.regarder(arrivee - entite.cellule)

	var tween := create_tween()

	tween.tween_property(
		vue,
		"position",
		grille.cellule_vers_position(arrivee),
		DUREE_PAR_CASE
	)

	await tween.finished


# Branché sur le signal deplacement_force de l'EtatCombat.
func memoriser_deplacement_force(
	entite: Entite,
	_depart: Vector2i,
	_destination: Vector2i,
	instantane: bool
) -> void:
	deplacements_forces[entite] = instantane


func animer_deplacements_forces() -> void:
	var tween: Tween = null

	for entite in deplacements_forces:
		if not noeuds.has(entite):
			continue

		var vue: EntiteVue = noeuds[entite]
		var destination := grille.cellule_vers_position(entite.cellule)

		if deplacements_forces[entite]:
			vue.position = destination
			continue

		if vue.position.is_equal_approx(destination):
			continue

		if tween == null:
			tween = create_tween()
			tween.set_parallel(true)

		var distance := vue.position.distance_to(destination)
		var duree := clampf(distance * 0.12, 0.12, 0.5)

		tween.tween_property(
			vue, "position", destination, duree
		)

	deplacements_forces.clear()

	if tween != null:
		en_mouvement = true
		plateau.effacer()
		await tween.finished
		en_mouvement = false


# Supprime le modèle et le socle des entités qui ne sont plus au combat.
func retirer_morts(entites: Array[Entite]) -> void:
	for entite in noeuds.keys():
		if entite not in entites:
			var vue: EntiteVue = noeuds[entite]
			vue.jouer_action(vue.anim_mort,1.0)
			if vue.son_mort != null:
				var audio := AudioStreamPlayer3D.new()
				audio.stream = vue.son_mort
				vue.add_child(audio)
				audio.play()
			var delai := 0.6
			if vue.lecteur != null and vue.lecteur.has_animation(vue.anim_mort):
				delai = minf(6.0,vue.lecteur.get_animation(vue.anim_mort).length)
			else:
				var t := vue.create_tween()
				t.tween_property(vue,"scale",Vector3.ONE*0.05,delai)
			get_tree().create_timer(delai).timeout.connect(func(): if is_instance_valid(vue): vue.queue_free())
			noeuds.erase(entite)
			socles.retirer(entite)


# Animation de repos de chacun (normale, ou spéciale sous un état).
func actualiser_repos() -> void:
	if en_mouvement:
		return
	for entite in noeuds:
		noeuds[entite].jouer_repos(entite.etats)
