extends RefCounted
## Maillages de sable et de grès partagés entre tous les lancers, construits une seule fois.

static var cache := {}


static func obtenir(nom: String) -> Mesh:
	if not cache.has(nom):
		match nom:
			"carre":
				var m := QuadMesh.new()
				m.size = Vector2.ONE
				cache[nom] = m
			"voile": cache[nom] = _voile()
			"vague": cache[nom] = _vague()
			"lame": cache[nom] = _lame()
			"caillou": cache[nom] = _caillou(0.0)
			"plaque": cache[nom] = _plaque()
			"fennec_corps": cache[nom] = _fennec_corps()
			"fennec_queue": cache[nom] = _boudins([[[0, 0, 0, .03, .03], [0, .05, -.10, .080, .080], [0, .12, -.24, .125, .125], [0, .17, -.38, .115, .115], [0, .19, -.50, .055, .055], [0, .19, -.58, .004, .004]]])
			"fennec_patte": cache[nom] = _boudins([[[0, .04, 0, .050, .068], [0, -.05, -.01, .042, .052], [0, -.12, -.03, .026, .028], [0, -.195, -.005, .023, .024], [0, -.225, .02, .028, .038], [0, -.24, .03, .004, .006]]])
	return cache[nom]


## Cylindre unité : UV.x autour, UV.y = 0 en haut.
static func _voile() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grille(st, 36, 14, func(u: float, v: float) -> Array:
		return [Vector3(cos(u * TAU), v, sin(u * TAU)), Vector2(u, 1.0 - v)])
	return st.commit()


## Vague en rouleau, avance vers +Z : UV.y = 0 au pied, 1 à la crête.
static func _vague() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grille(st, 22, 12, func(u: float, v: float) -> Array:
		var g := lerpf(-0.35, 2.35, v)
		var creux := 0.16 * pow(absf(u * 2.0 - 1.0), 2.0)
		return [Vector3((u - 0.5) * 1.12, v * 0.55 + 0.45 * sin(minf(g, PI) * 0.5) * v, -0.42 * cos(g * 0.5) + 0.52 * v * v * v - creux), Vector2(u, v)])
	st.generate_normals()
	return st.commit()


## Lame de vent : croissant vertical, pointes en arrière. UV.x d'une pointe à l'autre, UV.y en travers.
static func _lame() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grille(st, 26, 4, func(u: float, v: float) -> Array:
		var g := lerpf(-1.25, 1.25, u)
		var large := 0.42 * pow(cos(g / 1.25 * PI * 0.5), 0.7)
		var r := 1.0 - large * (1.0 - v)
		return [Vector3(sin(g) * 1.0, 0.0, cos(g) * r - 0.62 + 0.10 * sin(v * PI)) + Vector3.UP * 0.16 * sin(v * PI), Vector2(u, v)])
	return st.commit()


static func _grille(st: SurfaceTool, n: int, m: int, point: Callable) -> void:
	for i in n:
		for j in m:
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p: Array = point.call(float(i + k[0]) / n, float(j + k[1]) / m)
				st.set_uv(p[1])
				st.add_vertex(p[0])


## Éclat de grès à arêtes franches.
static func _caillou(graine: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anneaux := []
	for a: Array in [[-0.50, 0.30], [-0.22, 0.50], [0.20, 0.46], [0.50, 0.20]]:
		var tour := []
		for i in 6:
			var g: float = i * TAU / 6.0 + a[0] * 0.5
			var r: float = a[1] * (0.84 + 0.30 * sin(i * 2.7 + a[0] * 9.0 + graine))
			tour.append(Vector3(cos(g) * r, a[0] + 0.07 * sin(i * 3.9 + graine), sin(g) * r))
		anneaux.append(tour)
	for a in 3:
		for i in 6:
			var j := (i + 1) % 6
			for p in [anneaux[a][i], anneaux[a + 1][i], anneaux[a + 1][j], anneaux[a][i], anneaux[a + 1][j], anneaux[a][j]]:
				st.add_vertex(p)
	for i in range(1, 5):
		for p in [anneaux[3][0], anneaux[3][i + 1], anneaux[3][i], anneaux[0][0], anneaux[0][i], anneaux[0][i + 1]]:
			st.add_vertex(p)
	return st.commit()


## Plaque de grès : hexagone bombé, biseauté, épais. Face visible vers +Z.
static func _plaque() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anneau := func(r: float, z: float) -> Array:
		var l := []
		for i in 6:
			var g := (i + 0.5) * TAU / 6.0
			var q := r * (1.0 + 0.10 * sin(i * 2.9))
			l.append(Vector3(cos(g) * q * 0.5, sin(g) * q * 0.5, z - 0.10 * absf(cos(g)) * q))
		return l
	var couches := [anneau.call(0.96, -0.12), anneau.call(1.0, 0.04), anneau.call(0.74, 0.16)]
	for a in 2:
		for i in 6:
			var j := (i + 1) % 6
			for p in [couches[a][i], couches[a + 1][j], couches[a + 1][i], couches[a][i], couches[a][j], couches[a + 1][j]]:
				st.add_vertex(p)
	for i in 6:
		for p in [Vector3(0.03, -0.02, 0.20), couches[2][i], couches[2][(i + 1) % 6]]:
			st.add_vertex(p)
	return st.commit()


## Tubes lissés : chaque boudin est une suite [x, y, z, demi-largeur, demi-hauteur].
static func _boudins(liste: Array) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const COTES := 10
	for b in liste:
		var anneaux := []
		for i in b.size():
			var p := Vector3(b[i][0], b[i][1], b[i][2])
			var avant: Array = b[maxi(i - 1, 0)]
			var apres: Array = b[mini(i + 1, b.size() - 1)]
			var axe := Vector3(apres[0] - avant[0], apres[1] - avant[1], apres[2] - avant[2]).normalized()
			var x := Vector3.RIGHT
			x = (x - axe * x.dot(axe)).normalized()
			var y := axe.cross(x)
			var tour := []
			for k in COTES:
				var g := k * TAU / COTES
				tour.append(p + x * cos(g) * b[i][3] + y * sin(g) * b[i][4])
			anneaux.append(tour)
		for i in b.size() - 1:
			for k in COTES:
				var l := (k + 1) % COTES
				for p in [anneaux[i][k], anneaux[i + 1][k], anneaux[i + 1][l], anneaux[i][k], anneaux[i + 1][l], anneaux[i][l]]:
					st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Corps du fennec, museau vers +Z, pattes et queue à part.
static func _fennec_corps() -> Mesh:
	var liste := [
		# tronc
		[[0, .24, -.27, .02, .02], [0, .250, -.23, .080, .082], [0, .250, -.10, .078, .078], [0, .25, .03, .088, .100], [0, .285, .10, .082, .100], [0, .33, .15, .070, .080], [0, .37, .18, .03, .03]],
		# tête ronde, museau court et fin
		[[0, .44, .07, .02, .02], [0, .445, .10, .115, .100], [0, .440, .17, .145, .118], [0, .420, .24, .118, .098], [0, .392, .30, .060, .054], [0, .375, .365, .034, .030], [0, .370, .415, .022, .018], [0, .370, .428, .004, .004]],
	]
	for c in [-1.0, 1.0]:
		# joue, puis grande oreille en cuillère
		liste.append([[c * .09, .41, .15, .02, .02], [c * .135, .395, .14, .050, .045], [c * .205, .360, .09, .004, .006]])
		liste.append([[c * .070, .48, .13, .050, .028], [c * .115, .57, .115, .092, .030], [c * .170, .68, .09, .098, .026], [c * .215, .78, .065, .062, .016], [c * .240, .86, .045, .004, .004]])
	return _boudins(liste)
