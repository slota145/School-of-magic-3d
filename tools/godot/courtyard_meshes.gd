extends RefCounted
## Proceduralne siatki dziedzińca: bryły obrotowe (z płatkami), mur z arkadami, wieża z otworami,
## schody kręcone, płaskie wielokąty. Trójkąty zawsze zgodnie z normalną (przód = CW w Godocie).


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:  # odwróć na CW
		var t: Vector3 = b
		b = c
		c = t
		var tu: Vector2 = ub
		ub = uc
		uc = tu
	for v in [[a, ua], [b, ub], [c, uc]]:
		st.set_normal(n)
		st.set_uv(v[1])
		st.add_vertex(v[0])


static func _quad(st: SurfaceTool, p: Array, n: Vector3, uv: Array) -> void:
	_tri(st, p[0], p[1], p[2], n, uv[0], uv[1], uv[2])
	_tri(st, p[0], p[2], p[3], n, uv[0], uv[2], uv[3])


static func _begin() -> SurfaceTool:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _end(st: SurfaceTool) -> ArrayMesh:
	st.generate_tangents()
	return st.commit()


## Bryła obrotowa z profilu (r, y). Normalna = prostopadła do odcinka (dy, -dr): profil idący w górę
## po zewnętrznej stronie patrzy na zewnątrz. lobes > 0: zaokrąglone płatki z wcięciami,
## promień * (1 - depth * (1 - |sin(lobes·θ/2)|)).
static func lathe(profile: PackedVector2Array, segments: int = 48, lobes: int = 0, depth: float = 0.0,
		u_repeat: float = 8.0) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	var v_acc: PackedFloat32Array = [0.0]
	for i in range(1, profile.size()):
		v_acc.append(v_acc[i - 1] + profile[i].distance_to(profile[i - 1]) / 2.0)
	for s in segments:
		var t0: float = TAU * s / segments
		var t1: float = TAU * (s + 1) / segments
		var f0: float = 1.0 - depth * (1.0 - absf(sin(lobes * t0 * 0.5)))
		var f1: float = 1.0 - depth * (1.0 - absf(sin(lobes * t1 * 0.5)))
		var tm: float = (t0 + t1) * 0.5
		for i in profile.size() - 1:
			var a: Vector2 = profile[i]
			var b: Vector2 = profile[i + 1]
			var d: Vector2 = b - a
			var n2: Vector2 = Vector2(d.y, -d.x).normalized()
			var n: Vector3 = Vector3(n2.x * cos(tm), n2.y, n2.x * sin(tm)).normalized()
			var p: Array = [_polar(a.x * f0, t0, a.y), _polar(a.x * f1, t1, a.y),
				_polar(b.x * f1, t1, b.y), _polar(b.x * f0, t0, b.y)]
			var u0: float = u_repeat * s / segments
			var u1: float = u_repeat * (s + 1) / segments
			_quad(st, p, n, [Vector2(u0, v_acc[i]), Vector2(u1, v_acc[i]), Vector2(u1, v_acc[i + 1]), Vector2(u0, v_acc[i + 1])])
	return _end(st)


static func _polar(r: float, t: float, y: float) -> Vector3:
	return Vector3(r * cos(t), y, r * sin(t))


## Płaski wielokąt (XZ, na wysokości y, normalna w górę), UV = xz / uv_m.
static func flat(points: PackedVector2Array, y: float, uv_m: float = 3.0) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	var idx: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3):
		var p: Array = []
		var uv: Array = []
		for k in 3:
			var q: Vector2 = points[idx[i + k]]
			p.append(Vector3(q.x, y, q.y))
			uv.append(q / uv_m)
		_tri(st, p[0], p[1], p[2], Vector3.UP, uv[0], uv[1], uv[2])
	return _end(st)


## Mur z arkadami wzdłuż `dir` od `origin` (dół lica). Lico w stronę `out`, grubość w -out.
## bays: tablica szerokości przęseł; open[i] = czy przęsło ma ostrołuk. Wymiary łuku w `arch`:
## {span, spring, rise}. height = wysokość muru.
static func arcade(origin: Vector3, dir: Vector3, out: Vector3, bays: Array, open: Array, height: float,
		thick: float, arch: Dictionary) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	var u0: float = 0.0
	for i in bays.size():
		var w: float = bays[i]
		var poly: PackedVector2Array = PackedVector2Array()
		var hole: PackedVector2Array = PackedVector2Array()  # obrys otworu (lewy dół → łuk → prawy dół)
		if open[i]:
			hole = _arch_path(u0 + w * 0.5, arch.span, arch.spring, arch.rise)
			poly.append(Vector2(u0, 0))
			poly.append_array(hole)
			poly.append(Vector2(u0 + w, 0))
		else:
			poly.append_array([Vector2(u0, 0), Vector2(u0 + w, 0)])
		poly.append_array([Vector2(u0 + w, height), Vector2(u0, height)])
		var idx: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
		for side in [0.0, -thick]:
			var n: Vector3 = out if side == 0.0 else -out
			for k in range(0, idx.size(), 3):
				var a: Vector2 = poly[idx[k]]
				var b: Vector2 = poly[idx[k + 1]]
				var c: Vector2 = poly[idx[k + 2]]
				_tri(st, _wp(origin, dir, out, a, side), _wp(origin, dir, out, b, side), _wp(origin, dir, out, c, side),
					n, Vector2(a.x, -a.y) / 4.0, Vector2(b.x, -b.y) / 4.0, Vector2(c.x, -c.y) / 4.0)
		var acc: float = 0.0
		for k in hole.size() - 1:  # podniebie łuku i ościeża
			var a: Vector2 = hole[k]
			var b: Vector2 = hole[k + 1]
			var d: Vector2 = b - a
			var n2: Vector2 = Vector2(d.y, -d.x).normalized()
			var n: Vector3 = (dir * n2.x + Vector3.UP * n2.y).normalized()
			var la: float = acc
			acc += d.length()
			_quad(st, [_wp(origin, dir, out, a, 0.0), _wp(origin, dir, out, b, 0.0), _wp(origin, dir, out, b, -thick),
				_wp(origin, dir, out, a, -thick)], n,
				[Vector2(la / 4.0, 0), Vector2((la + d.length()) / 4.0, 0), Vector2((la + d.length()) / 4.0, thick / 4.0),
				Vector2(la / 4.0, thick / 4.0)])
		u0 += w
	# górna płaszczyzna i zamknięcia końców
	var top: Array = [_wp(origin, dir, out, Vector2(0, height), 0.0), _wp(origin, dir, out, Vector2(u0, height), 0.0),
		_wp(origin, dir, out, Vector2(u0, height), -thick), _wp(origin, dir, out, Vector2(0, height), -thick)]
	_quad(st, top, Vector3.UP, [Vector2.ZERO, Vector2(u0 / 4.0, 0), Vector2(u0 / 4.0, 0.2), Vector2(0, 0.2)])
	for e in [[0.0, -dir], [u0, dir]]:
		var p: Array = [_wp(origin, dir, out, Vector2(e[0], 0), 0.0), _wp(origin, dir, out, Vector2(e[0], height), 0.0),
			_wp(origin, dir, out, Vector2(e[0], height), -thick), _wp(origin, dir, out, Vector2(e[0], 0), -thick)]
		_quad(st, p, e[1], [Vector2.ZERO, Vector2(0, -height / 4.0), Vector2(0.2, -height / 4.0), Vector2(0.2, 0)])
	return _end(st)


static func _wp(origin: Vector3, dir: Vector3, out: Vector3, p: Vector2, d: float) -> Vector3:
	return origin + dir * p.x + Vector3.UP * p.y + out * d


## Ostrołuk: punkty od lewego dołu ościeża, przez szczyt, do prawego dołu.
static func _arch_path(cx: float, span: float, spring: float, rise: float, steps: int = 8) -> PackedVector2Array:
	var h: float = span * 0.5
	var r: float = (rise * rise + h * h) / (2.0 * h)  # promień łuku przez wezgłowie i szczyt
	var cl: Vector2 = Vector2(cx - h + r, spring)  # środek lewego łuku (prawe wezgłowie przesunięte)
	var top: float = acos(clampf((cx - cl.x) / r, -1.0, 1.0))
	var pts: PackedVector2Array = PackedVector2Array([Vector2(cx - h, 0)])
	for i in steps + 1:
		var a: float = lerpf(PI, top, float(i) / steps)
		pts.append(cl + Vector2(cos(a), sin(a)) * r)
	for i in range(steps - 1, -1, -1):  # prawy łuk = lustro lewego
		var q: Vector2 = pts[i + 1]
		pts.append(Vector2(2.0 * cx - q.x, q.y))
	pts.append(Vector2(cx + h, 0))
	return pts


## Cylindryczny mur wieży (r_in..r_out, y0..y1) z prostokątnymi otworami
## [kąt środka, szerokość kątowa, y_dół, y_góra]; segmenty są przycinane do siatki kątowej.
static func tower_wall(r_in: float, r_out: float, y0: float, y1: float, openings: Array, segments: int = 48) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	for s in segments:
		var t0: float = TAU * s / segments
		var t1: float = TAU * (s + 1) / segments
		var tm: float = (t0 + t1) * 0.5
		var cut: Array = []
		for o in openings:
			if absf(angle_difference(tm, o[0])) < o[1] * 0.5:
				cut = o
		var spans: Array = [[y0, y1]] if cut.is_empty() else [[y0, cut[2]], [cut[3], y1]]
		var radial: Vector3 = Vector3(cos(tm), 0, sin(tm))
		for sp in spans:
			if sp[1] - sp[0] < 0.01:
				continue
			for side in [[r_out, radial], [r_in, -radial]]:
				var r: float = side[0]
				_quad(st, [_polar(r, t0, sp[0]), _polar(r, t1, sp[0]), _polar(r, t1, sp[1]), _polar(r, t0, sp[1])], side[1],
					[Vector2(r * t0 / 4.0, -sp[0] / 4.0), Vector2(r * t1 / 4.0, -sp[0] / 4.0), Vector2(r * t1 / 4.0, -sp[1] / 4.0),
					Vector2(r * t0 / 4.0, -sp[1] / 4.0)])
			for e in [[sp[1], Vector3.UP], [sp[0], Vector3.DOWN]]:  # korona / nadproże / próg
				_quad(st, [_polar(r_in, t0, e[0]), _polar(r_in, t1, e[0]), _polar(r_out, t1, e[0]), _polar(r_out, t0, e[0])], e[1],
					[Vector2(t0, 0), Vector2(t1, 0), Vector2(t1, 0.12), Vector2(t0, 0.12)])
		if not cut.is_empty():  # ościeża na krawędziach otworu
			for edge in [[t0, -1.0], [t1, 1.0]]:
				var t: float = edge[0]
				if absf(angle_difference(t + edge[1] * TAU / segments * 0.5, cut[0])) < cut[1] * 0.5:
					continue  # sąsiedni segment też jest otworem
				var tang: Vector3 = Vector3(-sin(t), 0, cos(t)) * -edge[1]
				_quad(st, [_polar(r_in, t, cut[2]), _polar(r_out, t, cut[2]), _polar(r_out, t, cut[3]), _polar(r_in, t, cut[3])], tang,
					[Vector2(0, 0), Vector2(0.12, 0), Vector2(0.12, 0.6), Vector2(0, 0.6)])
	return _end(st)


## Stopnie schodów kręconych: n stopni od kąta a0 o łącznym obrocie sweep, wznios h, grubość thick.
static func spiral_steps(r_in: float, r_out: float, a0: float, sweep: float, y0: float, n: int, h: float,
		thick: float = 0.22) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	var da: float = sweep / n
	for i in n:
		var t0: float = a0 + da * i
		var t1: float = t0 + da * 1.04
		var top: float = y0 + h * (i + 1)
		var bot: float = top - thick
		_quad(st, [_polar(r_in, t0, top), _polar(r_in, t1, top), _polar(r_out, t1, top), _polar(r_out, t0, top)], Vector3.UP,
			[Vector2(0, 0), Vector2(0, 0.25), Vector2(0.5, 0.25), Vector2(0.5, 0)])
		_quad(st, [_polar(r_in, t0, bot), _polar(r_in, t1, bot), _polar(r_out, t1, bot), _polar(r_out, t0, bot)], Vector3.DOWN,
			[Vector2(0, 0), Vector2(0, 0.25), Vector2(0.5, 0.25), Vector2(0.5, 0)])
		var front: Vector3 = Vector3(sin(t0), 0, -cos(t0))  # przeciwnie do ruchu (rosnący kąt)
		_quad(st, [_polar(r_in, t0, bot), _polar(r_out, t0, bot), _polar(r_out, t0, top), _polar(r_in, t0, top)], front,
			[Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.06), Vector2(0, 0.06)])
		var back: Vector3 = Vector3(-sin(t1), 0, cos(t1))  # tylna ścianka (widoczna z dołu, zza stopnia)
		_quad(st, [_polar(r_in, t1, bot), _polar(r_out, t1, bot), _polar(r_out, t1, top), _polar(r_in, t1, top)], back,
			[Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.06), Vector2(0, 0.06)])
		var tm: float = (t0 + t1) * 0.5
		var radial: Vector3 = Vector3(cos(tm), 0, sin(tm))
		_quad(st, [_polar(r_out, t0, bot), _polar(r_out, t1, bot), _polar(r_out, t1, top), _polar(r_out, t0, top)], radial,
			[Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.06), Vector2(0, 0.06)])
	return _end(st)


## Niewidoczna rampa śrubowa (kolizja schodów): powierzchnia nad noskami stopni.
static func helix_ramp(r_in: float, r_out: float, a0: float, sweep: float, y0: float, rise: float, steps: int = 96) -> ConcavePolygonShape3D:
	var faces: PackedVector3Array = PackedVector3Array()
	for i in steps:
		var ta: float = a0 + sweep * i / steps
		var tb: float = a0 + sweep * (i + 1) / steps
		var ya: float = y0 + rise * i / steps
		var yb: float = y0 + rise * (i + 1) / steps
		var p: Array = [_polar(r_in, ta, ya), _polar(r_out, ta, ya), _polar(r_out, tb, yb), _polar(r_in, tb, yb)]
		faces.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


## Płaski czworokąt (dachy, attyki): punkty w kolejności obwodu, n = strona widoczna, UV 0..u × 0..v.
static func panel(pts: Array, n: Vector3, u: float, v: float) -> ArrayMesh:
	var st: SurfaceTool = _begin()
	_quad(st, pts, n.normalized(), [Vector2(0, 0), Vector2(u, 0), Vector2(u, v), Vector2(0, v)])
	return _end(st)
