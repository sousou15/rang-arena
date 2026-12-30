class_name ClassePersonnage
extends DefinitionCombattant

@export var teinte := Color("#a72c38")

@export var ordre := 100
@export var role := ""
@export var portrait_selection: Texture2D
@export var illustration: Texture2D
@export_group("Accueil")
@export var idle_classe := "idle_classe"
@export var vitesse_idle := 1.0
@export var taille_menu := 1.4
@export var position_menu := Vector3.ZERO
@export var rotation_menu := Vector3.ZERO
@export var cadrage := 3.4
@export var hauteur_camera := 1.18
@export var lumiere := Color("#ffeacb")
@export var rayon_ombre := 0.62
## Modèle 3D chargé à la demande (v0.8.3), à la place de `scene` : la fiche
## reste légère tant que le modèle n'est pas affiché.
@export_file("*.glb", "*.tscn", "*.scn") var chemin_scene := ""
## Îlot flottant des écrans Personnages et Création (v0.6.4). Sans scène,
## un îlot générique aux couleurs de la classe le remplace. Un Marker3D
## nommé « Emplacement » dans la scène indique où poser le personnage.
@export_group("Îlot")
@export var scene_ilot: PackedScene
@export var taille_ilot := 1.0
@export var position_ilot := Vector3.ZERO
@export var rotation_ilot := Vector3.ZERO
@export_group("Combat")
@export var classe_fx := ""
@export var taille_combat := 1.0
@export var position_combat := Vector3.ZERO
@export var rotation_combat := Vector3.ZERO
@export var idle_combat := "idle_combat"
@export var marche := "run"
@export var vitesse := 1.0
@export var lancer_defaut := "cast_one_hand"
@export var reaction := "hit"
@export var mort := "death"
@export var victoire := "victory"
@export var son_degats: AudioStream
@export var son_mort: AudioStream

## Scène du modèle : `scene` si elle est renseignée, sinon `chemin_scene`
## chargé seulement ici (v0.8.3), pour que lire une fiche de classe (nom,
## portrait, sorts) ne charge pas un modèle 3D de plus de 10 Mo.
var _scene_chargee: PackedScene

func scene_modele() -> PackedScene:
	if scene:
		return scene
	if _scene_chargee == null and not chemin_scene.is_empty() and ResourceLoader.exists(chemin_scene):
		_scene_chargee = load(chemin_scene) as PackedScene
	return _scene_chargee

func modele(menu: bool) -> Node3D:
	var source := scene_modele()
	if not source or not source.can_instantiate():
		return null
	var enfant := source.instantiate()
	if not enfant is Node3D:
		enfant.free()
		return null
	var pivot := Node3D.new()
	pivot.add_child(enfant)
	pivot.scale = Vector3.ONE * (taille_menu if menu else taille_combat)
	pivot.position = position_menu if menu else position_combat
	pivot.rotation_degrees = rotation_menu if menu else rotation_combat
	return pivot

## Îlot 3D de la classe, ou null si aucune scène valide n'est renseignée.
func ilot() -> Node3D:
	if not scene_ilot or not scene_ilot.can_instantiate():
		return null
	var enfant := scene_ilot.instantiate()
	if not enfant is Node3D:
		enfant.free()
		return null
	var pivot := Node3D.new()
	pivot.add_child(enfant)
	pivot.scale = Vector3.ONE * taille_ilot
	pivot.position = position_ilot
	pivot.rotation_degrees = rotation_ilot
	return pivot

func creer_vue() -> EntiteVue:
	var vue := EntiteVue.new()
	vue.anim_repos = idle_combat
	vue.anim_marche = marche
	vue.vitesse_marche = vitesse
	vue.anim_lancer = lancer_defaut
	vue.anim_degats = reaction
	vue.anim_mort = mort
	vue.anim_victoire = victoire
	vue.son_degats = son_degats
	vue.son_mort = son_mort
	var corps_3d := modele(false)
	if corps_3d:
		vue.add_child(corps_3d)
		vue.classe_fx = classe_fx
		if not classe_fx.is_empty():
			vue.duree_fondu = 0.09
		return vue
	vue.hauteur_manuelle = 1.65
	var corps := CapsuleMesh.new()
	corps.radius = 0.26
	corps.height = 1.04
	ajouter_piece(vue, corps, Vector3(0,0.65,0), teinte)
	var tete := SphereMesh.new()
	tete.radius = 0.30
	tete.height = 0.60
	ajouter_piece(vue, tete, Vector3(0,1.34,0), teinte.lightened(0.35))
	for x in [-0.19,0.19]:
		var botte := BoxMesh.new()
		botte.size = Vector3(0.29,0.26,0.39)
		ajouter_piece(vue, botte, Vector3(x,0.14,0.06), Color("#302237"))
	var ceinture := CylinderMesh.new()
	ceinture.top_radius = 0.27
	ceinture.bottom_radius = 0.27
	ceinture.height = 0.14
	ajouter_piece(vue,ceinture,Vector3(0,0.57,0),Color("#c48b51"))
	for x in [-0.11,0.11]:
		var oeil := SphereMesh.new()
		oeil.radius = 0.035
		oeil.height = 0.07
		ajouter_piece(vue,oeil,Vector3(x,1.38,0.28),Color("#261928"))
	return vue

func ajouter_piece(vue: Node3D, mesh: Mesh, pos: Vector3, couleur: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	if mesh is CapsuleMesh:
		mat.resource_name = "personnalisable"
	m.material_override = mat
	vue.add_child(m)
	m.position = pos
