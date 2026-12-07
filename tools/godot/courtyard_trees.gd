extends RefCounted
## Drzewa dziedzińca: pień i konary jako rury (z rozszerzeniem korzeni), korona z kart liści
## (foliage_toon, normalne „z kuli” – miękkie cieniowanie) wokół ciemnych brył wypełniających.
## Style: "layered" – płaskie piętra liści na rozłożystych konarach; "oak" – okrągłe kępy.

const LEAF_TEX: String = "res://assets/textures/castle/plants/leaf_cluster.png"
const Plants: GDScript = preload("res://tools/godot/courtyard_plants.gd")
const RING: int = 10

var p: RefCounted  # courtyard_props.gd
var rng: RandomNumberGenerator


func _init(props: RefCounted) -> void:
	p = props
	rng = props.rng


func tree(parent: Node, n: String, base: Vector3, sc: float, style: String, autumn: bool) -> Node3D:
	var g: Node3D = p.b.group(n, parent)
	g.position = base
	g.rotation.y = rng.randf_range(0, TAU)
	var layered: bool = style == "layered"
	var branches: Array = []  # [punkty, promienie]
	var clumps: Array = []  # [środek, promień, spłaszczenie]
	var h: float = (3.0 if layered else 4.0) * sc
	var lean: Vector3 = Vector3(rng.randf_range(0.4, 0.9) if layered else 0.25, 0, 0) * sc
	var trunk: PackedVector3Array = PackedVector3Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	for i in 9:
		var t: float = i / 8.0
		var wob: Vector3 = Vector3(sin(t * 5.0) * 0.12, 0, cos(t * 4.0) * 0.1) * sc * (1.0 if layered else 0.4)
		trunk.append(Vector3(0, -0.3 + (h + 0.3) * t, 0) + lean * t * t + wob)
		radii.append(0.42 * sc * (1.0 - 0.45 * t))
	branches.append([trunk, radii, 1.0])
	var limbs: int = 5 if layered else 6
	for k in limbs:
		var a: float = TAU * k / limbs + rng.randf_range(-0.3, 0.3)
		var at: float = (rng.randf_range(0.6, 0.85) if layered else rng.randf_range(0.75, 1.0))
		var start: Vector3 = _along(trunk, at)
		# styl warstwowy: konary na trzech piętrach (prawie poziomo, skośnie, stromo) – osobne „poduszki” liści
		var elev: float = ([0.06, 0.36, 0.66][k % 3] + rng.randf_range(-0.05, 0.05)) if layered else rng.randf_range(0.7, 1.0)
		var length: float = (rng.randf_range(2.4, 3.6) if layered else rng.randf_range(2.2, 3.0)) * sc
		var dir: Vector3 = Vector3(cos(a) * cos(elev), sin(elev), sin(a) * cos(elev))
		var r0: float = 0.42 * sc * (1.0 - 0.45 * at) * 0.7
		var limb: Array = _bough(start, dir, length, r0, 0.35 if layered else 0.15)
		branches.append(limb)
		var tip: Vector3 = limb[0][limb[0].size() - 1]
		var cr: float = (rng.randf_range(1.5, 2.1) if layered else rng.randf_range(1.3, 1.8)) * sc
		clumps.append([tip + Vector3(0, cr * 0.25, 0), cr, 0.4 if layered else 0.8])
		# boczna gałąź z mniejszą kępą
		var mid: Vector3 = _along(limb[0], 0.5)
		var side: Vector3 = (dir.rotated(Vector3.UP, rng.randf_range(0.6, 1.0) * (1 if k % 2 else -1)) + Vector3.UP * 0.6).normalized()
		var twig: Array = _bough(mid, side, length * 0.5, r0 * 0.5, 0.1)
		branches.append(twig)
		var tt: Vector3 = twig[0][twig[0].size() - 1]
		clumps.append([tt + Vector3(0, cr * 0.2, 0), cr * 0.75, 0.42 if layered else 0.8])
	var top: Vector3 = trunk[trunk.size() - 1]
	clumps.append([top + Vector3(0, (2.2 if layered else 1.4) * sc, 0), (1.7 if layered else 2.2) * sc, 0.45 if layered else 0.85])
	var bark: StandardMaterial3D = p.mat("plants/bark.png", Color(0.95, 0.88, 0.82))
	p.mesh_node(g, "Wood", _tubes(branches), bark)
	p.body(g, p.cylinder_shape(0.45 * sc, 3.0 * sc), Vector3(0, 1.5 * sc, 0))
	_canopy(g, clumps, autumn)
	return g


## Konar: łuk od `start` w kierunku `dir`, opadający (droop) lub wznoszący się, zwężający się.
func _bough(start: Vector3, dir: Vector3, length: float, r0: float, droop: float) -> Array:
	var pts: PackedVector3Array = PackedVector3Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	var bend: Vector3 = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
	for i in 7:
		var t: float = i / 6.0
		var off: Vector3 = (Vector3.UP * (sin(t * PI) * droop - t * t * droop * 0.5) + bend * t * t) * length * 0.4
		pts.append(start + dir * length * t + off)
		radii.append(r0 * (1.0 - 0.7 * t))
	return [pts, radii, 0.0]


func _along(pts: PackedVector3Array, t: float) -> Vector3:
	var f: float = t * (pts.size() - 1)
	var i: int = mini(int(f), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - i)


## Rury wzdłuż ścieżek (transport równoległy ramki). Trzeci element gałęzi: siła rozszerzenia korzeni.
func _tubes(branches: Array) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for br: Array in branches:
		var pts: PackedVector3Array = br[0]
		var radii: PackedFloat32Array = br[1]
		var flare: float = br[2]
		var rings: Array = []
		var nrm: Vector3 = Vector3.ZERO
		var v: float = 0.0
		for i in pts.size():
			var tan: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			if i == 0:
				nrm = tan.cross(Vector3.RIGHT if absf(tan.x) < 0.9 else Vector3.FORWARD).normalized()
			nrm = (nrm - tan * nrm.dot(tan)).normalized()
			var bin: Vector3 = tan.cross(nrm)
			if i > 0:
				v += pts[i].distance_to(pts[i - 1]) / 1.6
			var ring: Array = []
			for s in RING + 1:
				var th: float = TAU * s / RING
				var d: Vector3 = nrm * cos(th) + bin * sin(th)
				var y: float = maxf(pts[i].y - pts[0].y - 0.3, 0.0)
				var roots: float = 1.0 + flare * 1.4 * exp(-y * 2.4) * (0.25 + 0.75 * pow(absf(cos(th * 2.5)), 4.0))
				ring.append([pts[i] + d * radii[i] * roots, d, Vector2(float(s) / RING * 2.0, v)])
			rings.append(ring)
		for i in rings.size() - 1:
			for s in RING:
				var a: Array = rings[i][s]
				var b: Array = rings[i][s + 1]
				var c: Array = rings[i + 1][s + 1]
				var d: Array = rings[i + 1][s]
				_tri(st, a, b, c)
				_tri(st, a, c, d)
	st.generate_tangents()
	return st.commit()


## Trójkąt z gładkimi normalnymi; kolejność wierzchołków dopasowana do normalnej (przód = zgodnie z zegarem).
func _tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	var n: Vector3 = (a[1] as Vector3) + b[1] + c[1]
	var order: Array = [a, b, c]
	if ((b[0] as Vector3) - a[0]).cross((c[0] as Vector3) - a[0]).dot(n) > 0.0:
		order = [a, c, b]
	for vtx: Array in order:
		st.set_normal(vtx[1])
		st.set_uv(vtx[2])
		st.add_vertex(vtx[0])


func _canopy(g: Node3D, clumps: Array, autumn: bool) -> void:
	var lo: float = INF
	var hi: float = -INF
	var mid: Vector3 = Vector3.ZERO
	for c: Array in clumps:
		mid += c[0]
		lo = minf(lo, c[0].y - c[1] * c[2])
		hi = maxf(hi, c[0].y + c[1] * c[2])
	mid /= clumps.size()
	var fill: StandardMaterial3D = p.mat("", Color(0.5, 0.22, 0.08) if autumn else Color(0.17, 0.32, 0.13))
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette: Array = [Color(1.0, 0.62, 0.22), Color(0.98, 0.45, 0.18), Color(1.0, 0.82, 0.35)] if autumn else [Color.WHITE]
	for ci in clumps.size():
		var c: Array = clumps[ci]
		var pos: Vector3 = c[0]
		var r: float = c[1]
		var f: float = c[2]
		var blob: SphereMesh = SphereMesh.new()
		blob.radius = r * 0.6
		blob.height = r * 1.2 * f
		blob.radial_segments = 12
		blob.rings = 6
		p.mesh_node(g, "Fill%d" % ci, blob, fill, pos)
		var count: int = clampi(int(r * r * 16.0), 20, 90)
		for k in count:
			var d: Vector3 = Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
			var at: Vector3 = pos + Vector3(d.x, d.y * f, d.z) * r * rng.randf_range(0.6, 0.95)
			var shade_n: Vector3 = (d * 0.5 + (at - mid).normalized() * 0.5 + Vector3.UP * 0.25).normalized()
			var face: Vector3 = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.5).normalized()
			var u: Vector3 = face.cross(Vector3.UP if absf(face.y) < 0.95 else Vector3.RIGHT).normalized()
			u = u.rotated(face, rng.randf_range(0, TAU))
			var v: Vector3 = face.cross(u)
			var s: float = r * rng.randf_range(0.8, 1.15)
			var lift: float = clampf((at.y - lo) / maxf(hi - lo, 0.1), 0.0, 1.0) * 0.5 + (d.y * 0.5 + 0.5) * 0.5  # góra kępy jaśniejsza
			var col: Color = (palette[rng.randi() % palette.size()] as Color) * lerpf(0.55, 1.1, lift) * rng.randf_range(0.93, 1.05)
			col.a = 1.0
			_card(st, at, u * s, v * s, shade_n, col)
	var m: ShaderMaterial = Plants.foliage_mat(LEAF_TEX, {"albedo_color": Color(1.0, 0.95, 0.9) if autumn
		else Color(0.42, 0.68, 0.3), "wind_strength": 0.06, "wind_speed": 1.1, "shadow_brightness": 0.12})
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, m)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "Leaves"
	mi.mesh = mesh
	p.b.add(g, mi)


func _card(st: SurfaceTool, at: Vector3, u: Vector3, v: Vector3, n: Vector3, col: Color) -> void:
	var corners: Array = [[-1, -1], [1, -1], [1, 1], [-1, 1]]
	var vs: Array = []
	for c: Array in corners:
		vs.append([at + u * c[0] * 0.5 + v * c[1] * 0.5, Vector2((c[0] + 1) * 0.5, (1 - c[1]) * 0.5)])
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		for i: int in tri:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(vs[i][1])
			st.add_vertex(vs[i][0])
