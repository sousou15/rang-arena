extends Node3D
## FX de Syro et de ses invocations, instanciés par la scène de combat
## (effet_lancement et effet_impact du Sort, posés sur la case). Palette des
## icônes : acier bleu gris, glace blanche laiteuse, brume ardoise ; pas de
## néon. Purement visuel : aucune règle n'en dépend. Sans affichage (serveur,
## tests), rien n'est construit et la scène de combat libère le nœud.

enum Forme { CROUTE, SPIRALE, ANNEAUX, CROIX, RUBAN, MAIN, LOSANGE, MORSURE, CARAPACE }

@export var forme := Forme.CROUTE
@export var duree := 0.7
## Rayon du losange du pulse (en cases).
@export var rayon := 3

const GLACE := Color(0.86, 0.94, 1.0)
const ACIER := Color(0.55, 0.66, 0.76)
const BRUME := Color(0.33, 0.42, 0.52)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match forme:
		Forme.CROUTE: _croute()
		Forme.SPIRALE: _spirale()
		Forme.ANNEAUX: _anneaux()
		Forme.CROIX: _croix()
		Forme.RUBAN: _ruban()
		Forme.MAIN: _main()
		Forme.LOSANGE: _losange()
		Forme.MORSURE: _morsure()
		Forme.CARAPACE: _carapace()


func _mat(c: Color, alpha: float, brillance := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = brillance
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _maille(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, echelle := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = echelle
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _eclat(longueur: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = longueur * 0.2
	c.height = longueur
	c.radial_segments = 4
	return c


func _plaque(cote: float) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(cote, cote)
	return p


func _fondre(mi: MeshInstance3D, retard: float, temps: float) -> void:
	var t := mi.create_tween()
	t.tween_interval(retard)
	t.tween_property(mi.material_override, "albedo_color:a", 0.0, temps)
	t.tween_callback(mi.queue_free)


## Décongelé : une croûte de glace se soulève et se brise par en dessous.
func _croute() -> void:
	var sol := _maille(_plaque(0.9), _mat(GLACE, 0.55, 0.4), Vector3(0, 0.03, 0))
	_fondre(sol, duree * 0.5, duree * 0.5)
	for i in 9:
		var a := i * TAU / 9.0
		var e := _maille(_eclat(0.45), _mat(GLACE, 0.85), Vector3(cos(a) * 0.32, -0.2, sin(a) * 0.32),
			Vector3(rad_to_deg(sin(a)) * 0.5, 0, -rad_to_deg(cos(a)) * 0.5))
		var t := e.create_tween()
		t.tween_property(e, "position:y", 0.25, duree * 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(e, "position", e.position * 1.8 + Vector3(0, 0.1, 0), duree * 0.3)
		t.parallel().tween_property(e.material_override, "albedo_color:a", 0.0, duree * 0.4)
		t.tween_callback(e.queue_free)


## Bonhomme : spirale de neige qui monte et se resserre.
func _spirale() -> void:
	var neige := SphereMesh.new()
	neige.radius = 0.05
	neige.height = 0.1
	for i in 18:
		var b := _maille(neige, _mat(Color.WHITE, 0.95, 0.3), Vector3.ZERO)
		var t := b.create_tween()
		var a0 := i * 0.7
		t.tween_method(func(k: float):
			var r := 0.5 * (1.0 - k) + 0.12
			b.position = Vector3(cos(a0 + k * 9.0) * r, k * 1.1, sin(a0 + k * 9.0) * r), 0.0, 1.0, duree)
		t.parallel().tween_property(b.material_override, "albedo_color:a", 0.0, duree).set_delay(duree * 0.5)
		t.tween_callback(b.queue_free)


## Grelottant : deux anneaux de givre qui s'élargissent et se croisent.
func _anneaux() -> void:
	for k in 2:
		var tore := TorusMesh.new()
		tore.inner_radius = 0.4
		tore.outer_radius = 0.46
		var anneau := _maille(tore, _mat(GLACE if k == 0 else ACIER, 0.85), Vector3(0, 0.05 + k * 0.5, 0))
		var t := anneau.create_tween()
		t.tween_property(anneau, "scale", Vector3.ONE * 1.5, duree).from(Vector3.ONE * 0.3)
		t.parallel().tween_property(anneau, "position:y", 0.55 - k * 0.5 + 0.05, duree)
		t.parallel().tween_property(anneau.material_override, "albedo_color:a", 0.0, duree)
		t.tween_callback(anneau.queue_free)


## Faux de glace : demi-lune brillante, puis la glace se fend sur les cinq
## cases de la croix (centre et quatre orthogonales), jamais en cercle.
func _croix() -> void:
	var lune := TorusMesh.new()
	lune.inner_radius = 0.55
	lune.outer_radius = 0.62
	var arc := _maille(lune, _mat(GLACE, 0.9, 1.0), Vector3(0, 1.0, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.5))
	var t := arc.create_tween()
	t.tween_property(arc, "rotation_degrees:y", 160.0, duree * 0.35).from(-40.0)
	t.parallel().tween_property(arc, "position:y", 0.2, duree * 0.35)
	t.tween_property(arc.material_override, "albedo_color:a", 0.0, duree * 0.2)
	t.tween_callback(arc.queue_free)
	for case_relative in [Vector3.ZERO, Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var plaque := _maille(_plaque(0.9), _mat(GLACE, 0.0, 0.5), case_relative + Vector3(0, 0.04, 0))
		var tp := plaque.create_tween()
		tp.tween_interval(duree * 0.3)
		tp.tween_property(plaque.material_override, "albedo_color:a", 0.6, 0.06)
		tp.tween_property(plaque.material_override, "albedo_color:a", 0.0, duree * 0.5)
		tp.tween_callback(plaque.queue_free)
		for j in 3:
			var fissure := _maille(BoxMesh.new(), _mat(Color.WHITE, 0.0, 1.2), case_relative + Vector3(0, 0.05, 0),
				Vector3(0, j * 60.0 + 15.0, 0), Vector3(0.75, 0.01, 0.03))
			var tf := fissure.create_tween()
			tf.tween_interval(duree * 0.32)
			tf.tween_property(fissure.material_override, "albedo_color:a", 0.95, 0.05)
			tf.tween_property(fissure.material_override, "albedo_color:a", 0.0, duree * 0.45)
			tf.tween_callback(fissure.queue_free)


## Conservation : un ruban blanc entoure le cœur de glace et se resserre.
func _ruban() -> void:
	var tore := TorusMesh.new()
	tore.inner_radius = 0.34
	tore.outer_radius = 0.38
	var ruban := _maille(tore, _mat(Color.WHITE, 0.9, 0.8), Vector3(0, 1.1, 0), Vector3(20, 0, 10))
	var coeur := SphereMesh.new()
	coeur.radius = 0.09
	coeur.height = 0.18
	var c := _maille(coeur, _mat(GLACE, 0.85, 1.0), Vector3(0, 1.1, 0.0))
	var t := ruban.create_tween()
	t.tween_property(ruban, "scale", Vector3.ONE * 0.4, duree).from(Vector3.ONE * 1.2)
	t.parallel().tween_property(ruban, "rotation_degrees:y", 360.0, duree)
	t.parallel().tween_property(ruban.material_override, "albedo_color:a", 0.0, duree * 0.4).set_delay(duree * 0.6)
	t.tween_callback(ruban.queue_free)
	_fondre(c, duree * 0.6, duree * 0.4)


## Debout les morts ! : une main spectrale se lève derrière Syro, puis une
## courte cuirasse se forme.
func _main() -> void:
	var main := Node3D.new()
	main.position = Vector3(0, -0.4, -0.55)
	add_child(main)
	var spectre := _mat(BRUME.lightened(0.4), 0.6, 0.9)
	var paume := BoxMesh.new()
	paume.size = Vector3(0.36, 0.34, 0.08)
	var p := MeshInstance3D.new()
	p.mesh = paume
	p.material_override = spectre
	p.position = Vector3(0, 0.9, 0)
	main.add_child(p)
	for i in 4:
		var doigt := CapsuleMesh.new()
		doigt.radius = 0.035
		doigt.height = 0.3
		var d := MeshInstance3D.new()
		d.mesh = doigt
		d.material_override = spectre
		d.position = Vector3(-0.13 + i * 0.087, 1.2, 0)
		d.rotation_degrees.z = (i - 1.5) * 6.0
		main.add_child(d)
	var t := main.create_tween()
	t.tween_property(main, "position:y", 0.2, duree * 0.5).set_ease(Tween.EASE_OUT)
	t.tween_property(spectre, "albedo_color:a", 0.0, duree * 0.4)
	t.tween_callback(main.queue_free)
	var coque := SphereMesh.new()
	coque.radius = 0.55
	coque.height = 1.9
	var c := _maille(coque, _mat(ACIER, 0.0, 0.5), Vector3(0, 0.95, 0))
	var tc := c.create_tween()
	tc.tween_interval(duree * 0.35)
	tc.tween_property(c.material_override, "albedo_color:a", 0.35, 0.1)
	tc.tween_property(c.material_override, "albedo_color:a", 0.0, duree * 0.5)
	tc.tween_callback(c.queue_free)


## Pulse du Grelottant : marque brièvement le losange réel (rayon 3).
func _losange() -> void:
	for dx in range(-rayon, rayon + 1):
		for dz in range(-rayon, rayon + 1):
			if absi(dx) + absi(dz) > rayon or (dx == 0 and dz == 0):
				continue
			var plaque := _maille(_plaque(0.86), _mat(GLACE, 0.0, 0.4), Vector3(dx, 0.035, dz))
			var t := plaque.create_tween()
			t.tween_interval((absi(dx) + absi(dz)) * 0.05)
			t.tween_property(plaque.material_override, "albedo_color:a", 0.45, 0.08)
			t.tween_property(plaque.material_override, "albedo_color:a", 0.0, duree * 0.6)
			t.tween_callback(plaque.queue_free)


## Morsure, charge : éclats qui giclent de l'impact.
func _morsure() -> void:
	for i in 7:
		var a := i * TAU / 7.0
		var e := _maille(_eclat(0.22), _mat(GLACE, 0.9), Vector3(0, 0.8, 0), Vector3(0, 0, rad_to_deg(a)))
		var t := e.create_tween()
		t.tween_property(e, "position", Vector3(cos(a) * 0.45, 0.8 + sin(a) * 0.45, 0.1), duree * 0.5)
		t.parallel().tween_property(e.material_override, "albedo_color:a", 0.0, duree * 0.6)
		t.tween_callback(e.queue_free)


## Bouclier personnel du Grelottant : carapace de givre.
func _carapace() -> void:
	var coque := SphereMesh.new()
	coque.radius = 0.5
	coque.height = 1.6
	var c := _maille(coque, _mat(GLACE, 0.0, 0.5), Vector3(0, 0.8, 0))
	var t := c.create_tween()
	t.tween_property(c.material_override, "albedo_color:a", 0.4, 0.12)
	t.tween_property(c.material_override, "albedo_color:a", 0.0, duree)
	t.tween_callback(c.queue_free)
