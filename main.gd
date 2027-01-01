class_name SceneCombat
extends Node3D

const DUREE_TOUR := 60.0


@export_range(1.0, 120.0, 1.0) var duree_placement := 30.0

@onready var camera: Camera3D = $Camera3D
@onready var bouton_fin_tour: BoutonFinTour = $CanvasLayer/BoutonFinTour
@onready var hud: Hud = $CanvasLayer/Hud
@onready var barre_sorts: BarreSorts = $CanvasLayer/BarreSorts
@onready var timeline: Timeline = $CanvasLayer/Timeline
@onready var compteur_tours: Label = $CanvasLayer/CompteurTours
@onready var cadre_hud: CadreHud = $CanvasLayer/CadreHud

var carte: Carte
var grille: Grille
var joueur_local: Entite
var etat: EtatCombat

var sorts_joueur: Array[Sort] = []
var noeuds := {}
var socles := Socles.new()
var portraits := {}
var definitions_participants: Dictionary = {}
var resultats_combat: CanvasLayer
var infos_survol: InfosSurvol
var decor := Decor.new()
var zoom_camera := ZoomCamera.new()


var animations := AnimationsCombat.new()
var controleur := ControleurJoueur.new()
var temps_restant := DUREE_TOUR
var plateau := Plateau.new()

var affichage_coups: AffichageCoups
var vue_zones := ZonesPersistantesVue.new()
var temps_placement := 30.0
var debut_combat_ms := -1
var fin_combat_ms := -1
var marqueurs_prets := MarqueursPrets.new()


func _ready():
	if not initialiser_combat():
		set_process(false)
		set_process_unhandled_input(false)
		return
	# Grand Théâtre : fond redressé et reliefs dans leur propre branche ; les
	# dalles du plateau ne gardent que les marques tactiques (decor_naturel).
	if DecorTheatre.pour(carte):
		decor = DecorTheatre.new()
	add_child(decor)
	decor.preparer(camera)
	add_child(zoom_camera)
	zoom_camera.preparer(camera, decor)
	plateau.construire(grille, decor is DecorTheatre)
	if decor is DecorTheatre:
		(decor as DecorTheatre).construire(grille)
	add_child(plateau)
	add_child(socles)
	add_child(animations)
	animations.preparer(grille, noeuds, socles, plateau)
	for entite in noeuds:
		var vue: EntiteVue = noeuds[entite]
		animations.placer(entite)
		add_child(vue, true)
		socles.ajouter(entite)
	affichage_coups = AffichageCoups.new(camera, noeuds)
	$CanvasLayer.add_child(affichage_coups)
	etat.coups_infliges.connect(affichage_coups.afficher)
	etat.deplacement_force.connect(animations.memoriser_deplacement_force)
	bouton_fin_tour.fin_demandee.connect(_on_fin_de_tour)
	compteur_tours.add_theme_font_size_override("font_size", 20)
	compteur_tours.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16
	)
	compteur_tours.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	barre_sorts.afficher_sorts(sorts_joueur)
	barre_sorts.sort_clique.connect(controleur.sort_clique)
	cadre_hud.ranger([bouton_fin_tour, hud, barre_sorts])
	barre_sorts.initialiser_infobulle($CanvasLayer)
	timeline.initialiser_infobulle($CanvasLayer)
	vue_zones.plateau = plateau
	add_child(vue_zones)
	$CanvasLayer.add_child(marqueurs_prets)
	infos_survol = InfosSurvol.new($CanvasLayer, camera, noeuds, cadre_hud)
	add_child(controleur)
	controleur.preparer(self)
	# Tous les combattants contrôlés par une IA sont prêts.
	for entite in etat.entites:
		if entite.ia != null:
			etat.definir_pret(entite, true)

	rafraichir()


func tour_du_joueur() -> bool:
	if etat == null:
		return false

	if etat.phase != EtatCombat.Phase.COMBAT:
		return false

	if etat.combat_termine():
		return false

	return etat.entite_active() == joueur_local


func deplacer_entite_active(_destination: Vector2i) -> void:
	pass
func _on_fin_de_tour() -> void:
	pass
func jouer_tours_ia() -> void:
	pass
func actualiser_apres_action() -> void:
	pass

func rafraichir():
	vue_zones.actualiser(
		etat,
		joueur_local.equipe
	)

	hud.afficher(joueur_local)

	timeline.infobulle.equipe_locale=joueur_local.equipe
	timeline.infobulle.definitions=definitions_participants
	timeline.afficher(
		etat.ordre_de_jeu(),
		portraits
	)

	barre_sorts.mettre_a_jour(
		etat,
		joueur_local,
		controleur.sort_selectionne
	)

	match etat.phase:
		EtatCombat.Phase.PLACEMENT:
			compteur_tours.text = (
				"Placement — %d/%d prêts" % [
					etat.nombre_prets(),
					etat.entites.size()
				]
			)

		EtatCombat.Phase.COMBAT:
			compteur_tours.text = (
				"Tour %d" % etat.numero_tour
			)

		EtatCombat.Phase.TERMINE:
			compteur_tours.text = "Combat terminé"

	socles.actualiser_couleurs(etat)

	controleur.calculer_cases()

	animations.actualiser_repos()
	controleur.actualiser_survol(true)

	if etat.phase == EtatCombat.Phase.TERMINE:
		afficher_resultats_combat()


func initialiser_combat() -> bool:
	return false
func demarrer_combat(_forcer: bool = false) -> void:
	pass
func afficher_resultats_combat() -> void:
	pass
func terminer_combat() -> void:
	pass
