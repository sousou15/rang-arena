extends Node3D
## Base des modèles provisoires en géométrie Godot (Syro et ses invocations).
## Le modèle se construit à l'instanciation (NOTIFICATION_SCENE_INSTANTIATED),
## avant l'entrée dans l'arbre : le menu et le combat y trouvent aussitôt
## l'AnimationPlayer. Origine aux semelles, face vers +Z.
##
## Matériaux : « couleur_1 » à « couleur_5 » suivent les cinq couleurs du
## personnage (leur teinte d'origine est gardée en méta « couleur_base » et
## multipliée par la couleur choisie). Les autres (peau, glace, métal) ne
## sont jamais teintés.
##
## Pour remplacer plus tard par un vrai modèle : garder les noms des clips
## et les Marker3D « FX_* ».

var lecteur: AnimationPlayer
var bibliotheque := AnimationLibrary.new()
var construit := false


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_SCENE_INSTANTIATED and not construit:
		_assembler()


func _ready() -> void:
	# Scène créée par code (sans .tscn) : construire ici.
	if not construit:
		_assembler()


func _assembler() -> void:
	construit = true
	construire()
	lecteur = AnimationPlayer.new()
	lecteur.name = "AnimationPlayer"
	add_child(lecteur)
	animer()
	lecteur.add_animation_library("", bibliotheque)


## À redéfinir : pièces du modèle.
func construire() -> void:
	pass


## À redéfinir : clips d'animation.
func animer() -> void:
	pass


# --- Pièces ---

func materiau(couleur: Color, zone := "", transparent := false, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = 0.75
	if not zone.is_empty():
		m.resource_name = zone
		m.set_meta("couleur_base", couleur)
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.15
		m.metallic_specular = 0.9
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = Color(couleur, 1.0)
		m.emission_energy_multiplier = emission
	return m


func glace(alpha := 0.7) -> StandardMaterial3D:
	return materiau(Color(0.86, 0.94, 1.0, alpha), "", true, 0.25)


func pivot(parent: Node3D, nom: String, position_locale: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = nom
	p.position = position_locale
	parent.add_child(p)
	return p


func piece(parent: Node3D, maillage: Mesh, position_locale: Vector3, mat: Material,
		rotation_deg := Vector3.ZERO, echelle := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = maillage
	m.material_override = mat
	m.position = position_locale
	m.rotation_degrees = rotation_deg
	m.scale = echelle
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(m)
	return m


func boite(taille: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = taille
	return b


func sphere(rayon: float, hauteur := -1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = rayon
	s.height = rayon * 2.0 if hauteur < 0.0 else hauteur
	s.radial_segments = 20
	s.rings = 10
	return s


func capsule(rayon: float, hauteur: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = rayon
	c.height = maxf(hauteur, rayon * 2.0)
	c.radial_segments = 16
	return c


func cylindre(haut: float, bas: float, hauteur: float, cotes := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = hauteur
	c.radial_segments = cotes
	return c


func tore(interieur: float, exterieur: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = interieur
	t.outer_radius = exterieur
	t.rings = 24
	t.ring_segments = 10
	return t


## Éclat de glace : prisme pointu (cône à 4 faces).
func eclat(parent: Node3D, position_locale: Vector3, longueur: float, rotation_deg: Vector3, alpha := 0.75) -> MeshInstance3D:
	return piece(parent, cylindre(0.0, longueur * 0.22, longueur, 4), position_locale, glace(alpha), rotation_deg)


func repere(parent: Node3D, nom: String, position_locale: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.name = nom
	m.position = position_locale
	parent.add_child(m)
	return m


# --- Animations ---

## Clip vide ; boucle ou non.
func clip(nom: String, duree: float, boucle := true) -> Animation:
	var a := Animation.new()
	a.length = duree
	a.loop_mode = Animation.LOOP_LINEAR if boucle else Animation.LOOP_NONE
	bibliotheque.add_animation(nom, a)
	return a


## Piste de rotation (degrés) : cles = [[temps, Vector3], ...].
func rotation_piste(a: Animation, chemin: String, cles: Array) -> void:
	var piste := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(piste, NodePath(chemin + ":rotation"))
	a.track_set_interpolation_type(piste, Animation.INTERPOLATION_CUBIC)
	for cle in cles:
		var r: Vector3 = cle[1]
		a.track_insert_key(piste, cle[0], Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))


## Piste de position : cles = [[temps, Vector3], ...].
func position_piste(a: Animation, chemin: String, cles: Array) -> void:
	var piste := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(piste, NodePath(chemin + ":position"))
	a.track_set_interpolation_type(piste, Animation.INTERPOLATION_CUBIC)
	for cle in cles:
		a.track_insert_key(piste, cle[0], cle[1])
