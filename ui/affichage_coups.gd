class_name AffichageCoups
extends Control

const DELAI_ENTRE_COUPS := 0.15
const DECALAGE_COTE := 25.0

var camera: Camera3D
var vues: Dictionary


func _init(p_camera: Camera3D, p_vues: Dictionary):
	camera = p_camera
	vues = p_vues
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func afficher(coups: Array[Coup]):
	for i in coups.size():
		afficher_un(coups[i], i * DELAI_ENTRE_COUPS)


func afficher_un(coup: Coup, delai: float = 0.0) -> void:
	if not vues.has(coup.cible):
		return

	var vue: EntiteVue = vues[coup.cible]
	var tete := vue.global_position + Vector3.UP * vue.hauteur()
	var point := camera.unproject_position(tete)

	point.x += randf_range(-DECALAGE_COTE, DECALAGE_COTE)

	add_child(ChiffreFlottant.new(coup, point, delai))
