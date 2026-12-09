extends RefCounted
## Zbiera prostopadłościany i walce w jedną siatkę na materiał (UV w metrach / `tile`, bez rozciągania tekstur),
## osobno kolizje (StaticBody z BoxShape). Używane przez budowniczych sal (klub pojedynków).

var _st: Dictionary = {}  # klucz materiału -> SurfaceTool
var _mats: Dictionary = {}
var _tiles: Dictionary = {}


func material(key: String, m: Material, tile: float = 1.0) -> void:
	_mats[key] = m
	_tiles[key] = tile


func _tool(key: String) -> SurfaceTool:
	if not _st.has(key):
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[key] = st
	return _st[key]


## Prostopadłościan: środek, rozmiar, obrót wokół Y (rad).
func box(key: String, center: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var st: SurfaceTool = _tool(key)
	var t: float = _tiles[key]
	var basis: Basis = Basis(Vector3.UP, rot_y)
	var h: Vector3 = size * 0.5
	for axis in 3:
		for s in [-1.0, 1.0]:
			var n: Vector3 = Vector3.ZERO
			n[axis] = s
			var a: int = (axis + 1) % 3
			var c: int = (axis + 2) % 3
			var q: Array = []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var v: Vector3 = n * h
				v[a] = k[0] * h[a]
				v[c] = k[1] * h[c]
				q.append(v)
			var uv: Array = []
			for v in q:
				var w: Vector3 = v + center
				uv.append((Vector2(w.x, w.z) if axis == 1 else Vector2(w.z if axis == 0 else w.x, -w.y)) / t)
			var wq: Array = q.map(func(v: Vector3) -> Vector3: return center + basis * v)
			_tri(st, wq[0], wq[1], wq[2], basis * n, uv[0], uv[1], uv[2])
			_tri(st, wq[0], wq[2], wq[3], basis * n, uv[0], uv[2], uv[3])


## Walec pionowy (stożek ścięty), z denkami lub bez.
func cylinder(key: String, center: Vector3, r_bottom: float, r_top: float, h: float, segs: int = 12, caps: bool = true) -> void:
	var st: SurfaceTool = _tool(key)
	var t: float = _tiles[key]
	for i in segs:
		var a0: float = TAU * i / segs
		var a1: float = TAU * (i + 1) / segs
		var p: Array = [Vector3(cos(a0) * r_bottom, -h * 0.5, sin(a0) * r_bottom), Vector3(cos(a1) * r_bottom, -h * 0.5, sin(a1) * r_bottom),
			Vector3(cos(a1) * r_top, h * 0.5, sin(a1) * r_top), Vector3(cos(a0) * r_top, h * 0.5, sin(a0) * r_top)]
		var uv: Array = [Vector2(a0 * r_bottom, h) / t, Vector2(a1 * r_bottom, h) / t, Vector2(a1 * r_top, 0) / t, Vector2(a0 * r_top, 0) / t]
		var n: Vector3 = Vector3(cos((a0 + a1) * 0.5), (r_bottom - r_top) / maxf(h, 0.01), sin((a0 + a1) * 0.5)).normalized()
		_tri(st, center + p[0], center + p[1], center + p[2], n, uv[0], uv[1], uv[2])
		_tri(st, center + p[0], center + p[2], center + p[3], n, uv[0], uv[2], uv[3])
		if caps:
			for cap in [[-h * 0.5, r_bottom, Vector3.DOWN], [h * 0.5, r_top, Vector3.UP]]:
				var tri: Array = [Vector3(0, cap[0], 0), Vector3(cos(a0) * cap[1], cap[0], sin(a0) * cap[1]),
					Vector3(cos(a1) * cap[1], cap[0], sin(a1) * cap[1])]
				_tri(st, center + tri[0], center + tri[1], center + tri[2], cap[2], Vector2(tri[0].x, tri[0].z) / t,
					Vector2(tri[1].x, tri[1].z) / t, Vector2(tri[2].x, tri[2].z) / t)


## Trójkąt z kolejnością wierzchołków dobraną do normalnej (przód = zgodnie z ruchem wskazówek w Godocie).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var tmp: Vector3 = b
		b = c
		c = tmp
		var tu: Vector2 = ub
		ub = uc
		uc = tu
	for v in [[a, ua], [b, ub], [c, uc]]:
		st.set_normal(n)
		st.set_uv(v[1])
		st.add_vertex(v[0])


## Tworzy MeshInstance3D na każdy materiał pod `parent` (przez builder `b`).
func commit(b: RefCounted, parent: Node, prefix: String) -> void:
	for key in _st:
		var st: SurfaceTool = _st[key]
		st.generate_tangents()
		var mesh: ArrayMesh = st.commit()
		mesh.surface_set_material(0, _mats[key])
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = prefix + key.capitalize().replace(" ", "")
		mi.mesh = mesh
		b.add(parent, mi)
	_st.clear()


## Kolizja-pudełko (obrót wokół Y).
static func collider(b: RefCounted, parent: Node, center: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "Body"
	b.add(parent, sb)
	sb.position = center
	sb.rotation.y = rot_y
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.name = "Shape"
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	b.add(sb, cs)
