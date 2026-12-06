extends SceneTree
## Generuje szczegółowe modele składników mikstur (ArrayMesh z kolorami wierzchołków, mnożonymi
## przez kolor składnika). Uruchom: godot --headless -s tools/godot/make_ingredient_meshes.gd

const OUT: String = "res://assets/models/ingredients/%s.res"

var _noise: FastNoiseLite = FastNoiseLite.new()


func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 1.0
	_save("sunroot", _sunroot())
	_save("silverstem", _silverstem())
	_save("moon_petal", _moon_petal())
	_save("glowmoss", _glowmoss())
	_save("ember_ash", _ember_ash())
	quit()


func _save(name: String, mesh: ArrayMesh) -> void:
	var err: int = ResourceSaver.save(mesh, OUT % name)
	print(name, " -> ", err, " aabb=", mesh.get_aabb())


func _n(p: Vector3, freq: float) -> float:
	return _noise.get_noise_3dv(p * freq)


## Siatka (rows+1)×(cols+1); f(u, v) -> [pozycja, kolor]. Kolumny zawijane, gdy wrap.
func _grid(st: SurfaceTool, rows: int, cols: int, wrap: bool, f: Callable) -> void:
	var base: int = _count
	for i in rows + 1:
		for j in cols + 1:
			var r: Array = f.call(float(i) / rows, float(j) / cols)
			st.set_color(r[1])
			st.add_vertex(r[0])
			_count += 1
	for i in rows:
		for j in cols:
			var a: int = base + i * (cols + 1) + j
			var b: int = a + 1
			var c: int = a + cols + 1
			var d: int = c + 1
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(b); st.add_index(c); st.add_index(d)

var _count: int = 0


func _begin() -> SurfaceTool:
	_count = 0
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _finish(st: SurfaceTool, flat: bool = false) -> ArrayMesh:
	if flat:
		st.deindex()
	st.generate_normals()
	return st.commit()


## Rura wzdłuż X: promień r(t, kąt), środek c(t); końce zamknięte (promień → 0 na krańcach rur).
func _tube(st: SurfaceTool, length: float, rows: int, cols: int, radius: Callable, center: Callable, color: Callable) -> void:
	_grid(st, rows, cols, true, func(u: float, v: float) -> Array:
		var a: float = v * TAU
		var r: float = radius.call(u, a)
		var c: Vector3 = center.call(u)
		var p: Vector3 = Vector3(u * length - length * 0.5, cos(a) * r, sin(a) * r) + c
		return [p, color.call(u, a, p)])


func _sunroot() -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_tube(st, 0.1, 40, 14,
		func(t: float, a: float) -> float:
			var prof: float = pow(sin(clampf(t, 0.0, 1.0) * PI * 0.5 + 0.08), 0.6) * pow(1.0 - t, 0.55)
			if t <= 0.0: return 0.0
			var bump: float = 1.0 + 0.18 * _n(Vector3(t * 6.0, cos(a), sin(a)), 1.6)
			var ring: float = 1.0 - 0.06 * pow(absf(sin(t * 38.0)), 8.0)
			return 0.017 * prof * bump * ring,
		func(t: float) -> Vector3: return Vector3(0.0, 0.007 * sin(t * PI) - 0.003, 0.004 * sin(t * 5.0)),
		func(t: float, _a: float, p: Vector3) -> Color:
			var ring: float = pow(absf(sin(t * 38.0)), 8.0)
			var k: float = 0.85 + 0.15 * _n(p, 120.0) - 0.3 * ring + 0.1 * t
			return Color(k, k * 0.95, k * 0.9))
	return _finish(st)


func _silverstem() -> ArrayMesh:
	var st: SurfaceTool = _begin()
	var nodes: Array[float] = [0.28, 0.62]
	_tube(st, 0.14, 48, 10,
		func(t: float, _a: float) -> float:
			if t <= 0.0 or t >= 1.0: return 0.0
			var r: float = 0.0075 * (1.0 - 0.3 * t)
			for n in nodes:
				r += 0.0035 * exp(-pow((t - n) * 40.0, 2.0))
			return r * minf(1.0, minf(t, 1.0 - t) * 30.0),
		func(t: float) -> Vector3: return Vector3(0.0, 0.004 * sin(t * PI), 0.0),
		func(t: float, a: float, _p: Vector3) -> Color:
			var k: float = 0.9 + 0.1 * sin(a * 5.0)
			for n in nodes:
				k -= 0.35 * exp(-pow((t - n) * 40.0, 2.0))
			return Color(k, k, k))
	# listki przy kolankach
	for i in nodes.size():
		var x: float = nodes[i] * 0.14 - 0.07
		var side: float = 1.0 if i % 2 == 0 else -1.0
		_leaf(st, Vector3(x, 0.006, 0.0), Vector3(0.6, 0.45, side * 0.7).normalized(), 0.032, 0.011)
	return _finish(st)


## Płaski, lekko wygięty listek (dwie strony) od `root` w kierunku `dir`.
func _leaf(st: SurfaceTool, root: Vector3, dir: Vector3, length: float, width: float) -> void:
	var side: Vector3 = dir.cross(Vector3.UP).normalized()
	var up: Vector3 = side.cross(dir).normalized()
	for face in [1.0, -1.0]:
		_grid(st, 8, 4, false, func(u: float, v: float) -> Array:
			var w: float = width * sin(PI * pow(u, 0.8)) * (v * 2.0 - 1.0) * face
			var p: Vector3 = root + dir * (u * length) + side * w + up * (0.006 * u * u + 0.002 * absf(v * 2.0 - 1.0) + face * 0.0004)
			var k: float = 0.8 + 0.2 * u - 0.15 * (1.0 - absf(v * 2.0 - 1.0))
			return [p, Color(k * 0.9, k, k * 0.9)])


func _moon_petal() -> ArrayMesh:
	var st: SurfaceTool = _begin()
	for face in [1.0, -1.0]:
		_grid(st, 16, 12, false, func(u: float, v: float) -> Array:
			var s: float = v * 2.0 - 1.0
			var w: float = 0.026 * sin(PI * pow(u, 0.65)) + 0.002
			var x: float = u * 0.06 - 0.03
			var y: float = 0.007 * s * s + 0.005 * sin(u * PI) - 0.003 * u * u * u + face * 0.0012
			var p: Vector3 = Vector3(x, y, s * w * face)
			var vein: float = exp(-pow(s * 9.0, 2.0)) * 0.25
			var k: float = 0.82 + 0.18 * u + 0.05 * sin(s * 14.0) - vein
			return [p, Color(k, k, minf(1.0, k + 0.08))])
	return _finish(st)


func _glowmoss() -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_grid(st, 14, 24, true, func(u: float, v: float) -> Array:
		var th: float = u * PI
		var ph: float = v * TAU
		var dir: Vector3 = Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
		var fluff: float = 1.0 + 0.22 * _n(dir, 3.5) + 0.12 * _n(dir, 9.0)
		var p: Vector3 = Vector3(dir.x * 0.034, dir.y * 0.02, dir.z * 0.03) * fluff
		p.y = maxf(p.y, -0.008)  # spłaszczony spód
		var k: float = 0.75 + 0.35 * _n(dir, 12.0)
		return [p, Color(k * 0.9, k, k * 0.9)])
	return _finish(st)


func _ember_ash() -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_grid(st, 8, 12, true, func(u: float, v: float) -> Array:
		var th: float = u * PI
		var ph: float = v * TAU
		var dir: Vector3 = Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
		var p: Vector3 = dir * 0.02 * (1.0 + 0.3 * _n(dir + Vector3(3, 1, 2), 1.4)) * Vector3(1.15, 0.8, 1.0)
		var crack: float = 1.0 - smoothstep(0.0, 0.08, absf(_n(dir, 4.0)))
		var k: float = 0.45 + 0.15 * _n(dir, 10.0)
		return [p, Color(k + crack * 0.9, k + crack * 0.35, k)])
	return _finish(st, true)
