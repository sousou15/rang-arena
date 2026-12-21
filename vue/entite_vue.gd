class_name EntiteVue
extends Node3D
# Tout ce qui est visuel pour une entité : animations, orientation, hauteur.
# À mettre sur la racine de chaque scène de personnage / mob.
# Les réglages se font dans l'Inspecteur de chaque scène (valeurs par défaut = Flambeur).

@export var anim_repos := "Idle_3"
@export var anim_marche := "Walking"
# Vitesse de lecture de la marche (1.0 = normale). Walking dure 1,03 s par cycle,
# alors qu'on traverse 4 cases/s : ~3 pour que les pas collent.
@export var vitesse_marche := 3.0
# Nom d'un état actif -> animation de repos à utiliser tant qu'il dure.
@export var repos_par_etat: Dictionary[String, String] = {"Aura de Sang": "Idle_8"}
# Hauteur en mètres (réelle, échelle comprise). 0 = calculée automatiquement
# d'après le modèle. À renseigner seulement si le calcul auto est faux.
@export var hauteur_manuelle := 0.0
# Si le modèle regarde du mauvais côté, mettre 180 (ou 90 / -90).
@export var decalage_rotation := 0.0
@export var duree_fondu := 0.2

@export var anim_lancer := "Cast"
@export var anim_degats := "Hit"
@export var anim_mort := "Death"
@export var anim_victoire := "Victory"
@export var son_degats: AudioStream
@export var son_mort: AudioStream
var action_jusqua := 0
var lecteur: AnimationPlayer


func _ready():
	for player in find_children("*","AnimationPlayer",true,false):
		lecteur = player
		if lecteur.has_animation(anim_repos):
			break
	var aucun: Array[Etat] = []
	jouer_repos(aucun)
	# Temporaire : pour vérifier la hauteur calculée (à retirer quand c'est bon)
	pass


# Hauteur réelle de l'entité, du sol au sommet de la tête (en mètres).
func hauteur() -> float:
	if hauteur_manuelle > 0.0:
		return hauteur_manuelle
	var haut := 0.0
	for noeud in find_children("*", "MeshInstance3D", true, false):
		var maillage := noeud as MeshInstance3D
		var relatif := global_transform.affine_inverse() * maillage.global_transform
		var boite := relatif * maillage.get_aabb()
		haut = maxf(haut, boite.end.y)
	return haut * global_transform.basis.get_scale().y


func jouer_marche():
	_jouer(anim_marche, vitesse_marche)


func jouer_repos(etats: Array[Etat]):
	if Time.get_ticks_msec() < action_jusqua:
		return
	var clip := anim_repos
	for etat: Etat in etats:
		if repos_par_etat.has(etat.nom):
			clip = repos_par_etat[etat.nom]
			break
	_jouer(clip, 1.0)


# direction : pas sur la grille, ex. Vector2i(1, 0) = vers +X, Vector2i(0, -1) = vers -Z
func regarder(direction: Vector2i):
	if direction == Vector2i.ZERO:
		return
	rotation.y = atan2(float(direction.x), float(direction.y)) + deg_to_rad(decalage_rotation)


func _jouer(clip: String, vitesse: float):
	if lecteur == null or not lecteur.has_animation(clip):
		return
	if clip == anim_repos or clip == anim_marche:
		lecteur.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if lecteur.is_playing() and lecteur.current_animation == clip and clip in [anim_repos,anim_marche]:
		return
	lecteur.play(clip, duree_fondu, vitesse)

func lancer_sort(clip: String, duree: float) -> void:
	jouer_action(clip if lecteur and lecteur.has_animation(clip) else anim_lancer,duree)

func jouer_action(clip: String,duree: float) -> void:
	action_jusqua = Time.get_ticks_msec() + int(duree * 1000)
	if lecteur != null and lecteur.has_animation(clip):
		_jouer(clip,1.0)
	elif clip != anim_mort and clip != anim_victoire:
		var t := create_tween()
		var base := scale
		t.tween_property(self,"scale",base*1.12,0.10)
		t.tween_property(self,"scale",base,0.15)

func teinter(couleur: Color) -> void:
	if couleur == Color.WHITE:
		return
	for n in find_children("*","MeshInstance3D",true,false):
		var m := n as MeshInstance3D
		if m.material_override is StandardMaterial3D and m.material_override.resource_name == "personnalisable":
			var mat := m.material_override.duplicate() as StandardMaterial3D
			mat.albedo_color = couleur
			m.material_override = mat
		for i in m.get_surface_override_material_count():
			var base := m.get_active_material(i)
			if base is StandardMaterial3D and base.resource_name == "personnalisable":
				var mat := base.duplicate() as StandardMaterial3D
				mat.albedo_color = couleur
				m.set_surface_override_material(i,mat)
