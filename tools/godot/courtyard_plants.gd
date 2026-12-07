extends RefCounted
## Trawa i kwiaty na trawniku: skrzyżowane karty (MultiMesh) z foliage_toon, kołyszące się na wietrze.
## Niska trawa (`grass_blades`, gwiazdki z 3 kart) pokrywa cały trawnik; wyższe kępy i kwiaty rosną skupiskami.

const FOLIAGE: Shader = preload("res://shaders/foliage_toon.gdshader")
const FOLIAGE_SOFT: Shader = preload("res://shaders/foliage_soft.gdshader")
const SOFT_PRIORITY: int = 120  # > render_priority PostCel (110): rysowane po konturach
const DIR: String = "res://assets/textures/castle/plants/"
## nazwa tekstury -> [wysokość min, max, zakopanie w ziemi (m)]
const KINDS: Dictionary = {
	"grass_blades": [0.3, 0.45, 0.08],
	"grass_tuft": [0.4, 0.75],
	"flowers_yellow": [0.45, 0.7],
	"flowers_peach": [0.4, 0.65],
	"flowers_violet": [0.45, 0.75],
}

var p: RefCounted  # courtyard_props.gd
var terrain: RefCounted  # courtyard_terrain.gd
var rng: RandomNumberGenerator
var avoid: Array = []  # [Vector2, promień] – pnie drzew, fontanna, wieża


func _init(props: RefCounted, ground: RefCounted, avoid_spots: Array) -> void:
	p = props
	terrain = ground
	rng = props.rng
	avoid = avoid_spots


func scatter(g: Node3D, grass: int, patches: int, edge: int = 0, lawn_step: float = 0.0) -> void:
	var spots: Dictionary = {}
	for kind: String in KINDS:
		spots[kind] = []
	for i in grass:  # kępy trawy w skupiskach po kilka
		var c: Vector2 = _random_spot(0.3)
		for k in rng.randi_range(3, 8) if c.x != INF else 0:
			var q: Vector2 = c + Vector2(rng.randfn(0, 0.45), rng.randfn(0, 0.45))
			if _ok(q, 0.15):
				spots["grass_tuft"].append(q)
	spots["grass_tuft"].append_array(_edge_spots(edge))
	if lawn_step > 0.0:
		spots["grass_blades"] = _lawn_spots(lawn_step)
	var flowers: Array = KINDS.keys().slice(2)
	for i in patches:
		var c: Vector2 = _random_spot(1.0)
		if c.x == INF:
			continue
		var kind: String = flowers[i % flowers.size()]
		for k in rng.randi_range(6, 12):
			var q: Vector2 = c + Vector2(rng.randfn(0, 0.9), rng.randfn(0, 0.9))
			if _ok(q, 0.2):
				spots[kind].append(q)
	for kind: String in spots:
		_multimesh(g, kind, spots[kind])


## Siatka z rozrzutem co `step` m po całym trawniku (poza brukiem i miejscami z `avoid`).
func _lawn_spots(step: float) -> Array:
	var out: Array = []
	var r: Rect2 = terrain.rect
	for i in int(r.size.x / step):
		for j in int(r.size.y / step):
			var q: Vector2 = r.position + Vector2(i + rng.randf(), j + rng.randf()) * step
			if _ok(q, 0.05):
				out.append(q)
	return out


## Gęstsza trawa przy krawężnikach (pas tuż za brukiem) i wokół pni – zakrywa styki.
func _edge_spots(count: int) -> Array:
	var out: Array = []
	var r: Rect2 = terrain.rect
	for attempt in count * 25:
		if out.size() >= count:
			break
		var q: Vector2 = Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		var d: float = terrain.flat_distance(q.x, q.y)
		var near: bool = d > 0.08 and d < 0.7
		for a: Array in avoid:
			var t: float = q.distance_to(a[0]) - a[1]
			near = near or (t > 0.0 and t < 0.9 and d > 0.08)
		if near and _ok(q, 0.08):
			out.append(q)
	return out


func _random_spot(margin: float) -> Vector2:
	var r: Rect2 = terrain.rect
	for attempt in 30:
		var q: Vector2 = Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if _ok(q, margin):
			return q
	return Vector2(INF, INF)


func _ok(q: Vector2, margin: float) -> bool:
	if terrain.flat_distance(q.x, q.y) < margin:
		return false
	for a: Array in avoid:
		if q.distance_to(a[0]) < a[1]:
			return false
	return true


func _multimesh(g: Node3D, kind: String, spots: Array) -> void:
	if spots.is_empty():
		return
	var tex: Texture2D = load(DIR + kind + ".png")
	var hr: Array = KINDS[kind]
	var data: PackedFloat32Array = PackedFloat32Array()
	for q: Vector2 in spots:
		var sink: float = hr[2] if hr.size() > 2 else 0.03
		data.append_array([q.x, terrain.height(q.x, q.y) - sink, q.y, rng.randf_range(0, TAU), rng.randf_range(hr[0], hr[1])])
	var mi: FoliageScatter = FoliageScatter.new()
	mi.name = kind.to_pascal_case()
	mi.plant_mesh = _cross_mesh(float(tex.get_width()) / tex.get_height(), kind)
	mi.spots = data
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.b.add(g, mi)


## Materiał foliage_toon z kompletem parametrów (headless zapisałby brakujące jako null).
## soft: bez konturów post_cel (przebieg przezroczysty, foliage_soft.gdshader).
static func foliage_mat(tex: String, params: Dictionary, soft: bool = false) -> ShaderMaterial:
	var all: Dictionary = {"albedo_color": Color.WHITE, "alpha_cut": 0.5, "wind_strength": 0.08, "wind_speed": 1.6,
		"wind_dir": Vector2(1.0, 0.4), "shade_threshold": 0.0, "shade_softness": 0.08, "shadow_brightness": 0.0,
		"fill_light": 0.12, "rim_color": Color(1.0, 0.98, 0.85), "rim_strength": 0.15}
	all.merge(params, true)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = FOLIAGE_SOFT if soft else FOLIAGE
	if soft:
		m.render_priority = SOFT_PRIORITY
	m.set_shader_parameter("albedo_texture", load(tex))
	for k: String in all:
		m.set_shader_parameter(k, all[k])
	return m


## Skrzyżowane karty o wysokości 1 (skalowane instancją); normalne w górę – równe światło.
func _cross_mesh(aspect: float, kind: String) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: float = aspect * 0.5
	var cards: int = 3 if kind == "grass_blades" else 2  # gwiazdka z 3 kart / krzyżyk
	for k in cards:
		var u: Vector3 = Vector3(cos(k * PI / cards), 0, sin(k * PI / cards)) * w
		var vs: Array = [[-u, Vector2(0, 1), 0.0], [u, Vector2(1, 1), 0.0], [u + Vector3.UP, Vector2(1, 0), 1.0],
			[-u + Vector3.UP, Vector2(0, 0), 1.0]]
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			for i: int in tri:
				st.set_color(Color(1, 1, 1, vs[i][2]))
				st.set_normal(Vector3.UP)
				st.set_uv(vs[i][1])
				st.add_vertex(vs[i][0])
	var mesh: ArrayMesh = st.commit()
	var params: Dictionary = {"alpha_cut": 0.4, "wind_strength": 0.1, "shadow_brightness": 0.5, "rim_strength": 0.0,
		"albedo_color": Color(0.95, 1.0, 0.85) if kind == "grass_tuft" else Color.WHITE}
	if kind == "grass_blades":  # cień jak trawnik (toon: fill 0.22), żeby nasada zlewała się z podłożem
		params.merge({"wind_strength": 0.05, "shadow_brightness": 0.2, "fill_light": 0.22}, true)
	var m: ShaderMaterial = foliage_mat(DIR + kind + ".png", params, true)
	mesh.surface_set_material(0, m)
	return mesh
