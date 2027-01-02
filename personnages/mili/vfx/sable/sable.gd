extends Node3D
## Sorts de Mili : sable, vent et grès en 3D. Même interface que rang_fx/sort_combat.gd :
## une instance par lancer, purement visuelle, aucune règle n'en dépend.
## Tous les temps sont ceux du clip à 30 images/s ; `im(30)` = image 30.

const Maillages = preload("res://personnages/mili/vfx/sable/maillages.gd")
const GresTenu = preload("res://personnages/mili/vfx/sable/gres_tenu.gd")
const DOSSIER := "res://personnages/mili/vfx/sable/"

## Renseignés par la scène avant installer() : [vue, départ, arrivée] et cases touchées.
var trajets: Array = []
var cases: Array = []
## L'entité de Mili, pour savoir combien de temps garder les plaques.
var porteur: Entite

var camera: Camera3D
var lanceur: EntiteVue
var cible: EntiteVue
var fiche: Dictionary
var cle := ""
var temps := 0.0
var impact := 0.0
var depart := 0.0
var duree := 1.5
var vitesse := 1.0

var ici := Vector3.ZERO     # case visée
var la := Vector3.ZERO      # case de Mili
var dir := Vector3.FORWARD  # de Mili vers la case
var cote := Vector3.RIGHT
var lampe := OmniLight3D.new()
var eclairs: Array = []     # [instant, énergie, position]
var lots := {}
var matieres: Array[ShaderMaterial] = []
var suivis: Array[Callable] = []
var voiles := {}            # MeshInstance3D recouvert -> matière d'origine
var hasard := RandomNumberGenerator.new()
var demarre := false


func installer(cam: Camera3D, acteur: EntiteVue, vise: EntiteVue, position_case: Vector3,
		origine: Vector3, id: String, donnees: Dictionary, cadence: float) -> void:
	camera = cam
	lanceur = acteur
	cible = vise
	cle = id
	fiche = donnees
	vitesse = cadence
	impact = im(fiche.impact)
	depart = im(fiche.depart)
	duree = fiche.get("duree", 1.5)
	ici = position_case
	la = origine
	dir = (ici - la) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.01 else acteur.global_basis.z.normalized()
	cote = dir.cross(Vector3.UP)
	hasard.seed = hash(id)
	process_priority = 80
	lampe.light_color = Color(1.0, 0.82, 0.58)
	lampe.omni_range = 4.6
	lampe.light_energy = 0.0
	add_child(lampe)


static func im(image: float) -> float:
	return image / 30.0


func _process(delta: float) -> void:
	if not is_instance_valid(camera):
		queue_free()
		return
	if not demarre:
		demarre = true
		call("_" + cle)
		_poser()
	# Le geste suit la cadence du combat, puis le sable prend son temps.
	temps += delta * (minf(vitesse, 1.1) if temps >= impact else vitesse)
	if temps >= impact + duree:
		queue_free()
		return
	for m in matieres:
		m.set_shader_parameter("t", temps)
	for f in suivis:
		f.call()
	var force := 0.0
	for e in eclairs:
		var a: float = temps - e[0]
		if a >= 0.0:
			var k: float = 0.7 * e[1] * exp(-a * 3.6) * smoothstep(0.0, 0.04, a)
			if k > force:
				force = k
				lampe.global_position = e[2] + Vector3.UP * 0.9
	lampe.light_energy = force


func _exit_tree() -> void:
	_decouvrir()


# --- Fabrique ---

func _lot(nom: String, maille: String, shader: String, reglages := {}) -> Dictionary:
	if not lots.has(nom):
		lots[nom] = {"maille": maille, "shader": shader, "reglages": reglages, "t": [], "c": [], "p": [], "noeud": null}
	return lots[nom]


func _ajouter(lot: Dictionary, t: Transform3D, couleur: Color, perso: Color) -> int:
	lot.t.append(t)
	lot.c.append(couleur)
	lot.p.append(perso)
	return lot.t.size() - 1


func _matiere(shader: String, reglages := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DOSSIER + shader + ".gdshader")
	for nom in reglages:
		m.set_shader_parameter(nom, reglages[nom])
	m.set_shader_parameter("t", temps)
	m.render_priority = {"sol": -2, "tourbillon": 3, "nuage": 4, "grain": 4, "ruban": 5, "lueur": 6}.get(shader, 0)
	matieres.append(m)
	return m


func _noeud(maille: Mesh, matiere: Material, t := Transform3D()) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = maille
	n.material_override = matiere
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 14, 24))
	add_child(n)
	n.global_transform = t
	return n


func _poser() -> void:
	for nom in lots:
		var lot: Dictionary = lots[nom]
		if lot.t.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Maillages.obtenir(lot.maille)
		mm.instance_count = lot.t.size()
		for i in lot.t.size():
			mm.set_instance_transform(i, lot.t[i])
			mm.set_instance_color(i, lot.c[i])
			mm.set_instance_custom_data(i, lot.p[i])
		var n := MultiMeshInstance3D.new()
		n.name = nom
		n.multimesh = mm
		n.material_override = _matiere(lot.shader, lot.reglages)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-30, -3, -30), Vector3(60, 14, 60))
		add_child(n)
		lot.noeud = n


func _place(lot: String, i: int, t: Transform3D) -> void:
	lots[lot].noeud.multimesh.set_instance_transform(i, t)


func _poussiere(centre: Vector3, n: int, rayon: float, naissance: float, vie: float, taille: Vector2,
		derive: Vector3, pousse := 0.0, epaisse := false, etale := 0.12) -> void:
	var lot := _lot("poussiere", "carre", "nuage")
	for i in n:
		var g := (i + hasard.randf()) * TAU / n
		var d := Vector3(cos(g), 0, sin(g))
		var v := derive * hasard.randf_range(0.6, 1.3) + d * pousse * hasard.randf_range(0.6, 1.3)
		var e := hasard.randf_range(0.75, 1.25)
		_ajouter(lot, Transform3D(Basis(), centre + d * rayon * hasard.randf_range(0.3, 1.0)),
			Color(v.x, v.y, v.z, hasard.randf() * 0.98 + (1.0 if epaisse else 0.0)),
			Color(naissance + hasard.randf() * etale, vie * hasard.randf_range(0.8, 1.2), taille.x * e, taille.y * e))


func _grains(centre: Vector3, n: int, rayon: float, haut: float, naissance: float, vie: float, taille: float,
		vent: Vector3, pousse := 0.0, pesanteur := 3.0, etale := 0.15, nom := "grains") -> void:
	var lot := _lot(nom, "carre", "grain")
	for i in n:
		var g := hasard.randf() * TAU
		var d := Vector3(cos(g), 0, sin(g))
		var v := vent * hasard.randf_range(0.6, 1.35) + d * pousse * hasard.randf_range(0.4, 1.3)
		_ajouter(lot, Transform3D(Basis(), centre + d * rayon * sqrt(hasard.randf()) + Vector3.UP * haut * hasard.randf()),
			Color(v.x, v.y, v.z, pesanteur),
			Color(naissance + hasard.randf() * etale, vie * hasard.randf_range(0.7, 1.3), taille * hasard.randf_range(0.6, 1.4), hasard.randf()))


## Éclats de grès projetés.
func _gerbe(centre: Vector3, n: int, v: float, haut: float, naissance: float, taille := 0.14, vent := Vector3.ZERO) -> void:
	var lot := _lot("cailloux", "caillou", "roche", {"ardeur": 0.8})
	for i in n:
		var g := hasard.randf() * TAU
		var d := Vector3(cos(g), 0, sin(g))
		var vit := d * v * hasard.randf_range(0.35, 1.2) + Vector3.UP * haut * hasard.randf_range(0.4, 1.3) + vent * hasard.randf_range(0.6, 1.3)
		var l := taille * hasard.randf_range(0.5, 1.5)
		_ajouter(lot, Transform3D(Basis(d, g).scaled(Vector3(l, l * 1.3, l * 0.8)), centre + d * 0.12),
			Color(vit.x, vit.y, vit.z, 9.0), Color(naissance + hasard.randf() * 0.04, hasard.randf_range(0.6, 1.0), hasard.randf_range(5.0, 14.0), hasard.randf()))


enum { HALO }

func _lueur(pos: Vector3, forme: int, naissance: float, vie: float, taille: Vector2, derive := Vector3.ZERO, lot := "lueurs") -> int:
	return _ajouter(_lot(lot, "carre", "lueur"), Transform3D(Basis(), pos), Color(derive.x, derive.y, derive.z, forme + hasard.randf() * 0.98),
		Color(naissance, vie, taille.x, taille.y))


func _sol(centre: Vector3, taille: Vector2, forme: int, debut: float, fin: float, reglages := {}) -> void:
	var m := PlaneMesh.new()
	m.size = taille
	var tous := {"forme": forme, "debut": debut, "fin": fin, "taille": taille, "graine": hasard.randf()}
	tous.merge(reglages, true)
	_noeud(m, _matiere("sol", tous), Transform3D(Basis(dir, Vector3.UP, cote), centre + Vector3.UP * (0.030 if forme == 1 else 0.035)))


## Trace au sol entre deux points.
func _piste(a: Vector3, b: Vector3, large: float, debut: float, passage: float, fin: float) -> void:
	var l := a.distance_to(b)
	if l < 0.2:
		return
	var x := (b - a) / l
	var m := PlaneMesh.new()
	m.size = Vector2(l + 0.6, large)
	_noeud(m, _matiere("sol", {"forme": 1, "debut": debut, "fin": fin, "taille": m.size, "graine": hasard.randf(), "vitesse": (l + 0.6) / passage}),
		Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a.lerp(b, 0.5) + Vector3.UP * 0.030))


enum { ENTONNOIR, SOUFFLE, TROMBE }

func _tourbillon(centre: Vector3, forme: int, debut: float, fin: float, bas: float, haut: float, hauteur: float, suit: EntiteVue = null) -> MeshInstance3D:
	var n := _noeud(Maillages.obtenir("voile"), _matiere("tourbillon", {"forme": forme, "debut": debut, "fin": fin, "rayon_bas": bas,
		"rayon_haut": haut, "hauteur": hauteur, "graine": hasard.randf() * 8.0}), Transform3D(Basis(), centre))
	if suit:
		suivis.append(func():
			if is_instance_valid(suit) and temps <= fin:
				n.global_position = suit.global_position)
	return n


## Ruban de sable ou de vent le long d'une courbe. `couche` : sens de la largeur en chaque point.
func _ruban(points: Array, large: float, debut: float, passage: float, traine: float, densite: float, couche: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var longueur := 0.0
	for i in points.size():
		var u := float(i) / (points.size() - 1)
		if i:
			longueur += (points[i] as Vector3).distance_to(points[i - 1])
		var w: Vector3 = couche.call(u) * large * 0.5
		for c in [-1.0, 1.0]:
			st.set_uv(Vector2(u, 0.5 + 0.5 * c))
			st.add_vertex(points[i] + w * c)
	_noeud(st.commit(), _matiere("ruban", {"debut": debut, "passage": passage, "traine": traine, "longueur": longueur,
		"densite": densite, "graine": hasard.randf()}))


## Spirale autour d'un axe vertical.
func _spirale(centre: Vector3, r0: float, r1: float, h0: float, h1: float, tours: float, phase: float, large: float,
		debut: float, passage: float, traine := 0.45, densite := 0.4) -> void:
	var points := []
	for i in 49:
		var u := i / 48.0
		var g := phase + u * tours * TAU
		points.append(centre + Vector3(cos(g), 0, sin(g)) * lerpf(r0, r1, u) + Vector3.UP * lerpf(h0, h1, u))
	_ruban(points, large, debut, passage, traine, densite, func(_u): return Vector3.UP)


## Courbe de a vers b, qui s'enroule autour de son axe.
func _vrille(a: Vector3, b: Vector3, rayon: float, tours: float, phase: float, large: float, debut: float, passage: float,
		traine := 0.6, densite := 0.6, fleche := 0.0) -> void:
	var axe := (b - a).normalized()
	var x := axe.cross(Vector3.UP).normalized()
	var y := x.cross(axe)
	var points := []
	for i in 41:
		var u := i / 40.0
		var g := phase + u * tours * TAU
		var r := rayon * sin(PI * clampf(u, 0.02, 0.98))
		points.append(a.lerp(b, u) + (x * cos(g) + y * sin(g)) * r + Vector3.UP * fleche * sin(PI * u))
	_ruban(points, large, debut, passage, traine, densite, func(u):
		var g: float = phase + u * tours * TAU + 0.9
		return x * cos(g) + y * sin(g))


## Choc : couronne de souffle, étoile, cailloux, poussière.
func _choc(centre: Vector3, quand: float, r: float, force := 1.0, pierres := 12) -> void:
	_tourbillon(centre, SOUFFLE, quand, quand + 0.50, 0.25, r, 1.05 * force)
	_lueur(centre + Vector3.UP * 0.8, HALO, quand - 0.03, 0.20, Vector2(0.8, 2.0) * force)
	_poussiere(centre + Vector3.UP * 0.25, int(9 * force), 0.35, quand, 0.85, Vector2(0.45, 1.25), Vector3.UP * 0.5, r * 1.3)
	_grains(centre + Vector3.UP * 0.3, int(34 * force), 0.3, 0.8, quand, 0.65, 0.055, Vector3.UP * 2.4, r * 2.4, 7.0, 0.05)
	if pierres:
		_gerbe(centre + Vector3.UP * 0.3, pierres, r * 1.7, 3.8, quand)
	eclairs.append([quand, 2.6 * force, centre])


func _os(nom: String) -> Transform3D:
	if is_instance_valid(lanceur) and lanceur.rig:
		var s: Skeleton3D = lanceur.rig.squelette
		var i := s.find_bone(nom)
		if i >= 0:
			return s.global_transform * s.get_bone_global_pose(i)
	return Transform3D(Basis(), la + Vector3.UP)


## Le bord de l'éventail brille pendant la charge.
func _charger(debut: float, fin: float) -> void:
	var halo := _lueur(la, HALO, debut, fin - debut, Vector2(0.4, 1.15), Vector3.ZERO, "eventail")
	suivis.append(func():
		if temps <= fin:
			_place("eventail", halo, Transform3D(Basis(), _os("FX_Eventail").origin + camera.global_basis.z * 0.2)))
	_poussiere(la + Vector3.UP * 0.12, 7, 0.55, debut, 0.6, Vector2(0.30, 0.80), Vector3.UP * 0.25, 0.9)


# --- Corps changés en sable ---

## Recouvre les vrais maillages d'une vue : ils se défont (sens 1) ou se recomposent (sens -1).
func _ensabler(vue: EntiteVue, debut: float, fin: float, sens: float, vent: Vector3) -> void:
	if not is_instance_valid(vue):
		return
	var m := _matiere("statue", {"debut": debut - 0.02, "fin": fin, "sens": sens, "vent": vent, "pied": vue.global_position.y})
	var etat := [0]
	suivis.append(func():
		if etat[0] == 0 and temps >= debut:
			etat[0] = 1
			_couvrir(vue, m)
		elif etat[0] == 1 and temps >= fin and sens < 0.0:
			etat[0] = 2
			_decouvrir(vue))


func _couvrir(vue: EntiteVue, m: ShaderMaterial) -> void:
	if not is_instance_valid(vue):
		return
	for n: MeshInstance3D in vue.find_children("*", "MeshInstance3D", true, false):
		if not voiles.has(n):
			if not n.is_visible_in_tree():
				continue
			voiles[n] = [n.material_override, vue]
		n.material_override = m


func _decouvrir(vue: EntiteVue = null) -> void:
	for n in voiles.keys():
		if is_instance_valid(n) and (vue == null or voiles[n][1] == vue):
			n.material_override = voiles[n][0]
			voiles.erase(n)
	if vue == null:
		voiles.clear()


# --- Les six sorts ---

## Deux corps se défont en sable, les nuages se croisent, chacun se recompose chez l'autre.
func _mirage() -> void:
	_charger(im(1), im(fiche.charge) + 0.05)
	var change := trajets.any(func(t): return t[0] == lanceur)
	if not change:
		_vrille(la + Vector3.UP * 1.1, ici + Vector3.UP, 0.25, 1.0, 0.0, 0.5, depart, impact - depart)
		_choc(ici, impact, 1.3, 0.8, 0)
		return
	var vues := [lanceur, cible]
	var places := [la, ici]
	for k in 2:
		var ou: Vector3 = places[k]
		var ailleurs: Vector3 = places[1 - k]
		var vers := (ailleurs - ou).normalized()
		_ensabler(vues[k], im(fiche.charge) + 0.03 * k, impact, 1.0, vers + Vector3.UP * 0.25)
		_ensabler(vues[k], impact, impact + 0.42, -1.0, -vers + Vector3.UP * 0.35)
		_tourbillon(ou, ENTONNOIR, im(2), impact + 0.10, 0.62, 0.95, 2.15)
		_tourbillon(ou, TROMBE, impact - 0.04, impact + 0.72, 0.85, 0.60, 2.5)
		_sol(ou, Vector2(2.6, 2.6), 0, im(3), impact + duree - 0.05, {"rayon": 1.15, "vitesse": 5.0})
		_poussiere(ou + Vector3.UP * 0.9, 8, 0.35, im(fiche.charge) + 0.05, 0.55, Vector2(0.5, 1.2), vers * 2.2 + Vector3.UP * 0.3, 0.5)
		_choc(ou, impact + 0.03, 1.5, 0.95, 0)
		# Les deux nuages se croisent, chacun de son côté.
		var c := 1.0 if k == 0 else -1.0
		var ecart := cote * c * clampf(la.distance_to(ici) * 0.26, 0.45, 1.0)
		var debut := im(6)
		for i in 5:
			var h := 0.35 + 0.34 * i
			var points := []
			for j in 33:
				var u := j / 32.0
				points.append(ou.lerp(ailleurs, u) + Vector3.UP * (h + 0.35 * sin(PI * u) + 0.10 * sin(u * 9.0 + i))
					+ ecart * sin(PI * u) * (0.8 + 0.12 * i))
			_ruban(points, 0.62 if i % 2 else 0.42, debut + 0.012 * i, impact - debut + 0.10, 0.75, 0.95 if i % 2 else 0.5,
				func(u): return (Vector3.UP + ecart.normalized() * 0.7 * sin(u * 7.0 + i)).normalized())
		for i in 12:
			var u := i / 11.0
			_poussiere(ou.lerp(ailleurs, u) + ecart * sin(PI * u) * 0.9 + Vector3.UP * (0.8 + 0.3 * sin(PI * u)), 2, 0.22,
				debut + 0.05 + (impact - debut) * u, 0.48, Vector2(0.40, 0.95), (ailleurs - ou) * 0.35, 0.3, i % 2 == 0, 0.03)
	_grains(la.lerp(ici, 0.5) + Vector3.UP * 0.4, 46, la.distance_to(ici) * 0.45, 1.4, im(8), 0.6, 0.05, dir * 1.2 + Vector3.UP, 1.0, 2.0, 0.25)


## Deux tours d'éventail lèvent le vent ; un entonnoir avale la cible et la ramène.
func _sirocco() -> void:
	_charger(im(fiche.charge), depart)
	for i in 5:
		_spirale(la, 0.65, 1.25 - 0.10 * i, 0.15 + 0.10 * i, 1.35 + 0.16 * i, 1.9, i * TAU / 5.0, 0.34 if i % 2 else 0.20, im(5) + 0.03 * i, im(15), 0.40, 0.45 if i % 2 else 0.1)
	_sol(la, Vector2(3.0, 3.0), 0, im(5), impact + 0.4, {"rayon": 1.25, "vitesse": 3.5})
	var vue: EntiteVue = cible
	var debut := ici
	var fin := ici
	for t in trajets:
		if t[0] == cible:
			debut = t[1]
			fin = t[2]
	# L'entonnoir se ferme sur la cible et l'accompagne.
	_tourbillon(ici, ENTONNOIR, depart - 0.06, impact + 0.72, 0.42, 1.10, 2.55, vue)
	_tourbillon(ici, TROMBE, depart, impact + 0.55, 0.80, 0.72, 1.5, vue)
	_sol(debut, Vector2(2.8, 2.8), 0, depart, impact + duree - 0.05, {"rayon": 1.2, "vitesse": 6.0})
	# Trois lanières de vent tirent vers la main de Mili.
	var main := la + Vector3.UP * 1.10 + dir * 0.45
	for i in 4:
		_vrille(debut + Vector3.UP * 0.95, main, 0.42, 1.25, i * TAU / 4.0, 0.40 if i % 2 else 0.24, depart + 0.02 * i, impact - depart + 0.10, 0.9, 0.85 if i % 2 else 0.35)
		_vrille(debut + Vector3.UP * 0.85, main, 0.34, 1.0, i * TAU / 4.0 + 0.6, 0.30, impact + 0.05 + 0.03 * i, 0.26, 0.9, 0.7 if i % 2 else 0.25)
	_grains(debut + Vector3.UP * 0.2, 60, 0.9, 1.7, depart, 0.70, 0.055, -dir * 3.6 + Vector3.UP * 0.5, 0.5, 1.5, 0.35)
	if debut.distance_to(fin) > 0.2:
		_piste(debut, fin, 1.1, impact, 0.24, impact + duree - 0.1)
		for i in 7:
			var u := i / 6.0
			_poussiere(debut.lerp(fin, u) + Vector3.UP * 0.18, 3, 0.30, impact + 0.26 * u, 0.75, Vector2(0.35, 0.95), Vector3.UP * 0.5 + dir * 0.5, 0.7, true, 0.03)
	_choc(debut, impact, 1.35, 0.9, 6)
	_tourbillon(fin, SOUFFLE, impact + 0.30, impact + 0.72, 0.3, 1.3, 0.75)
	_poussiere(fin + Vector3.UP * 0.15, 8, 0.4, impact + 0.30, 0.70, Vector2(0.4, 1.1), Vector3.UP * 0.4, 1.6)
	_gerbe(fin + Vector3.UP * 0.1, 7, 1.6, 2.6, impact + 0.30, 0.11)


## Une claque d'éventail : la lame de vent file avec trois éclats de grès et souffle la cible.
func _bourrasque() -> void:
	_charger(im(2), depart)
	var fin := ici
	for t in trajets:
		if t[0] == cible:
			fin = t[2]
	var loin := la.distance_to(ici)
	var temps_vol := impact - depart
	_tourbillon(la + dir * 0.35, SOUFFLE, depart - 0.03, depart + 0.36, 0.3, 1.25, 0.8)
	_poussiere(la + dir * 0.5 + Vector3.UP * 0.2, 8, 0.35, depart - 0.02, 0.6, Vector2(0.4, 1.1), dir * 1.4 + Vector3.UP * 0.3, 1.1)
	# La lame avance, grandit, traverse la cible et se déchire derrière elle.
	for i in 3:
		var retard := 0.045 * i
		var m := _matiere("ruban", {"debut": depart - 2.0, "passage": 10.0, "traine": 1000.0, "longueur": 3.2, "densite": 0.95 - 0.35 * i, "graine": hasard.randf()})
		var n := _noeud(Maillages.obtenir("lame"), m)
		suivis.append(func():
			var a := temps - depart - retard
			var s := a / temps_vol
			n.visible = a > 0.0 and s < 2.1
			if n.visible:
				var p := la + dir * (0.45 + (loin - 0.45) * minf(s, 1.0) + 1.9 * maxf(s - 1.0, 0.0) / 1.1) + Vector3.UP * (1.05 - 0.18 * i)
				var e := lerpf(0.55, 1.25 + 0.12 * i, smoothstep(0.0, 0.9, s)) * (1.0 - 0.55 * smoothstep(1.1, 2.1, s))
				var penche := 0.55 - 0.55 * i
				n.global_transform = Transform3D(Basis(cote.rotated(dir, penche) * e, Vector3.UP.rotated(dir, penche) * e, dir * e * 1.15), p))
	for i in 7:
		var d := (cote * cos(i * 0.9) * (0.25 + 0.10 * i) + Vector3.UP * (0.25 + 0.24 * i))
		_ruban(range(25).map(func(j): return la + dir * lerpf(0.5, loin + 1.7, j / 24.0) + d + Vector3.UP * 0.12 * sin(j * 0.35 + i)),
			0.16 if i % 2 else 0.30, depart + 0.015 * i, temps_vol * 1.7, 0.5, 0.25 if i % 2 else 0.6, func(u): return (Vector3.UP + cote * sin(u * 5.0 + i)).normalized())
	var lot := _lot("projectiles", "caillou", "roche", {"pose": 1.0, "ardeur": 1.0})
	for i in 3:
		var j := _ajouter(lot, Transform3D(Basis(), la - Vector3.UP * 9.0), Color.BLACK, Color(depart - 0.02, temps_vol + 0.10, 0.0, hasard.randf()))
		var d := cote * (i - 1) * 0.34 + Vector3.UP * (0.18 if i == 1 else -0.06)
		suivis.append(func():
			var s := clampf((temps - depart) / temps_vol, 0.0, 1.1)
			if temps >= depart - 0.05 and temps < impact + 0.12:
				var b := Basis(Vector3(0.6, 0.5, 0.6).normalized(), temps * 24.0 + i) * Basis().scaled(Vector3(0.24, 0.36, 0.20))
				_place("projectiles", j, Transform3D(b, la.lerp(ici, s) + Vector3.UP * 1.05 + dir * 0.4 * (1.0 - s) + d * (0.5 + 0.5 * s))))
	_piste(la + dir * 0.4, fin, 0.9, depart, temps_vol + 0.15, impact + duree - 0.1)
	_choc(ici, impact, 1.55, 1.05, 16)
	_gerbe(ici + Vector3.UP * 0.9, 10, 1.0, 1.6, impact, 0.13, dir * 3.4)
	_grains(ici + Vector3.UP * 0.5, 46, 0.4, 1.1, impact, 0.55, 0.055, dir * 5.5 + Vector3.UP * 0.9, 1.0, 3.0, 0.10)
	# La cible freine : une traînée de poussière jusqu'à sa nouvelle case.
	for i in 5:
		_poussiere(ici.lerp(fin, i / 4.0) + Vector3.UP * 0.15, 3, 0.28, impact + 0.05 + 0.045 * i, 0.75, Vector2(0.35, 0.95), dir * 0.9 + Vector3.UP * 0.45, 0.5, true, 0.03)
	_tourbillon(fin, SOUFFLE, impact + 0.22, impact + 0.62, 0.3, 1.15, 0.6)
	_gerbe(fin + Vector3.UP * 0.1, 7, 1.2, 2.4, impact + 0.22, 0.10, dir * 1.2)


## Mili file au ras du sol derrière un fennec de sable doré.
func _pas_des_dunes() -> void:
	var fin := ici
	for t in trajets:
		if t[0] == lanceur:
			fin = t[2]
	var loin := la.distance_to(fin)
	var course := impact - depart
	_tourbillon(la, ENTONNOIR, 0.0, depart + 0.10, 0.9, 0.55, 1.1)
	_tourbillon(la, SOUFFLE, depart - 0.02, depart + 0.42, 0.3, 1.5, 0.9)
	_lueur(la + Vector3.UP * 0.5, HALO, depart - 0.04, 0.4, Vector2(0.8, 2.4))
	_gerbe(la + Vector3.UP * 0.1, 9, 0.9, 2.8, depart, 0.11, -dir * 2.2)
	_poussiere(la + Vector3.UP * 0.2, 10, 0.35, depart - 0.02, 0.8, Vector2(0.45, 1.25), -dir * 1.3 + Vector3.UP * 0.5, 0.9, true)
	_piste(la, fin, 1.15, depart, course, impact + duree - 0.05)
	for c in [-1.0, 1.0]:
		for i in 3:
			_ruban(range(33).map(func(j):
				var u: float = j / 32.0
				return la.lerp(fin, u) + cote * c * (0.30 + 0.13 * i + 0.10 * sin(u * 8.0 + i)) + Vector3.UP * (0.18 + 0.30 * i + 0.08 * sin(u * 11.0 + i * 2.0))),
				0.34 - 0.06 * i, depart + 0.02 * i, course * 1.15, 0.65, 0.9 - 0.35 * i, func(_u): return (Vector3.UP + cote * c * 0.8).normalized())
	var pas := maxi(4, int(loin * 2.5))
	for i in pas:
		var u := float(i) / (pas - 1)
		# smoothstep inversé : la poussière naît quand Mili passe vraiment là.
		var quand := depart + course * (0.5 - sin(asin(1.0 - 2.0 * u) / 3.0))
		_poussiere(la.lerp(fin, u) + Vector3.UP * 0.16, 3, 0.25, quand, 0.75, Vector2(0.30, 0.95), -dir * 0.7 + Vector3.UP * 0.55, 0.8, true, 0.03)
		_grains(la.lerp(fin, u) + Vector3.UP * 0.1, 7, 0.25, 0.3, quand, 0.55, 0.055, -dir * 1.5 + Vector3.UP * 2.0, 0.9, 6.0, 0.03)
	_fennec(la, fin, im(2), impact + 0.48)
	_tourbillon(fin, SOUFFLE, impact - 0.03, impact + 0.45, 0.3, 1.45, 0.75)
	_poussiere(fin + dir * 0.25 + Vector3.UP * 0.15, 9, 0.35, impact - 0.02, 0.75, Vector2(0.4, 1.15), dir * 1.4 + Vector3.UP * 0.4, 0.9)
	_grains(fin + Vector3.UP * 0.15, 30, 0.3, 0.3, impact - 0.02, 0.55, 0.055, dir * 3.0 + Vector3.UP * 1.8, 1.0, 6.0, 0.05)
	eclairs.append([depart, 1.8, la])
	eclairs.append([impact, 1.8, fin])


## Fennec de sable au galop devant Mili ; au freinage il bondit et se dissout.
func _fennec(a: Vector3, b: Vector3, debut: float, fin: float) -> void:
	const TAILLE := 1.85
	var m := _matiere("dore", {"debut": debut, "fin": fin})
	var corps := _noeud(Maillages.obtenir("fennec_corps"), m)
	var queue := _noeud(Maillages.obtenir("fennec_queue"), m)
	var pattes := []
	for i in 4:
		pattes.append(_noeud(Maillages.obtenir("fennec_patte"), m))
	var course := impact - depart
	suivis.append(func():
		var s := smoothstep(0.0, 1.0, clampf((temps - depart) / course, 0.0, 1.0))
		var saute := clampf((temps - impact) / (fin - impact), 0.0, 1.0)
		var surgit := smoothstep(debut, depart, temps)
		var p := a.lerp(b, s) + dir * (lerpf(0.25, 0.95, surgit) + 1.15 * saute) + Vector3.UP * (1.35 * sin(saute * 1.9) * saute)
		var g := maxf(temps - depart + 0.08, 0.0) * TAU / 0.24
		var allure := clampf((temps - depart + 0.08) / 0.1, 0.0, 1.0)
		var bond := 0.10 * absf(sin(g * 0.5)) * allure * (1.0 - saute)
		var tangage := 0.16 * sin(g) * allure * (1.0 - saute) - 0.75 * saute * (1.0 - 0.8 * saute) + 0.18 * (1.0 - surgit)
		var e := TAILLE * lerpf(0.25, 1.0, surgit)
		var base := Basis(Vector3.UP.cross(dir), Vector3.UP, dir) * Basis(Vector3.RIGHT, tangage) * Basis().scaled(Vector3.ONE * e)
		var t := Transform3D(base, p + Vector3.UP * bond)
		corps.global_transform = t
		queue.global_transform = t * Transform3D(Basis(Vector3.RIGHT, 0.30 * sin(g + 1.2) + 0.1) * Basis(Vector3.UP, 0.35 * sin(g * 0.5)), Vector3(0, 0.27, -0.22))
		for i in 4:
			var avant := i < 2
			var x := -0.055 if i % 2 else 0.055
			var angle := (0.95 * sin(g + (0.0 if avant else 2.5) + (0.45 if i % 2 else 0.0))) * allure
			angle = lerpf(angle, -1.1 if avant else 1.2, smoothstep(0.0, 0.35, saute))
			pattes[i].global_transform = t * Transform3D(Basis(Vector3.RIGHT, angle), Vector3(x, 0.245, 0.10 if avant else -0.18)))
	_grains(b + dir * 1.7 + Vector3.UP * 0.8, 40, 0.45, 0.7, fin - 0.30, 0.45, 0.055, dir * 1.6 + Vector3.UP * 0.6, 0.9, 2.0, 0.22)


## L'éventail appelle la tempête, puis trois vagues de sable balaient les couloirs.
func _tempete_de_sable() -> void:
	_charger(im(fiche.charge), depart)
	# Mili au cœur de la trombe.
	_tourbillon(la, TROMBE, im(7), depart + 0.16, 0.95, 1.45, 3.1)
	_sol(la, Vector2(3.4, 3.4), 0, im(6), impact + 0.5, {"rayon": 1.45, "vitesse": 3.0})
	for i in 5:
		_spirale(la, 1.35, 0.70, 0.1, 2.7, 1.8, i * TAU / 5.0, 0.36 if i % 2 else 0.22, im(8) + 0.05 * i, im(15), 0.45, 0.7 if i % 2 else 0.15)
	_grains(la, 60, 1.3, 2.2, im(8), 0.75, 0.05, Vector3.UP * 1.2, 0.0, 0.0, 0.30, "ronde")
	_lot("ronde", "carre", "grain").reglages = {"centre": la, "rotation": 9.0, "aspire": 0.5}
	_tourbillon(la + dir * 0.3, SOUFFLE, depart - 0.03, depart + 0.42, 0.4, 1.8, 1.1)
	eclairs.append([depart, 2.2, la])
	# Chaque couloir : ses cases vraiment touchées, dans l'ordre.
	var couloirs := {}
	for c in cases:
		var v: Vector3 = c - ici
		var k := roundi(v.dot(cote))
		if not couloirs.has(k):
			couloirs[k] = []
		couloirs[k].append([v.dot(dir), c])
	const PAR_CASE := 0.15
	for k in couloirs:
		var liste: Array = couloirs[k]
		liste.sort_custom(func(x, y): return x[0] < y[0])
		var premier: float = liste[0][0]
		var dernier: float = liste[-1][0]
		var axe: Vector3 = ici + cote * float(k)
		for c in liste:
			var quand: float = impact + PAR_CASE * c[0]
			_sol(c[1], Vector2.ONE, 2, quand - 0.05, impact + duree - 0.05, {"vitesse": 7.0})
			_tourbillon(c[1], SOUFFLE, quand, quand + 0.42, 0.25, 0.85, 0.95)
			_poussiere(c[1] + Vector3.UP * 0.25, 4, 0.30, quand, 0.85, Vector2(0.45, 1.15), dir * 1.3 + Vector3.UP * 0.7, 0.4, true, 0.05)
			_grains(c[1] + Vector3.UP * 0.2, 14, 0.4, 1.3, quand, 0.55, 0.055, dir * 4.6 + Vector3.UP * 1.0, 0.4, 2.5, 0.12)
			_gerbe(c[1] + Vector3.UP * 0.1, 3, 0.8, 3.0, quand, 0.13, dir * 1.3)
		# Deux vagues par couloir : la grande, puis son écho.
		for echo in 2:
			var debut: float = impact + PAR_CASE * (premier - 1.15) + 0.20 * echo
			var fin: float = impact + PAR_CASE * (dernier + 0.9) + 0.26 * echo
			var haut := (1.75 if k == 0 else 1.50) * (1.0 - 0.38 * echo)
			var n := _noeud(Maillages.obtenir("vague"), _matiere("vague", {"debut": debut, "fin": fin, "graine": hasard.randf(), "haut": haut}))
			suivis.append(func():
				var s := clampf((temps - debut) / (fin - debut), 0.0, 1.0)
				var x := lerpf(premier - 1.0, dernier + 0.45, s)
				n.global_transform = Transform3D(Basis(Vector3.UP.cross(dir), Vector3.UP, dir), axe + dir * x + Vector3.UP * 0.02))
		_tourbillon(axe + dir * dernier, TROMBE, impact + PAR_CASE * dernier, impact + PAR_CASE * dernier + 0.85, 0.28, 0.75, 2.3)
		for i in 3:
			_ruban(range(33).map(func(j):
				var u: float = j / 32.0
				return axe + dir * lerpf(premier - 1.3, dernier + 1.1, u) + cote * 0.28 * sin(u * 9.0 + i * 2.0 + k) + Vector3.UP * (0.45 + 0.50 * i + 0.16 * sin(u * 7.0 + i))),
				0.40 if i % 2 else 0.24, impact - 0.14 + 0.05 * i, PAR_CASE * (dernier - premier + 2.4), 0.55, 0.3 + 0.25 * i,
				func(u): return (Vector3.UP + cote * sin(u * 8.0 + i)).normalized())
	eclairs.append([impact, 3.2, ici + dir])


## Un grain de grès part vers l'ennemi ; le sable remonte le bras de Mili et durcit en plaques.
func _peau_de_gres() -> void:
	_charger(im(2), depart)
	var vol := impact - depart
	var lot := _lot("projectiles", "caillou", "roche", {"pose": 1.0, "ardeur": 1.2})
	var j := _ajouter(lot, Transform3D(Basis(), la - Vector3.UP * 9.0), Color.BLACK, Color(depart - 0.03, vol + 0.08, 0.0, 0.4))
	suivis.append(func():
		if temps >= depart - 0.05 and temps < impact + 0.10:
			var s := clampf((temps - depart) / vol, 0.0, 1.0)
			_place("projectiles", j, Transform3D(Basis(Vector3.ONE.normalized(), temps * 26.0).scaled(Vector3(0.26, 0.34, 0.24)),
				(la + Vector3.UP * 1.15 + dir * 0.5).lerp(ici + Vector3.UP * 1.0, s) + Vector3.UP * 0.35 * sin(PI * s))))
	_ruban(range(25).map(func(i):
		var s: float = i / 24.0
		return (la + Vector3.UP * 1.15 + dir * 0.5).lerp(ici + Vector3.UP * 1.0, s) + Vector3.UP * 0.35 * sin(PI * s)),
		0.34, depart, vol, 0.8, 0.8, func(_u): return Vector3.UP)
	_choc(ici, impact, 1.0, 0.65, 11)
	# Le sable monte du sol vers l'avant-bras.
	_sol(la, Vector2(2.8, 2.8), 0, im(3), impact + duree - 0.1, {"rayon": 1.2, "vitesse": 4.0})
	for i in 5:
		_spirale(la, 1.0, 0.42, 0.05, 1.55, 1.35, i * TAU / 5.0, 0.28 if i % 2 else 0.17, im(5) + 0.05 * i, im(13), 0.5, 0.75 if i % 2 else 0.3)
	_grains(la, 46, 1.0, 0.5, im(5), 0.8, 0.055, Vector3.UP * 2.0, 0.0, 0.0, 0.35, "ronde")
	_lot("ronde", "carre", "grain").reglages = {"centre": la, "rotation": 6.5, "aspire": 1.2}
	# Plaques en orbite, aspirées par le bras, puis un éclat quand tout se fige.
	var orbite := _lot("orbite", "plaque", "roche", {"pose": 1.0, "ardeur": 1.3})
	var fige := impact + 0.30
	for i in 8:
		var q := _ajouter(orbite, Transform3D(Basis(), la - Vector3.UP * 9.0), Color.BLACK, Color(im(6) + 0.03 * i, fige - im(6) + 0.15, 0.0, hasard.randf()))
		suivis.append(func():
			if temps > fige + 0.35:
				return
			var s := smoothstep(impact - 0.05 + 0.02 * i, fige + 0.02 * i, temps)
			var g := i * TAU / 8.0 + temps * 5.5
			var v := Vector3(cos(g), 0, sin(g))
			var but := _os("FX_Paume_L").origin.lerp(_os("mixamorig_LeftForeArm").origin, (i % 4) / 3.0)
			var p := (la + v * 0.85 + Vector3.UP * (0.35 + 0.17 * i * smoothstep(im(6), impact, temps) + 0.05 * sin(temps * 6.0 + i))).lerp(but, s)
			var e := 0.34 * (1.0 - 0.55 * s)
			_place("orbite", q, Transform3D(Basis(v.cross(Vector3.UP) * e, Vector3.UP * e, v * e), p)))
	if is_instance_valid(lanceur) and lanceur.rig:
		GresTenu.poser(lanceur, porteur, im(9) / vitesse)
	var halo := _lueur(la, HALO, fige - 0.05, 0.40, Vector2(0.5, 1.4), Vector3.ZERO, "bras")
	suivis.append(func():
		if temps < fige + 0.6:
			_place("bras", halo, Transform3D(Basis(), _os("FX_Paume_L").origin.lerp(_os("mixamorig_LeftForeArm").origin, 0.5) + camera.global_basis.z * 0.25)))
	_tourbillon(la, SOUFFLE, fige - 0.02, fige + 0.45, 0.35, 1.25, 0.8)
	_poussiere(la + Vector3.UP * 0.15, 8, 0.5, fige - 0.02, 0.7, Vector2(0.35, 0.95), Vector3.UP * 0.4, 1.3)
	eclairs.append([impact, 1.5, ici])
	eclairs.append([fige, 2.4, la])
