extends RefCounted
## Pofałdowany trawnik dziedzińca: wzgórki (gauss) wygaszane przy ścieżkach, bruku, placu i wieży.
## `height(x, z)` – wysokość gruntu (świat), używana też do stawiania drzew i roślin.

var g0: float  # poziom bruku
var rect: Rect2  # trawnik w XZ (z pasami bruku)
var strip: float  # szerokość pasa bruku przy arkadach
var center: Vector2  # środek placu
var plaza_r: float
var path_w: float  # połowa szerokości ścieżek
var keep_out: Array = []  # [Vector2 środek, promień] – płasko (np. wieża)
var hills: Array = []  # [Vector2 środek, wysokość, promień]


func _init(layout: Dictionary) -> void:
	g0 = layout.g
	rect = layout.rect
	strip = layout.strip
	center = layout.center
	plaza_r = layout.plaza_r
	path_w = layout.path_w
	keep_out = layout.get("keep_out", [])
	hills = layout.hills


## Odległość od najbliższej płaskiej strefy (0 = na bruku/ścieżce).
func flat_distance(x: float, z: float) -> float:
	var d: float = minf(minf(x - rect.position.x, rect.end.x - x), minf(z - rect.position.y, rect.end.y - z)) - strip
	d = minf(d, absf(z - center.y) - path_w)
	d = minf(d, absf(x - center.x) - path_w)
	d = minf(d, Vector2(x, z).distance_to(center) - plaza_r)
	for k: Array in keep_out:
		d = minf(d, Vector2(x, z).distance_to(k[0]) - k[1])
	return d


func height(x: float, z: float) -> float:
	var h: float = 0.0
	for hill: Array in hills:
		var r: float = hill[2]
		h += hill[1] * exp(-Vector2(x, z).distance_squared_to(hill[0]) / (r * r))
	h += 0.06 * sin(x * 0.9 + sin(z * 0.7)) * cos(z * 0.8)  # drobne nierówności
	var mask: float = smoothstep(0.3, 3.2, flat_distance(x, z))
	return g0 + maxf(h, 0.0) * mask


## Siatka trawnika (krok `step` m), UV co `uv_m` metrów, normalne z gradientu.
func mesh(step: float = 0.5, uv_m: float = 3.0) -> ArrayMesh:
	var nx: int = ceili(rect.size.x / step)
	var nz: int = ceili(rect.size.y / step)
	var verts: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	for j in nz + 1:
		for i in nx + 1:
			var x: float = rect.position.x + rect.size.x * i / nx
			var z: float = rect.position.y + rect.size.y * j / nz
			verts.append(Vector3(x, height(x, z), z))
			var e: float = 0.25
			normals.append(Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized())
			uvs.append(Vector2(x, z) / uv_m)
	var idx: PackedInt32Array = PackedInt32Array()
	for j in nz:
		for i in nx:
			var a: int = j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var st: SurfaceTool = SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_tangents()
	return st.commit()
