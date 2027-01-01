extends Node3D
## Sorts de Syro en vraie glace 3D. Même interface que rang_fx/sort_combat.gd :
## une instance par lancer, purement visuelle, aucune règle n'en dépend.
## Tous les temps sont ceux du clip à 30 images/s ; `im(30)` = image 30.

const Maillages = preload("res://personnages/syro/vfx/glace/maillages.gd")
const DOSSIER := "res://personnages/syro/vfx/glace/"
const MENTHE := Vector3(0.35, 1.0, 0.82)
const FROID := Vector3(0.40, 0.82, 1.0)

## Créature invoquée, cachée jusqu'à ce que la glace la libère.
var creature: EntiteVue
var camera: Camera3D
var lanceur: EntiteVue
var cible: EntiteVue
var fiche: Dictionary
var cle := ""
var temps := 0.0
var impact := 0.0
var depart := 0.0
var duree := 2.0
var vitesse := 1.0

var ici := Vector3.ZERO     # case visée
var la := Vector3.ZERO      # case de Syro
var dir := Vector3.FORWARD  # de Syro vers la case
var vers_oeil := Vector3.BACK
var lampe := OmniLight3D.new()
var eclairs: Array = []     # [instant, énergie, position]
var lots := {}
var matieres: Array[ShaderMaterial] = []
var suivis: Array[Callable] = []
var hasard := RandomNumberGenerator.new()
var revele := -1.0
var sillage: ImmediateMesh
var traces: Array = []
var sillage_de := Vector2(-1, -1)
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
	duree = fiche.get("duree", 2.0)
	ici = position_case
	la = origine
	dir = (ici - la) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.01 else acteur.global_basis.z.normalized()
	vers_oeil = (cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	hasard.seed = hash(id)
	process_priority = 80
	lampe.light_color = Color(0.45, 0.80, 1.0)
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
	# Le geste suit la cadence du combat, puis la glace prend son temps.
	temps += delta * (minf(vitesse, 1.1) if temps >= impact else vitesse)
	if temps >= impact + duree:
		queue_free()
		return
	for m in matieres:
		m.set_shader_parameter("t", temps)
	for f in suivis:
		f.call()
	_suivre_sillage()
	var force := 0.0
	for e in eclairs:
		var a: float = temps - e[0]
		if a >= 0.0:
			var k: float = e[1] * exp(-a * 3.2) * smoothstep(0.0, 0.04, a)
			if k > force:
				force = k
				lampe.global_position = e[2] + Vector3.UP * 0.9
	lampe.light_energy = force
	if revele >= 0.0 and temps >= revele:
		_liberer()


func _exit_tree() -> void:
	_liberer()


func _liberer() -> void:
	revele = -1.0
	if is_instance_valid(creature):
		creature.show()
		# Elle se libère elle-même : sa sortie commence pendant que la glace casse.
		if creature.lecteur and creature.lecteur.has_animation("apparition"):
			creature.jouer_action("apparition",0.0)
			creature.lecteur.seek(0.0,true)
	creature = null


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
	m.render_priority = {"sol": -2, "cristal": 1, "eclat": 2, "voile": 3, "trainee": 3, "brume": 4, "lueur": 5}[shader]
	matieres.append(m)
	return m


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


## Repère dont l'axe Y suit `axe` (longueur comprise), rayon r en travers.
func _repere(pied: Vector3, axe: Vector3, r: float, tour := 0.0, plat := 1.0) -> Transform3D:
	var y := axe.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized().rotated(y, tour)
	return Transform3D(Basis(x * r, axe, x.cross(y) * r * plat), pied)


## Un cristal : pied, axe, hauteur, rayon, naissance, mort.
func _cristal(pied: Vector3, axe: Vector3, h: float, r: float, naissance: float, mort: float, o := {}) -> void:
	var lot: Dictionary = o.get("lot", _lot("cristaux", "cristal", "cristal"))
	_ajouter(lot, _repere(pied - axe.normalized() * 0.06, axe.normalized() * h, r, o.get("tour", hasard.randf() * TAU), o.get("plat", 0.8)),
		Color(o.get("givre", 1.0), o.get("courbe", 0.0), o.get("tremble", 0.0), o.get("lueur", 0.15)),
		Color(naissance, o.get("pousse", 0.16), mort, hasard.randf()))
	if o.get("casse", true):
		_gerbe(pied + axe.normalized() * h * 0.45, 2 + int(h * 2.2), 1.5, 1.6, mort, 0.07 + 0.09 * h, 0.75, h * 0.35)


## Couronne de cristaux qui percent le sol, plus bas devant la caméra pour ne pas cacher la cible.
func _bouquet(centre: Vector3, n: int, rayon: Vector2, hauteur: Vector2, naissance: float, mort: float, penche := 0.5, o := {}) -> void:
	var a0 := hasard.randf() * TAU
	for i in n:
		var g := a0 + (i + hasard.randf_range(-0.28, 0.28)) * TAU / n
		var v := Vector3(cos(g), 0, sin(g))
		var devant := clampf(v.dot(vers_oeil), 0.0, 1.0)
		var h := hasard.randf_range(hauteur.x, hauteur.y) * (1.0 - 0.52 * devant)
		var r := hasard.randf_range(rayon.x, rayon.y)
		_cristal(centre + v * r, Vector3.UP + v * penche * hasard.randf_range(0.7, 1.25), h, h * 0.105 + 0.045,
			naissance + hasard.randf() * 0.09, mort + hasard.randf() * 0.16, o)


## Éclats projetés depuis un point.
func _gerbe(centre: Vector3, n: int, v: float, haut: float, naissance: float, taille := 0.16, vie := 0.9, rayon := 0.1) -> void:
	var lot := _lot("eclats", "eclat", "eclat")
	for i in n:
		var g := hasard.randf() * TAU
		var d := Vector3(cos(g), 0, sin(g))
		var vit := d * v * hasard.randf_range(0.35, 1.2) + Vector3.UP * haut * hasard.randf_range(0.4, 1.3)
		var l := taille * hasard.randf_range(0.6, 1.5)
		_ajouter(lot, _repere(centre + d * rayon * hasard.randf() + Vector3.UP * hasard.randf_range(-rayon, rayon), Vector3.UP * l, l * 0.34, g),
			Color(vit.x, vit.y, vit.z, 7.5), Color(naissance + hasard.randf() * 0.05, vie * hasard.randf_range(0.75, 1.25), hasard.randf_range(5.0, 15.0), hasard.randf()))


func _brume(centre: Vector3, n: int, rayon: float, naissance: float, vie: float, taille: Vector2, derive: Vector3, pousse := 0.0, neige := false, etale := 0.15) -> void:
	var lot := _lot("brume", "carre", "brume")
	for i in n:
		var g := (i + hasard.randf()) * TAU / n
		var d := Vector3(cos(g), 0, sin(g))
		var v := derive * hasard.randf_range(0.6, 1.3) + d * pousse * hasard.randf_range(0.6, 1.3)
		var e := hasard.randf_range(0.75, 1.25)
		_ajouter(lot, Transform3D(Basis(), centre + d * rayon * hasard.randf_range(0.3, 1.0)),
			Color(v.x, v.y, v.z, hasard.randf() * 0.98 + (1.0 if neige else 0.0)),
			Color(naissance + hasard.randf() * etale, vie * hasard.randf_range(0.8, 1.2), taille.x * e, taille.y * e))


enum { FLOCON, HALO, ETOILE, POINT }

func _lueur(pos: Vector3, forme: int, naissance: float, vie: float, taille: Vector2, derive := Vector3.ZERO, lot := "lueurs") -> int:
	return _ajouter(_lot(lot, "carre", "lueur"), Transform3D(Basis(), pos), Color(derive.x, derive.y, derive.z, forme + hasard.randf() * 0.98),
		Color(naissance, vie, taille.x, taille.y))


func _flocons(centre: Vector3, n: int, rayon: float, haut: float, naissance: float, vie: float, taille: Vector2, derive: Vector3, etale := 0.4, lot := "lueurs") -> void:
	for i in n:
		var g := hasard.randf() * TAU
		var p := centre + Vector3(cos(g), 0, sin(g)) * rayon * sqrt(hasard.randf()) + Vector3.UP * haut * hasard.randf()
		_lueur(p, FLOCON if i % 3 else POINT, naissance + hasard.randf() * etale, vie * hasard.randf_range(0.7, 1.3),
			taille * hasard.randf_range(0.6, 1.3) * (1.0 if i % 3 else 0.35), derive * hasard.randf_range(0.5, 1.4) + Vector3(hasard.randf_range(-0.3, 0.3), 0, hasard.randf_range(-0.3, 0.3)), lot)


## Givre dessiné sur le sol.
func _sol(centre: Vector3, taille: Vector2, forme: int, debut: float, fin: float, reglages := {}) -> void:
	var n := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = taille
	n.mesh = m
	var tous := {"forme": forme, "debut": debut, "fin": fin, "taille": taille, "graine": hasard.randf()}
	tous.merge(reglages, true)
	n.material_override = _matiere("sol", tous)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = centre + Vector3.UP * (0.035 if forme != 4 else 0.030)
	if forme in [3]:
		n.global_basis = Basis(Vector3.UP.cross(vers_oeil), Vector3.UP, vers_oeil)
	if forme == 4:
		n.global_basis = Basis(dir, Vector3.UP, dir.cross(Vector3.UP))


func _voile(centre: Vector3, forme: int, debut: float, fin: float, bas: float, haut: float, hauteur: float, tours := 1.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = Maillages.obtenir("voile")
	n.material_override = _matiere("voile", {"forme": forme, "debut": debut, "fin": fin, "rayon_bas": bas, "rayon_haut": haut,
		"hauteur": hauteur, "tours": tours, "graine": hasard.randf() * 8.0})
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 8, 12))
	add_child(n)
	n.global_position = centre


## Position d'un os de Syro (pelle, œil, paumes) ; un point plausible sans squelette.
func _os(nom: String, decalage := Vector3.ZERO) -> Vector3:
	return _os_repere(nom) * decalage


func _os_repere(nom: String) -> Transform3D:
	if is_instance_valid(lanceur) and lanceur.rig:
		var s: Skeleton3D = lanceur.rig.squelette
		var i := s.find_bone(nom)
		if i >= 0:
			return s.global_transform * s.get_bone_global_pose(i)
	return Transform3D(Basis(), la + Vector3.UP)


## Une pièce seule dont on déplace le repère à chaque image.
func _piece(nom: String, maille: String, naissance: float, pousse: float, mort: float, suivi: Callable, o := {}) -> void:
	var lot := _lot(nom, maille, "cristal", {"opacite": o.get("opacite", 0.94), "reflet": o.get("reflet", 1.0), "fele": Vector2(mort - o.get("fele", 0.35), mort)})
	_ajouter(lot, Transform3D(Basis().scaled(Vector3.ONE * 0.001), la), Color(0.0, 0.0, 0.0, o.get("lueur", 0.5)), Color(naissance, pousse, mort, hasard.randf()))
	suivis.append(func():
		if temps >= naissance - 0.05 and temps <= mort + 0.12:
			lot.noeud.multimesh.set_instance_transform(0, suivi.call()))


## L'œil de la pelle s'allume, du froid coule de la lame.
func _charger(debut: float, fin: float) -> void:
	var oeil := _lueur(la, HALO, debut, fin - debut, Vector2(0.35, 1.05), Vector3.ZERO, "oeil")
	var etoile := _lueur(la, ETOILE, debut, fin - debut, Vector2(0.3, 1.25), Vector3.ZERO, "oeil")
	suivis.append(func():
		if temps <= fin:
			var p := _os("FX_Oeil") + camera.global_basis.z * 0.25
			for i in [oeil, etoile]:
				lots.oeil.noeud.multimesh.set_instance_transform(i, Transform3D(Basis(), p)))
	# Le froid est aspiré vers Syro, au ras du sol.
	for i in 14:
		var g := i * TAU / 14.0 + hasard.randf() * 0.4
		var d := Vector3(cos(g), 0, sin(g))
		_lueur(la + d * 1.55 + Vector3.UP * hasard.randf_range(0.1, 1.5), FLOCON, debut + hasard.randf() * (fin - debut) * 0.5, 0.42,
			Vector2(0.26, 0.10), -d * 3.1 + Vector3.UP * 0.6)
	_brume(la, 6, 0.55, debut, 0.7, Vector2(0.4, 1.0), Vector3.UP * 0.15, 0.5)


func _armer_sillage(debut: float, fin: float) -> void:
	sillage = ImmediateMesh.new()
	sillage_de = Vector2(debut, fin)
	var n := MeshInstance3D.new()
	n.mesh = sillage
	n.material_override = _matiere("trainee")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-30, -3, -30), Vector3(60, 14, 60))
	add_child(n)


func _suivre_sillage() -> void:
	if sillage == null:
		return
	const VIE := 0.26
	if temps >= sillage_de.x and temps <= sillage_de.y:
		var r := _os_repere("Pelle")
		traces.append([temps, r * Vector3(0, -0.35 if cle == "faux_de_glace" else 0.0, 0), r * Vector3(0, 0.62, 0)])
	while not traces.is_empty() and temps - traces[0][0] > VIE:
		traces.pop_front()
	sillage.clear_surfaces()
	if traces.size() < 3:
		return
	sillage.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in traces.size() * 4 - 3: # courbe lissée entre deux images
		var k := i / 4
		var u := (i % 4) / 4.0
		var q := [traces[maxi(k - 1, 0)], traces[k], traces[mini(k + 1, traces.size() - 1)], traces[mini(k + 2, traces.size() - 1)]]
		var age := clampf((temps - lerpf(q[1][0], q[2][0], u)) / VIE, 0.0, 1.0)
		for cote in [[2, 0.0], [1, 1.0]]:
			sillage.surface_set_uv(Vector2(age, cote[1]))
			sillage.surface_add_vertex((q[1][cote[0]] as Vector3).cubic_interpolate(q[2][cote[0]], q[0][cote[0]], q[3][cote[0]], u))
	sillage.surface_end()


## Choc au sol : rideau de givre, étoile, éclats, neige soulevée.
func _choc(centre: Vector3, quand: float, r: float, haut: float, force := 1.0) -> void:
	_voile(centre, 1, quand, quand + 0.52, 0.25, r, haut)
	_lueur(centre + Vector3.UP * 0.7, ETOILE, quand - 0.02, 0.34, Vector2(1.6, 4.6) * force)
	_lueur(centre + Vector3.UP * 0.6, HALO, quand - 0.02, 0.50, Vector2(1.2, 3.4) * force)
	_gerbe(centre + Vector3.UP * 0.25, int(26 * force), r * 2.0, 4.6, quand, 0.24, 1.05, 0.3)
	_brume(centre + Vector3.UP * 0.25, int(12 * force), 0.4, quand, 1.15, Vector2(0.55, 1.5), Vector3.UP * 0.45, r * 1.25)
	eclairs.append([quand, 3.4 * force, centre])


# --- Les six sorts ---

## La pelle se couvre de glace, la faux part en tournoyant et s'abat : cinq cases de pics.
func _faux_de_glace() -> void:
	_charger(im(fiche.charge), depart)
	_armer_sillage(im(15), im(25))
	_piece("lame", "faux", im(6), 0.22, depart - 0.02, func():
		var r := _os_repere("Pelle")
		var b := r.basis.orthonormalized()
		return Transform3D(Basis(b.y * 0.55, b.x * 1.25, -b.z * 1.2), r * Vector3(-0.04, 0.24, 0)), {"lueur": 0.7})
	var brise := impact + 1.12
	var debut := la + dir * 0.9 + Vector3.UP * 1.15
	var but := ici + Vector3.UP * 1.30
	_piece("lune", "lune", depart - 0.03, 0.12, brise, func():
		var s := clampf((temps - depart) / (impact - depart), 0.0, 1.0)
		var l := lerpf(1.5, 3.3, smoothstep(0.0, 0.8, s))
		var p := debut.lerp(but, s) + Vector3.UP * sin(PI * s) * 1.15
		var g := (1.0 - s * s) * -TAU * 1.5
		var secousse := 0.05 * exp(-(temps - impact) * 9.0) * sin(temps * 90.0) if temps > impact else 0.0
		var x := (-Vector3.UP).rotated(dir.cross(Vector3.UP), g + secousse)
		var y := dir.rotated(dir.cross(Vector3.UP), g + secousse)
		# Plantée au sol, ses deux cornes dépassent des pics.
		var creuse := lerpf(l, 5.2, smoothstep(0.75, 1.0, s))
		p.y += 0.95 * smoothstep(0.75, 1.0, s)
		return Transform3D(Basis(x * creuse, y * l, x.cross(y) * l * 1.3), p - y * l * 0.5), {"lueur": 0.6})
	_gerbe(ici + Vector3.UP * 0.9, 26, 3.4, 2.8, brise, 0.34, 0.95, 0.9)
	# Une avancée de glace court au sol derrière la faux.
	var loin := la.distance_to(ici)
	if loin > 1.2:
		_sol(la.lerp(ici, 0.5), Vector2(loin, 1.1), 4, depart, impact + 1.0, {"vitesse": loin / (impact - depart)})
		var x := 0.65
		while x < loin - 0.55:
			var quand := depart + (impact - depart) * x / loin
			for c in [-1.0, 1.0]:
				_cristal(la + dir * (x + hasard.randf_range(-0.1, 0.1)) + dir.cross(Vector3.UP) * c * hasard.randf_range(0.05, 0.26),
					Vector3.UP + dir * 0.55 + dir.cross(Vector3.UP) * c * 0.35, hasard.randf_range(0.38, 0.85), 0.085,
					quand, impact + 0.35 + 0.35 * x / loin, {"casse": x > loin * 0.5})
			x += 0.40
		_brume(la.lerp(ici, 0.5), 7, loin * 0.35, depart + 0.05, 0.8, Vector2(0.4, 1.0), Vector3.UP * 0.3)
	_sol(ici, Vector2(3.2, 3.2), 1, impact - 0.01, impact + duree, {"vitesse": 9.0})
	_choc(ici, impact, 2.3, 1.5, 1.25)
	_bouquet(ici, 9, Vector2(0.30, 0.44), Vector2(1.55, 2.45), impact, impact + 1.02, 0.42, {"lueur": 0.35})
	for v in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var c: Vector3 = ici + v
		_cristal(c, Vector3.UP + v * 0.42, hasard.randf_range(1.35, 1.75) * (0.72 if v.dot(vers_oeil) > 0.3 else 1.0), 0.20, impact + 0.07, impact + 1.06, {"lueur": 0.35})
		_bouquet(c, 5, Vector2(0.20, 0.38), Vector2(0.55, 1.15), impact + 0.09, impact + 1.05, 0.60)
		_brume(c + Vector3.UP * 0.2, 3, 0.3, impact + 0.08, 1.0, Vector2(0.4, 1.1), Vector3.UP * 0.4 + v * 0.5)
		_gerbe(c, 7, 1.7, 3.3, impact + 0.08, 0.17)
	_flocons(ici + Vector3.UP * 0.4, 46, 1.9, 2.6, impact + 0.15, 1.1, Vector2(0.30, 0.18), Vector3.DOWN * 0.7, 0.8)
	eclairs.append([brise, 1.6, ici])


## Huit pétales se referment sur l'allié, un cœur bat dedans, puis la fleur s'ouvre en neige.
func _conservation() -> void:
	_charger(im(fiche.charge), depart + 0.05)
	var eclot := impact + 1.05
	# Le souffle part de la paume.
	for i in 9:
		var j := _lueur(la, FLOCON if i else HALO, depart - 0.02 + i * 0.018, impact - depart + 0.10, Vector2(0.55, 0.40) if i else Vector2(0.5, 1.3), Vector3.ZERO, "souffle")
		suivis.append(func():
			var s := clampf((temps - depart - i * 0.018) / (impact - depart), 0.0, 1.0)
			var a := _os("FX_Paume_L")
			var b := ici + Vector3.UP * 1.05
			var p := a.lerp(b, s * s) + Vector3.UP * sin(PI * s) * (0.55 if la.distance_to(ici) > 0.5 else 1.1)
			p += (camera.global_basis.x * cos(temps * 22.0 + i) + Vector3.UP * sin(temps * 22.0 + i)) * 0.16 * sin(PI * s) * (1.0 if i else 0.0)
			if temps < impact + 0.15:
				lots.souffle.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(), p)))
	_sol(ici, Vector2(3.0, 3.0), 0, depart + 0.10, impact + duree, {"rayon": 1.25, "vitesse": 5.0})
	var lot := _lot("petales", "cristal", "cristal", {"opacite": 0.80, "reflet": 1.5})
	for i in 10:
		var dedans := i >= 6
		var g := i * TAU / (6.0 if not dedans else 4.0) + (0.5 if dedans else 0.0)
		var v := Vector3(cos(g), 0, sin(g))
		var h := (1.5 if dedans else 2.15) * (0.66 if v.dot(vers_oeil) > 0.25 else 1.0)
		var j := _ajouter(lot, Transform3D(), Color(0.7, 0.0, 0.0, 0.55), Color(depart + 0.06 + 0.012 * i, 0.14, eclot + 0.34 + 0.02 * i, hasard.randf()))
		suivis.append(func():
			# Grand ouvert, refermé sur l'impact, puis rouvert.
			var ferme := smoothstep(depart + 0.10, impact + 0.03, temps) - smoothstep(eclot, eclot + 0.30, temps)
			var penche := lerpf(1.15, -0.16, ferme) + 0.02 * sin(temps * 16.0) * ferme
			var r := lerpf(0.42, 0.66 if not dedans else 0.58, ferme)
			var y := (Vector3.UP * cos(penche) + v * sin(penche)) * h
			var n := (v * cos(penche) - Vector3.UP * sin(penche))
			lot.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(y.normalized().cross(n) * 0.40, y, n * 0.11), ici + v * r)))
		_gerbe(ici + v * 1.0 + Vector3.UP * 0.8, 4, 1.2, 1.8, eclot + 0.36, 0.15, 0.8, 0.3)
	# Battement du cœur.
	for i in 3:
		_lueur(ici + Vector3.UP * 1.05 + vers_oeil * 0.3, HALO, impact + 0.05 + i * 0.32, 0.36, Vector2(0.9, 2.3), Vector3.ZERO, "coeur")
	_lot("coeur", "carre", "lueur").reglages = {"teinte": MENTHE}
	_lot("vie", "carre", "lueur", {"teinte": MENTHE, "centre": ici, "rotation": 1.6})
	_flocons(ici, 34, 0.9, 0.9, impact + 0.05, 1.1, Vector2(0.34, 0.20), Vector3.UP * 1.9, 0.9, "vie")
	_voile(ici, 2, impact, impact + 0.95, 0.72, 0.60, 3.3)
	_lueur(ici + Vector3.UP * 1.0, ETOILE, impact - 0.02, 0.36, Vector2(1.2, 3.6))
	_brume(ici + Vector3.UP * 0.15, 8, 0.8, depart + 0.15, 1.0, Vector2(0.4, 1.0), Vector3.UP * 0.2, 0.5)
	_brume(ici + Vector3.UP * 0.9, 6, 0.4, eclot + 0.1, 0.8, Vector2(0.5, 1.1), Vector3.UP * 0.8, 0.8)
	_flocons(ici + Vector3.UP * 0.6, 24, 0.9, 1.6, eclot + 0.1, 0.8, Vector2(0.30, 0.15), Vector3.UP * 0.8, 0.3)
	eclairs.append([impact, 2.2, ici])
	eclairs.append([eclot, 1.5, ici])


## L'œil s'ouvre dans la glace et six mains géantes sortent de terre autour de Syro.
func _debout_les_morts() -> void:
	ici = la
	_charger(im(fiche.charge), depart + 0.35)
	_armer_sillage(im(24), im(31))
	var brise := impact + 1.55
	_sol(ici, Vector2(5.0, 5.0), 3, depart, impact + duree, {"rayon": 2.15, "vitesse": 7.5})
	_choc(ici + dir * 0.3, depart, 2.9, 1.7, 1.2)
	_voile(ici, 0, depart + 0.10, brise + 0.20, 1.55, 2.0, 2.3, 1.0)
	_voile(ici, 2, impact + 0.35, brise + 0.45, 0.80, 0.62, 4.6)
	for i in 6:
		var g := atan2(vers_oeil.z, vers_oeil.x) + (i + 0.5) * TAU / 6.0
		var v := Vector3(cos(g), 0, sin(g))
		var echelle := 1.55 * (0.70 if v.dot(vers_oeil) > 0.3 else 1.12 if v.dot(vers_oeil) < -0.3 else 1.0)
		_main(ici + v * 1.42, -v, echelle, depart + 0.08 + 0.05 * ((i * 2) % 6), brise + 0.05 * i, 1.0 if i % 2 else -1.0)
		_bouquet(ici + v * 1.50, 4, Vector2(0.22, 0.42), Vector2(0.35, 0.75), depart + 0.06 + 0.05 * ((i * 2) % 6), brise + 0.1, 0.7)
	_bouquet(ici, 11, Vector2(1.95, 2.25), Vector2(0.55, 1.05), depart + 0.16, brise + 0.05, 0.9, {"casse": false})
	# Bouclier : les éclats de ses mains tournent autour de lui.
	var lot := _lot("bouclier", "cristal", "cristal", {"opacite": 0.9, "reflet": 2.0})
	for i in 10:
		var j := _ajouter(lot, Transform3D(), Color(0.0, 0.0, 0.0, 0.6), Color(brise + 0.02 * i, 0.16, impact + duree - 0.16, hasard.randf()))
		suivis.append(func():
			var g := i * TAU / 10.0 + temps * 3.4
			var v := Vector3(cos(g), 0, sin(g))
			var r := lerpf(1.5, 0.95, smoothstep(brise, brise + 0.35, temps))
			var l := 0.62 if i % 2 else 0.84
			lot.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(v.cross(Vector3.UP) * 0.17, Vector3.UP * l, v * 0.07), ici + v * r + Vector3.UP * (0.65 + 0.12 * sin(temps * 5.0 + i * 2.0)))))
	_flocons(ici, 50, 2.0, 2.4, depart + 0.15, 1.3, Vector2(0.34, 0.20), Vector3.UP * 0.9, 1.3, "ronde")
	_lot("ronde", "carre", "lueur").reglages = {"centre": ici, "rotation": 2.6}
	_lueur(ici + Vector3.UP * 1.2, ETOILE, brise, 0.45, Vector2(1.6, 5.0))
	_brume(ici + Vector3.UP * 0.2, 12, 1.7, depart + 0.2, 1.3, Vector2(0.6, 1.5), Vector3.UP * 0.5, 0.3)
	eclairs.append([depart + 0.5, 2.6, ici])
	eclairs.append([brise, 2.8, ici])


## Une main de glace : avant-bras, quatre doigts de trois phalanges, un pouce.
func _main(pied: Vector3, vers: Vector3, e: float, naissance: float, mort: float, cote: float) -> void:
	var lot := _lot("mains", "os", "cristal", {"opacite": 0.96, "reflet": 1.3})
	var griffes := _lot("griffes", "cristal", "cristal", {"opacite": 0.96, "reflet": 1.3})
	var premier: int = lot.t.size()
	var griffe: int = griffes.t.size()
	for i in 16:
		_ajouter(lot, Transform3D(), Color(0.0, 0.0, 0.0, 0.25), Color(naissance, 0.02, mort, hasard.randf()))
	for i in 5:
		_ajouter(griffes, Transform3D(), Color(0.0, 0.0, 0.0, 0.45), Color(naissance, 0.02, mort, hasard.randf()))
	_gerbe(pied + Vector3.UP * e * 0.7, 12, 2.2, 2.4, mort, 0.26, 0.85, 0.35 * e)
	_gerbe(pied, 8, 1.6, 3.6, naissance, 0.17)
	_brume(pied + Vector3.UP * 0.1, 3, 0.3, naissance, 0.9, Vector2(0.4, 1.0), Vector3.UP * 0.5)
	var z := vers
	var x := Vector3.UP.cross(z).normalized() * cote
	suivis.append(func():
		if temps < naissance - 0.05 or temps > mort + 0.15:
			return
		var a := temps - naissance
		var k := clampf(a / 0.34, 0.0, 1.0) - 1.0
		var sort := 1.0 + 2.2 * k * k * k + 1.2 * k * k # jaillit, dépasse, retombe
		var serre := smoothstep(0.52, 0.86, a)           # les doigts se referment
		var ouvre := smoothstep(0.10, 0.34, a) * (1.0 - serre)
		var avance := 0.22 * serre - 0.10 * ouvre + 0.025 * sin(temps * 17.0 + cote)
		var haut := (Vector3.UP + z * avance).normalized()
		var fond := z - haut * z.dot(haut)
		var o := pied + haut * e * lerpf(-1.35, -0.06, sort)
		var point := func(p: Vector3) -> Vector3: return o + (x * p.x + haut * p.y + fond * p.z) * e
		var n := [premier, griffe]
		var segment := func(p: Vector3, q: Vector3, r: float, pointe := false):
			var A: Vector3 = point.call(p)
			var tr := _repere(A, point.call(q) - A, r * e, 0.4, 0.85)
			if pointe:
				griffes.noeud.multimesh.set_instance_transform(n[1], tr)
				n[1] += 1
			else:
				lot.noeud.multimesh.set_instance_transform(n[0], tr)
				n[0] += 1
		segment.call(Vector3(0, -0.15, 0), Vector3(0, 0.52, 0), 0.155)
		segment.call(Vector3(0.05, -0.1, -0.06), Vector3(0.03, 0.40, -0.05), 0.12)
		for d in 4:
			var bx := (d - 1.5) * 0.115
			var long: float = [0.88, 1.0, 0.95, 0.74][d]
			var base := Vector3(bx * 1.12, 0.80, 0.0)
			segment.call(Vector3(bx * 0.62, 0.42, 0.0), base, 0.082)
			var angle := -0.28 * ouvre + 0.35 * serre + 0.05
			var p := base
			for s in 3:
				angle += (0.16 * ouvre + 0.62 * serre + 0.16) * (1.0 if s else 0.5)
				var l := [0.27, 0.20, 0.26][s] * long as float
				var q := p + Vector3(bx * (1.5 * ouvre + 0.25) * l, cos(angle) * l, sin(angle) * l)
				segment.call(p, q, [0.062, 0.054, 0.050][s], s == 2)
				p = q
		var t0 := Vector3(0.17, 0.46, 0.03)
		var t1 := t0 + Vector3(0.17 - 0.05 * serre, 0.16, 0.05 + 0.12 * serre)
		segment.call(Vector3(0.06, 0.36, 0.0), t0, 0.078)
		segment.call(t0, t1, 0.066)
		segment.call(t1, t1 + Vector3(0.10 - 0.20 * serre, 0.20, 0.05 + 0.10 * serre), 0.052, true))


## Le cercueil de glace sort du sol, tremble, se fend et vole en éclats.
func _invocation_decongele() -> void:
	_charger(im(fiche.charge), depart + 0.2)
	_armer_sillage(im(15), im(22))
	_choc(la + dir * 0.45, depart, 0.95, 0.55, 0.45)
	var loin := la.distance_to(ici)
	_sol(la.lerp(ici, 0.5), Vector2(loin, 1.1), 4, depart, impact + 1.3, {"vitesse": loin / 0.22})
	var brise := impact + 0.78
	revele = impact + 0.10
	_sol(ici, Vector2(4.2, 4.2), 2, depart + 0.18, impact + duree, {"rayon": 1.75, "vitesse": 8.0})
	var face := (vers_oeil * 0.75 - dir * 0.45).normalized()
	_piece("cercueil", "cercueil", depart + 0.16, 0.01, brise, func():
		var s := clampf((temps - depart - 0.16) / (impact - depart - 0.10), 0.0, 1.0)
		var k := s - 1.0
		var monte := 1.0 + 2.2 * k * k * k + 1.2 * k * k
		var peur := smoothstep(impact + 0.25, brise, temps)
		var b := Basis(Vector3.UP.cross(face), Vector3.UP, face).rotated(face, 0.05 + 0.035 * peur * sin(temps * 74.0)).rotated(Vector3.UP, 0.03 * peur * sin(temps * 61.0))
		return Transform3D(b * Basis.from_scale(Vector3(1.42, 2.55, 0.95)), ici + Vector3.UP * lerpf(-2.7, -0.12, monte)), {"opacite": 0.66, "lueur": 0.35, "reflet": 1.4, "fele": 0.62})
	# Le sol se soulève autour.
	for i in 4:
		_gerbe(ici, 9, 1.7, 3.4, depart + 0.18 + i * 0.07, 0.20, 0.9, 0.45)
	_brume(ici + Vector3.UP * 0.1, 12, 0.7, depart + 0.18, 1.1, Vector2(0.5, 1.35), Vector3.UP * 0.5, 0.9)
	_bouquet(ici, 9, Vector2(0.72, 0.92), Vector2(0.75, 1.55), impact - 0.08, brise + 0.05, 0.75, {"lueur": 0.3})
	eclairs.append([impact, 2.4, ici])
	# Il casse la glace de l'intérieur.
	_choc(ici + Vector3.UP * 0.1, brise, 2.2, 1.3, 1.1)
	_gerbe(ici + Vector3.UP * 1.3, 44, 4.2, 3.6, brise, 0.40, 1.05, 0.9)
	_bouquet(ici, 8, Vector2(1.05, 1.30), Vector2(0.45, 0.95), brise, impact + duree - 0.45, 1.1)
	_flocons(ici + Vector3.UP * 0.5, 34, 1.5, 2.2, brise + 0.05, 1.0, Vector2(0.30, 0.16), Vector3.DOWN * 0.5, 0.5)


## Une pelletée de neige, un blizzard qui roule trois boules, et pouf.
func _invocation_bonhomme() -> void:
	_charger(im(fiche.charge), depart)
	_armer_sillage(im(13), im(23))
	# La pelletée vole jusqu'à la case.
	for i in 12:
		var j := _ajouter(_lot("brume", "carre", "brume"), Transform3D(Basis(), la), Color(0, 0, 0, 1.0 + hasard.randf() * 0.98),
			Color(depart - 0.04 + 0.006 * i, impact - depart + 0.10, 0.55 - 0.03 * i, 0.50 - 0.025 * i))
		suivis.append(func():
			if temps > impact + 0.2:
				return
			var s := clampf((temps - depart - 0.014 * i) / (impact - depart), 0.0, 1.0)
			var a := _os("Pelle", Vector3(0, 0.25, 0)) if s <= 0.0 else la + dir * 0.55 + Vector3.UP * 1.9
			lots.brume.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(), a.lerp(ici + Vector3.UP * 0.35, s) + Vector3.UP * sin(PI * s) * 1.25)))
	_gerbe(la + dir * 0.55 + Vector3.UP * 1.8, 12, 1.5, 1.8, depart, 0.13)
	var pouf := impact + 0.98
	revele = pouf - 0.06
	_sol(ici, Vector2(3.8, 3.8), 0, impact, impact + duree, {"rayon": 1.55, "vitesse": 5.5})
	_choc(ici, impact, 1.4, 0.7, 0.6)
	_voile(ici, 0, impact - 0.02, pouf + 0.22, 0.45, 1.35, 3.1, 1.0)
	_voile(ici, 0, impact + 0.05, pouf + 0.16, 0.25, 0.85, 2.5, 2.0)
	# Trois boules roulent et s'empilent dans la tourmente.
	for i in 3:
		var quand := impact + 0.14 + i * 0.22
		var r: float = [0.98, 0.76, 0.56][i]
		var y: float = [0.42, 0.98, 1.42][i]
		for k in 3:
			var j := _ajouter(_lot("brume", "carre", "brume"), Transform3D(Basis(), ici), Color(0, 0, 0, 1.0 + hasard.randf() * 0.98), Color(quand, pouf + 0.10 - quand, r * 0.7, r * 1.45))
			suivis.append(func():
				var s := clampf((temps - quand) / 0.20, 0.0, 1.0)
				var g := (1.0 - s) * 4.0 + i * 2.1
				var p := ici + Vector3(cos(g), 0, sin(g)) * (1.0 - s) * 1.1 + Vector3.UP * (y * s + 0.3 * (1.0 - s) + 0.4 * sin(PI * s))
				lots.brume.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(), p + camera.global_basis.z * 0.05 * k)))
		_gerbe(ici + Vector3.UP * y, 6, 1.6, 1.2, quand + 0.20, 0.12, 0.6)
	_lot("ronde", "carre", "lueur", {"centre": ici, "rotation": 7.5})
	_flocons(ici + Vector3.UP * 0.1, 64, 1.5, 2.9, impact, 0.75, Vector2(0.30, 0.26), Vector3.UP * 0.5, 0.75, "ronde")
	_bouquet(ici, 10, Vector2(0.95, 1.15), Vector2(0.45, 0.95), impact + 0.05, pouf + 0.55, 0.95)
	# Pouf : la neige retombe, le Bonhomme est là.
	_brume(ici + Vector3.UP * 0.7, 16, 0.45, pouf - 0.05, 0.85, Vector2(0.8, 1.5), Vector3.UP * 0.5, 2.1, true, 0.05)
	_voile(ici, 1, pouf, pouf + 0.55, 0.3, 2.3, 1.0)
	_lueur(ici + Vector3.UP * 0.9, ETOILE, pouf, 0.35, Vector2(1.6, 4.2))
	_gerbe(ici + Vector3.UP * 0.8, 24, 2.8, 3.4, pouf, 0.18)
	_flocons(ici + Vector3.UP * 0.8, 36, 1.9, 2.2, pouf, 0.95, Vector2(0.32, 0.18), Vector3.DOWN * 0.8, 0.3)
	eclairs.append([pouf, 2.6, ici])


## Toc, toc… Une cage de côtes de glace grelotte, puis s'ouvre d'un coup.
func _invocation_grelottant() -> void:
	_charger(im(fiche.charge), depart)
	for f in [8, 15]:
		_voile(la + dir * 0.44, 1, im(f), im(f) + 0.34, 0.08, 0.75, 0.30)
		_gerbe(la + dir * 0.44, 6, 1.1, 2.0, im(f), 0.10, 0.5)
	_armer_sillage(im(20), im(26))
	_choc(la + dir * 0.45, depart, 1.0, 0.55, 0.5)
	var loin := la.distance_to(ici)
	_sol(la.lerp(ici, 0.5), Vector2(loin, 1.1), 4, depart, impact + 1.3, {"vitesse": loin / (impact - depart)})
	var ouvre := impact + 0.92
	revele = ouvre - 0.10
	_sol(ici, Vector2(4.4, 4.4), 0, impact - 0.03, impact + duree, {"rayon": 1.8, "vitesse": 4.6})
	_lueur(ici + Vector3.UP * 0.5, ETOILE, impact - 0.02, 0.36, Vector2(1.4, 4.0))
	_gerbe(ici, 22, 2.2, 4.0, impact, 0.20)
	_brume(ici + Vector3.UP * 0.1, 10, 0.5, impact, 1.0, Vector2(0.5, 1.3), Vector3.UP * 0.4, 1.3)
	# Les côtes se recourbent au-dessus de la case.
	var lot := _lot("cotes", "cristal", "cristal", {"opacite": 0.93, "reflet": 1.6})
	for i in 11:
		var g := i * TAU / 11.0 + 0.2
		var v := Vector3(cos(g), 0, sin(g))
		var h := (2.35 if i % 2 else 1.95) * (0.66 if v.dot(vers_oeil) > 0.45 else 1.0)
		var j := _ajouter(lot, Transform3D(), Color(1.0, -8.6, 0.34, 0.35), Color(impact + 0.015 * i, 0.20, ouvre + 0.42 + 0.02 * i, hasard.randf()))
		suivis.append(func():
			var o := smoothstep(ouvre - 0.05, ouvre + 0.10, temps)
			var y := (Vector3.UP + v * lerpf(0.34, 1.30, o)).normalized()
			var n := (v - y * v.dot(y)).normalized()
			# L'axe X regarde dehors : la courbure négative ramène la pointe vers le centre.
			lot.noeud.multimesh.set_instance_transform(j, Transform3D(Basis(n * lerpf(0.17, 0.10, o), y * h, n.cross(y) * 0.17), ici + v * 0.80)))
		_gerbe(ici + v * 1.3 + Vector3.UP * 0.8, 4, 1.8, 2.2, ouvre + 0.42, 0.20, 0.8, 0.3)
	_bouquet(ici, 12, Vector2(0.85, 1.05), Vector2(0.30, 0.70), impact + 0.05, ouvre + 0.45, 0.9, {"tremble": 0.12, "casse": false})
	# Trois frissons de givre partent de la cage.
	for i in 3:
		_voile(ici, 1, impact + 0.10 + i * 0.25, impact + 0.56 + i * 0.25, 0.6, 1.9 + 0.2 * i, 0.75)
	_lueur(ici + Vector3.UP * 0.9, HALO, impact + 0.1, ouvre - impact, Vector2(1.0, 2.9))
	_lot("ronde", "carre", "lueur", {"centre": ici, "rotation": -2.2})
	_flocons(ici, 40, 1.5, 2.3, impact + 0.05, 1.0, Vector2(0.32, 0.22), Vector3.UP * 0.5, 0.9, "ronde")
	_choc(ici, ouvre, 2.3, 1.2, 0.95)
	_flocons(ici + Vector3.UP * 0.6, 30, 1.7, 2.0, ouvre, 0.95, Vector2(0.30, 0.16), Vector3.DOWN * 0.6, 0.3)
