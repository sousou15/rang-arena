extends Node3D
## FX provisoire des classes sans modèle ni rig (Silex, Kinnik…) : un éclat lumineux, un viseur
## qui se resserre au sol ou un projectile. Instancié par la scène de combat
## (effet_lancement, effet_impact, projectile du Sort). Rien côté serveur :
## en mode sans affichage, rien n'est construit.

enum Forme { ECLAT, VISEUR, PROJECTILE, SILLAGE }

@export var forme := Forme.ECLAT
@export var couleur := Color("20d9cf")
@export var accent := Color("ff762e")
@export var taille := 0.6
@export var duree := 0.45
@export var hauteur := 0.9


func _ready() -> void:
	# Sans affichage : rien à construire ; la scène de combat libère le nœud
	# avec sa minuterie habituelle (le libérer ici casserait sa lambda).
	if DisplayServer.get_name() == "headless":
		return
	match forme:
		Forme.ECLAT:
			_eclat(couleur, taille, 0.0)
			_eclat(accent, taille * 0.45, 0.06)
		Forme.VISEUR:
			_viseur()
		Forme.PROJECTILE:
			_boule(accent, taille, hauteur * 0.0)
			_boule(couleur, taille * 1.8, 0.0).transparency = 0.6
		Forme.SILLAGE:
			_anneau_sol(couleur, taille, 1.6, duree)
			_eclat(couleur, taille * 0.7, 0.0)


func _materiau(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	m.no_depth_test = false
	return m


func _boule(c: Color, rayon: float, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = rayon * 0.5
	s.height = rayon
	mi.mesh = s
	mi.material_override = _materiau(c)
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Boule qui gonfle puis s'efface.
func _eclat(c: Color, rayon: float, retard: float) -> void:
	var mi := _boule(c, rayon, hauteur)
	mi.scale = Vector3.ONE * 0.2
	var t := create_tween()
	t.tween_interval(retard)
	t.tween_property(mi, "scale", Vector3.ONE * 1.4, duree * 0.45).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mi.material_override, "albedo_color:a", 0.0, duree).set_delay(duree * 0.15)
	t.tween_callback(mi.queue_free)


## Anneau au sol qui s'élargit (arrivée d'un déplacement).
func _anneau_sol(c: Color, rayon: float, echelle: float, temps: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = rayon * 0.42
	tore.outer_radius = rayon * 0.5
	mi.mesh = tore
	mi.material_override = _materiau(c)
	mi.position.y = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var t := create_tween()
	t.tween_property(mi, "scale", Vector3.ONE * echelle, temps).from(Vector3.ONE * 0.4)
	t.parallel().tween_property(mi.material_override, "albedo_color:a", 0.0, temps)
	t.tween_callback(mi.queue_free)
	return mi


## Viseur : un anneau orange se resserre sur la case visée (l'enfoncement
## du cadrage), puis un éclat turquoise marque le tir.
func _viseur() -> void:
	var mi := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = taille * 0.46
	tore.outer_radius = taille * 0.5
	mi.mesh = tore
	mi.material_override = _materiau(accent)
	mi.position.y = 0.06
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for i in 4:
		var branche := MeshInstance3D.new()
		var boite := BoxMesh.new()
		boite.size = Vector3(0.05, 0.02, taille * 0.28)
		branche.mesh = boite
		branche.material_override = mi.material_override
		branche.rotation.y = i * PI / 2.0
		branche.position = Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0)) * taille * 0.62
		mi.add_child(branche)
	var t := create_tween()
	t.tween_property(mi, "scale", Vector3.ONE * 0.55, duree * 0.6).from(Vector3.ONE * 1.6).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): _eclat(couleur, taille * 0.8, 0.0))
	t.tween_property(mi.material_override, "albedo_color:a", 0.0, duree * 0.4)
	t.tween_callback(mi.queue_free)
