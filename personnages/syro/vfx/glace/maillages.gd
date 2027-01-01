extends RefCounted
## Maillages de glace partagés entre tous les lancers, construits une seule fois.
## UV.x = position en travers de la facette (0 et 1 : arêtes), UV2.x = numéro de facette.

static var cache := {}


static func obtenir(nom: String) -> Mesh:
	if not cache.has(nom):
		match nom:
			"cristal": cache[nom] = _fut([[0.0, 0.80], [0.58, 1.0]], Vector3(0.20, 1.0, 0.10))
			"os": cache[nom] = _fut([[0.0, 0.50], [0.20, 1.0], [0.78, 0.86]], Vector3(0.0, 1.04, 0.0))
			"eclat": cache[nom] = _fut([[0.0, 0.05], [0.42, 1.0]], Vector3(0.3, 1.0, 0.0), 3, 0.5)
			"faux": cache[nom] = _croissant(0.0, 1.95, false)
			"lune": cache[nom] = _croissant(-1.45, 1.45, true)
			"cercueil": cache[nom] = _cercueil()
			"carre": cache[nom] = _carre()
			"voile": cache[nom] = _voile()
	return cache[nom]


static func _triangle(st: SurfaceTool, points: Array, uv: Array, face: int) -> void:
	for i in 3:
		st.set_uv(uv[i])
		st.set_uv2(Vector2(face, 0))
		st.add_vertex(points[i])


## Prisme à facettes : anneaux [hauteur, rayon], puis une pointe décalée.
static func _fut(anneaux: Array, pointe: Vector3, cotes := 6, bas := 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coin := func(a: int, i: int) -> Vector3:
		var g := (i % cotes) * TAU / cotes + 0.3 + 0.14 * sin(i % cotes * 2.3)
		var r: float = anneaux[a][1] * (1.0 + 0.10 * sin((i % cotes) * 4.1 + a))
		return Vector3(cos(g) * r, anneaux[a][0] - bas, sin(g) * r)
	for i in cotes:
		for a in anneaux.size() - 1:
			var p := [coin.call(a, i), coin.call(a, i + 1), coin.call(a + 1, i + 1), coin.call(a + 1, i)]
			_triangle(st, [p[0], p[1], p[2]], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], i + a * 7)
			_triangle(st, [p[0], p[2], p[3]], [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)], i + a * 7)
		var d := anneaux.size() - 1
		_triangle(st, [coin.call(d, i), coin.call(d, i + 1), pointe - Vector3(0, bas, 0)],
			[Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)], i + 31)
	return st.commit()


## Lame en croissant : tranchant dehors, arête épaisse au milieu, creux dedans.
static func _croissant(debut: float, fin: float, lune: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 18
	var coupe := func(i: int) -> Array:
		var u := float(i) / N
		var g := lerpf(debut, fin, u)
		var large := 0.40 * pow(sin(PI * clampf(u, 0.0, 1.0)), 0.75) if lune else 0.46 * pow(1.0 - u, 0.72) * smoothstep(-0.25, 0.12, u)
		# Un tranchant ébréché, comme une plaque de glace taillée à la pelle.
		var dent := 1.0 + (0.035 if i % 2 else -0.02) * (1.0 - absf(u * 2.0 - 1.0))
		var points := []
		for k in [[0.0, 0.0], [0.42, 0.075], [1.0, 0.0], [0.42, -0.075]]:
			var r: float = dent - large * k[0]
			var e: float = k[1] * (0.25 + 2.2 * large)
			points.append(Vector3(cos(g) * r * 0.5, (sin(g) * r + 1.0) * 0.5, e) if lune
				else Vector3(1.0 - cos(g) * r, sin(g) * r, e))
		return points
	for i in N:
		var a: Array = coupe.call(i)
		var b: Array = coupe.call(i + 1)
		for k in 4:
			var j := (k + 1) % 4
			var f := k * 5 + i / 2
			_triangle(st, [a[k], a[j], b[j]], [Vector2(0.0, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5)] if k in [0, 3] else [Vector2(0.5, 0.5), Vector2(1.0, 0.5), Vector2(1.0, 0.5)], f)
			_triangle(st, [a[k], b[j], b[k]], [Vector2(0.0, 0.5), Vector2(0.5, 0.5), Vector2(0.0, 0.5)] if k in [0, 3] else [Vector2(0.5, 0.5), Vector2(1.0, 0.5), Vector2(0.5, 0.5)], f)
	return st.commit()


## Cercueil de glace : silhouette à six pans, bords biseautés.
static func _cercueil() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contour := [Vector2(-0.30, 0), Vector2(0.30, 0), Vector2(0.50, 0.70), Vector2(0.30, 1.0), Vector2(-0.30, 1.0), Vector2(-0.50, 0.70)]
	var centre := Vector2(0, 0.55)
	for face in 2:
		var z := 0.5 if face == 0 else -0.5
		for i in 6:
			var a: Vector2 = contour[i]
			var b: Vector2 = contour[(i + 1) % 6]
			var ai := centre + (a - centre) * 0.80
			var bi := centre + (b - centre) * 0.80
			var k := i + face * 12
			_triangle(st, [Vector3(centre.x, centre.y, z), Vector3(ai.x, ai.y, z), Vector3(bi.x, bi.y, z)],
				[Vector2(0.5, 0), Vector2(0, 0), Vector2(0, 0)], 40 + face)
			_triangle(st, [Vector3(ai.x, ai.y, z), Vector3(a.x, a.y, z * 0.55), Vector3(b.x, b.y, z * 0.55)],
				[Vector2(0.5, 0), Vector2(0, 0), Vector2(0, 0)], k)
			_triangle(st, [Vector3(ai.x, ai.y, z), Vector3(b.x, b.y, z * 0.55), Vector3(bi.x, bi.y, z)],
				[Vector2(0.5, 0), Vector2(0, 0), Vector2(0.5, 0)], k)
	for i in 6:
		var a: Vector2 = contour[i]
		var b: Vector2 = contour[(i + 1) % 6]
		var p := [Vector3(a.x, a.y, 0.275), Vector3(b.x, b.y, 0.275), Vector3(b.x, b.y, -0.275), Vector3(a.x, a.y, -0.275)]
		_triangle(st, [p[0], p[1], p[2]], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)], 60 + i)
		_triangle(st, [p[0], p[2], p[3]], [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)], 60 + i)
	return st.commit()


static func _carre() -> Mesh:
	var m := QuadMesh.new()
	m.size = Vector2.ONE
	return m


static func _voile() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TOURS := 32
	const ETAGES := 10
	for i in TOURS:
		for j in ETAGES:
			var c := []
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				c.append(Vector2(float(i + k[0]) / TOURS, float(j + k[1]) / ETAGES))
			for v: Vector2 in c:
				st.set_uv(Vector2(v.x, 1.0 - v.y))
				st.add_vertex(Vector3(cos(v.x * TAU), v.y, sin(v.x * TAU)))
	return st.commit()
