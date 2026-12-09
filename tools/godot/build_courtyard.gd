extends SceneTree
## Buduje scenes/castle/courtyard/courtyard.tscn – dziedziniec na parterze (y = −7) pośrodku zamku:
## trawnik ze ścieżkami na krzyż, fontanna, drzewa, krużganki z arkadami pod korytarzami piętra
## (północ, południe, wschód – pod salami), fasada Wielkiej sali (zachód), dachy, wieża ze schodami
## kręconymi do korytarza północnego. Słońce i niebo daje sala zaklęć (scena dev).
## Użycie: godot --headless -s tools/godot/build_courtyard.gd

const Builder: GDScript = preload("res://tools/godot/dorm_builder.gd")
const Meshes: GDScript = preload("res://tools/godot/courtyard_meshes.gd")
const Props: GDScript = preload("res://tools/godot/courtyard_props.gd")
const Fountain: GDScript = preload("res://tools/godot/courtyard_fountain.gd")
const Terrain: GDScript = preload("res://tools/godot/courtyard_terrain.gd")
const Trees: GDScript = preload("res://tools/godot/courtyard_trees.gd")
const Plants: GDScript = preload("res://tools/godot/courtyard_plants.gd")
const Ornament: GDScript = preload("res://tools/godot/courtyard_ornament.gd")
const OUT: String = "res://scenes/castle/courtyard/courtyard.tscn"
const G: float = -7.0  # poziom dziedzińca
const X_W: float = -62.6  # lico fasady zachodniej
const X_E: float = -8.7  # lico arkad pod salami
const Z_N: float = -41.4  # lico arkad północnych (pod korytarzem)
const Z_S: float = 12.0
const BACK_N: float = -46.1  # tylne ściany krużganków
const BACK_S: float = 16.7
const BACK_E: float = -4.0
const CENTER: Vector3 = Vector3(-35.65, G, -14.7)
const STAIR: Vector3 = Vector3(-13.3, G, -39.0)  # wieża schodowa; drzwi na piętrze w x −13.3 (korytarz N)
const EAVE: float = 7.0
const ARCH: Dictionary = {"span": 2.9, "spring": 3.3, "rise": 1.6}
const VAULT_CROWN: float = 6.55  # szczyt sklepienia krużganka nad posadzką (corridor_vault × 0.81)
const HOUSES: Array = ["zmierzch", "pelnia", "now", "jutrzenka"]
## wzgórki trawnika: [środek XZ, wysokość, promień]
const HILLS: Array = [[Vector2(-50.5, -29.5), 0.75, 4.5], [Vector2(-21.0, 0.0), 0.6, 4.0],
	[Vector2(-22.5, -28.0), 0.5, 4.0], [Vector2(-50.0, 1.5), 0.6, 4.0], [Vector2(-43.5, -21.5), 0.35, 3.0],
	[Vector2(-28.5, -20.5), 0.4, 3.0], [Vector2(-43.5, -6.0), 0.4, 3.5], [Vector2(-28.0, 5.0), 0.35, 3.0]]
## drzewa: [nazwa, miejsce XZ, skala, styl, jesienne]
const TREES: Array = [["TreeNW", Vector2(-50.5, -29.5), 1.35, "layered", false],
	["TreeSE", Vector2(-21.0, 0.0), 1.25, "oak", false], ["TreeNE", Vector2(-22.5, -28.0), 1.15, "oak", true],
	["TreeSW", Vector2(-50.0, 1.5), 1.1, "layered", false]]

var b: RefCounted
var p: RefCounted
var terrain: RefCounted  # courtyard_terrain.gd


func _init() -> void:
	b = Builder.new("Courtyard")
	p = Props.new(b)
	terrain = Terrain.new({"g": G, "rect": Rect2(X_W, Z_N, X_E - X_W, Z_S - Z_N), "strip": 2.4,
		"center": Vector2(CENTER.x, CENTER.z), "plaza_r": 8.5, "path_w": 1.5,
		"keep_out": [[Vector2(STAIR.x, STAIR.z), 4.5]], "hills": HILLS})
	_build_ground(b.group("Ground"))
	_build_cloisters(b.group("Cloisters"))
	_build_west(b.group("WestFacade"))
	_build_roofs(b.group("Roofs"))
	var props: Node3D = b.group("Props")
	var f: RefCounted = Fountain.new(p)
	f.fountain(props, CENTER)
	var to_center: Vector3 = CENTER - STAIR
	f.stair_tower(props, STAIR, Vector2(to_center.x, to_center.z).normalized(), -G)
	_build_garden(props)
	_build_ivy(b.group("Ivy"))
	var toon: ToonMaterialApplier = ToonMaterialApplier.new()
	toon.name = "ToonMaterials"
	toon.outline_width = 0.006
	toon.macro_noise = load("res://assets/textures/castle/macro_noise.png")
	toon.macro_strength = 0.5
	toon.fill_light = 0.12
	toon.normal_strength = 0.5
	b.add(b.root, toon)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	quit(b.save(OUT))


# --- grunt i ścieżki -------------------------------------------------------------------------

func _build_ground(g: Node3D) -> void:
	var lawn: MeshInstance3D = p.mesh_node(g, "Grass", terrain.mesh(), _lawn_mat(), Vector3.ZERO, true)
	lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(BACK_E - X_W + 1.4, 1.0, BACK_S - BACK_N + 1.4)
	p.body(g, box, Vector3((X_W + BACK_E) * 0.5, G - 0.5, (BACK_N + BACK_S) * 0.5))
	var w: float = 2.4  # pas bruku wzdłuż arkad
	var hi: float = G + 0.025
	_flat(g, "StripN", _rect(X_W, X_E, Z_N, Z_N + w), hi, "stone_floor_cracked.png")
	_flat(g, "StripS", _rect(X_W, X_E, Z_S - w, Z_S), hi, "stone_floor_cracked.png")
	_flat(g, "StripW", _rect(X_W, X_W + w, Z_N, Z_S), hi, "stone_floor_cracked.png")
	_flat(g, "StripE", _rect(X_E - w, X_E, Z_N, Z_S), hi, "stone_floor_cracked.png")
	var c: Vector3 = CENTER
	_flat(g, "PathEW", _rect(X_W, X_E, c.z - 1.5, c.z + 1.5), G + 0.015, "stone_floor_rounded.png")
	_flat(g, "PathNS", _rect(c.x - 1.5, c.x + 1.5, Z_N, Z_S), G + 0.015, "stone_floor_rounded.png")
	var disc: PackedVector2Array = PackedVector2Array()
	for k in 64:
		disc.append(Vector2(c.x, c.z) + Vector2(cos(TAU * k / 64.0), sin(TAU * k / 64.0)) * 8.5)
	_flat(g, "Plaza", disc, hi, "stone_floor_cracked.png")
	var ring: ArrayMesh = Meshes.lathe(PackedVector2Array([Vector2(8.66, G), Vector2(8.66, G + 0.08), Vector2(8.46, G + 0.08)]), 64)
	p.mesh_node(g, "PlazaCurb", ring, p.mat("stone_plain.png", Color(0.85, 0.82, 0.78)), Vector3(c.x, 0, c.z))
	# krawężniki ścieżek (od pasa przy arkadach do placu) i pasów
	var e: float = sqrt(8.5 * 8.5 - 1.5 * 1.5)
	for s in [-1.5, 1.5]:
		_curb(g, Vector3(X_W + w, 0, c.z + s), Vector3(c.x - e, 0, c.z + s))
		_curb(g, Vector3(c.x + e, 0, c.z + s), Vector3(X_E - w, 0, c.z + s))
		_curb(g, Vector3(c.x + s, 0, Z_N + w), Vector3(c.x + s, 0, c.z - e))
		_curb(g, Vector3(c.x + s, 0, c.z + e), Vector3(c.x + s, 0, Z_S - w))
	for z in [Z_N + w, Z_S - w]:
		_curb(g, Vector3(X_W + w, 0, z), Vector3(c.x - 1.5, 0, z))
		_curb(g, Vector3(c.x + 1.5, 0, z), Vector3(X_E - w, 0, z))
	for x in [X_W + w, X_E - w]:
		_curb(g, Vector3(x, 0, Z_N + w), Vector3(x, 0, c.z - 1.5))
		_curb(g, Vector3(x, 0, c.z + 1.5), Vector3(x, 0, Z_S - w))


## Trawnik: tekstura z góry (make_lawn_texture.py), toon bez rim lightu (prześwietlał pagórki) i bez obrysu,
## mocniejsze światło wypełniające (cienie nie czernieją).
func _lawn_mat() -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	var t: String = "res://assets/textures/castle/grass_lawn"
	var params: Dictionary = {"albedo_texture": load(t + ".png"), "albedo_color": Color.WHITE,
		"normal_texture": load(t + "_normal.png") if ResourceLoader.exists(t + "_normal.png") else null,
		"normal_strength": 0.5, "shade_threshold": 0.05, "shade_softness": 0.04, "lit_strength": 1.0,
		"rim_color": Color.WHITE, "rim_amount": 0.72, "rim_strength": 0.0, "point_light_bands": 3.0,
		"macro_noise": load("res://assets/textures/castle/macro_noise.png"), "macro_scale": 0.11,
		"macro_strength": 0.3, "grime_height": 0.0, "grime_strength": 0.0, "vertex_ao_strength": 1.0, "fill_light": 0.22}
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _rect(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


func _flat(g: Node3D, n: String, pts: PackedVector2Array, y: float, tex: String) -> void:
	var mi: MeshInstance3D = p.mesh_node(g, n, Meshes.flat(pts, y, 3.0), p.mat(tex))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _curb(g: Node3D, a: Vector3, c: Vector3) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(a.distance_to(c), 0.08, 0.16)
	var mi: MeshInstance3D = p.mesh_node(g, "Curb", box, p.mat("stone_plain.png", Color(0.85, 0.82, 0.78)), (a + c) * 0.5 + Vector3(0, G + 0.04, 0))
	mi.rotation.y = -atan2(c.z - a.z, c.x - a.x)


# --- krużganki -------------------------------------------------------------------------------

func _build_cloisters(g: Node3D) -> void:
	var wall_mat: StandardMaterial3D = p.mat("sandstone_bricks_muted.png")
	var trim: StandardMaterial3D = p.mat("stone_plain.png", Color(0.92, 0.88, 0.8))
	var orn: RefCounted = Ornament.new(p)
	var ns_bays: Array = [3.3]
	var ns_open: Array = [false]
	for k in 12:
		ns_bays.append(4.0)
		ns_open.append(true)
	ns_bays.append(2.6)
	ns_open.append(false)
	var n_open: Array = ns_open.duplicate()
	n_open[12] = false  # przęsło za wieżą schodową (x −15.3..−11.3)
	var e_bay: float = (Z_S - Z_N) / 13.0
	var e_bays: Array = [0.7]
	var e_open: Array = [false]
	for k in 13:
		e_bays.append(e_bay)
		e_open.append(true)
	e_bays.append(0.7)
	e_open.append(false)
	var runs: Array = [
		["ArcadeN", Vector3(X_W, G, Z_N), Vector3.RIGHT, Vector3.BACK, ns_bays, n_open],
		["ArcadeS", Vector3(X_W, G, Z_S), Vector3.RIGHT, Vector3.FORWARD, ns_bays, ns_open],
		["ArcadeE", Vector3(X_E, G, Z_N - 0.7), Vector3.BACK, Vector3.LEFT, e_bays, e_open],
	]
	for r in runs:
		var m: ArrayMesh = Meshes.arcade(r[1], r[2], r[3], r[4], r[5], -G, 0.7, ARCH)
		p.mesh_node(g, r[0], m, wall_mat, Vector3.ZERO, true)
		p.mesh_node(g, r[0] + "Tracery", Ornament.tracery(r[1], r[2], r[3], r[4], r[5], 0.7, ARCH), trim)
		orn.colonnettes(b.group(r[0] + "Columns", g), r[1], r[2], r[3], r[4], r[5], ARCH, trim)
		var length: float = 0.0
		for w in r[4]:
			length += w
		var ledge: BoxMesh = BoxMesh.new()  # gzyms między parterem a piętrem
		ledge.size = Vector3(length, 0.3, 0.28)
		var lm: MeshInstance3D = p.mesh_node(g, r[0] + "Ledge", ledge, p.mat("stone_plain.png", Color(0.9, 0.86, 0.8)),
			r[1] + r[2] * length * 0.5 + Vector3(0, -G - 0.35, 0) + r[3] * 0.14)
		lm.rotation.y = -atan2(r[2].z, r[2].x)
	# posadzki, sklepienia, tylne ściany z drzwiami do sal parteru
	b.slab(g, X_W, BACK_E, Z_N, BACK_N, G, "floor_stone", "floor_stone")
	b.slab(g, X_W, BACK_E, BACK_S, Z_S, G, "floor_stone", "floor_stone")
	b.slab(g, X_E, BACK_E, Z_S, Z_N, G, "floor_stone", "floor_stone")
	_vaults(g, Vector3(X_W, G, (Z_N - 0.7 + BACK_N) * 0.5), Vector3.RIGHT, BACK_E - X_W)
	_vaults(g, Vector3(X_W, G, (Z_S + 0.7 + BACK_S) * 0.5), Vector3.RIGHT, BACK_E - X_W)
	_vaults(g, Vector3((X_E + 0.7 + BACK_E) * 0.5, G, BACK_N), Vector3.BACK, BACK_S - BACK_N)
	var runs_back: Array = [  # start, obrót, długość, drzwi, pochodnie, ławki (numery przęseł; nad ławkami sztandary)
		[Vector3(X_W, G, BACK_N), 0.0, BACK_E - X_W, [3, 9], [1, 5, 7, 11, 13], [2, 6, 10]],
		[Vector3(BACK_E, G, BACK_S), 180.0, BACK_E - X_W, [4, 10], [1, 6, 8, 12], [2, 7, 13]],
		[Vector3(BACK_E, G, BACK_N), -90.0, BACK_S - BACK_N, [5, 11], [1, 3, 8, 13], [2, 9, 14]],
		[Vector3(X_W, G, Z_N - 0.7), 90.0, 4.0, [], [], []],
		[Vector3(X_W, G, BACK_S), 90.0, 4.0, [0], [], [], false],  # wejście do klubu pojedynków
	]
	var deco: Node3D = b.group("CloisterDecor", g)
	var banner: int = 0
	for r in runs_back:
		_wall_run(g, r[0], r[1], r[2], r[3], r[4], r[5], r.size() < 7 or r[6])
		var dir: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(r[1]))
		var inward: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(r[1]))
		for k: int in r[5]:
			var tex: Texture2D = load("res://assets/textures/castle/banner_house_%s.png" % HOUSES[banner % HOUSES.size()])
			orn.banner(deco, r[0] + dir * (4.0 * k + 2.0) + inward * 0.21 + Vector3(0, 2.5, 0), inward, tex, 2.5)
			banner += 1
	_lanterns(deco, orn)


## Latarnie w co drugim przęśle sklepień (łańcuch do szczytu sklepienia).
func _lanterns(g: Node3D, orn: RefCounted) -> void:
	var top: float = G + VAULT_CROWN
	var bay: float = (BACK_E - X_W) / ceilf((BACK_E - X_W) / 4.0 - 0.01)
	for k in range(1, 14, 2):
		var x: float = X_W + bay * (k + 0.5)
		orn.lantern(g, Vector3(x, G + 3.75, (Z_N - 0.7 + BACK_N) * 0.5), top)
		orn.lantern(g, Vector3(x, G + 3.75, (Z_S + 0.7 + BACK_S) * 0.5), top)
	var e_bay: float = (BACK_S - BACK_N) / ceilf((BACK_S - BACK_N) / 4.0 - 0.01)
	for k in range(2, 15, 2):
		orn.lantern(g, Vector3((X_E + 0.7 + BACK_E) * 0.5, G + 3.75, BACK_N + e_bay * (k + 0.5)), top)


## Sklepienia kolebkowe krużganka (corridor_vault spłaszczony do wysokości parteru) wzdłuż osi.
func _vaults(g: Node3D, start: Vector3, dir: Vector3, length: float) -> void:
	var n: int = ceili(length / 4.0 - 0.01)
	var bay: float = length / n
	for k in n:
		var end: Vector3 = start + dir * bay * (k + 1)
		var rot: float = 90.0 if dir == Vector3.RIGHT else 0.0
		b.place(g, "corridor_vault", end, rot, Vector3(1, 0.81, bay / 4.0))


func _wall_run(g: Node3D, start: Vector3, rot: float, length: float, doors: Array, torches: Array, benches: Array,
		locked: bool = true) -> void:
	var dir: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(rot))
	var inward: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(rot))
	var n: int = ceili(length / 4.0 - 0.01)
	for k in n:
		var pos: Vector3 = start + dir * 4.0 * k
		var w: float = minf(4.0, length - 4.0 * k)
		var mid: Vector3 = pos + dir * 2.0
		if k in doors and is_equal_approx(w, 4.0):
			b.place(g, "wall_doorway", pos, rot)
			var d: Node3D = b.place(g, "res://scenes/castle/kit/castle_door.tscn", pos, rot)
			d.set("locked", locked)
			d.set("prompt_locked", "Zamknięte")
		else:
			b.place(g, ["wall", "wall_b", "wall_c"][p.rng.randi() % 3], pos, rot, Vector3(w / 4.0, 1, 1))
		if k in torches:
			b.place(g, "res://scenes/castle/kit/torch_lit.tscn", mid + Vector3(0, 3.2, 0), rot)
		if k in benches:
			b.place(g, "bench", mid + inward * 0.45, rot)


# --- fasada zachodnia (Wielka sala) i dachy ---------------------------------------------------

func _build_west(g: Node3D) -> void:
	var sc: float = (Z_S - Z_N) / 52.0
	for k in 13:
		var z: float = Z_S - 4.0 * sc * k
		b.place(g, "wall_window", Vector3(X_W, G, z), 90, Vector3(sc, 1, 1))
		b.place(g, "wall_window", Vector3(X_W, 0, z), 90, Vector3(sc, 1, 1))
	var dark: ArrayMesh = Meshes.panel([Vector3(X_W - 1.0, G, Z_N), Vector3(X_W - 1.0, G, Z_S), Vector3(X_W - 1.0, EAVE, Z_S),
		Vector3(X_W - 1.0, EAVE, Z_N)], Vector3.RIGHT, 1, 1)
	p.mesh_node(g, "HallInterior", dark, p.glow_mat(Color(0.07, 0.05, 0.06)))
	var ledge: BoxMesh = BoxMesh.new()
	ledge.size = Vector3(0.28, 0.3, Z_S - Z_N)
	p.mesh_node(g, "Ledge", ledge, p.mat("stone_plain.png", Color(0.9, 0.86, 0.8)), Vector3(X_W + 0.14, -0.35, (Z_N + Z_S) * 0.5))


func _build_roofs(g: Node3D) -> void:
	var r: float = 4.0
	var top: float = EAVE + r
	var roof: StandardMaterial3D = p.mat("courtyard_roof.png", Color(0.9, 0.86, 0.95))
	var ns: float = (X_E - X_W + 2.0 * r) / 2.0
	var slope: float = r * 1.414 / 2.0
	_panel(g, "WestRoof", [Vector3(X_W, EAVE, Z_S + r), Vector3(X_W, EAVE, Z_N - r), Vector3(X_W - r, top, Z_N - r),
		Vector3(X_W - r, top, Z_S + r)], Vector3(1, 1, 0), (Z_S - Z_N) / 2.0, slope, roof)
	_panel(g, "NorthRoof", [Vector3(X_W - r, EAVE, Z_N), Vector3(X_E + r, EAVE, Z_N), Vector3(X_E + r, top, Z_N - r),
		Vector3(X_W - r, top, Z_N - r)], Vector3(0, 1, 1), ns, slope, roof)
	_panel(g, "SouthRoof", [Vector3(X_E + r, EAVE, Z_S), Vector3(X_W - r, EAVE, Z_S), Vector3(X_W - r, top, Z_S + r),
		Vector3(X_E + r, top, Z_S + r)], Vector3(0, 1, -1), ns, slope, roof)
	var eave_e: float = EAVE + 5.0  # nad lunetami sklepienia sali
	_panel(g, "EastAttic", [Vector3(X_E, EAVE, Z_N - r), Vector3(X_E, EAVE, Z_S + r), Vector3(X_E, eave_e, Z_S + r),
		Vector3(X_E, eave_e, Z_N - r)], Vector3.LEFT, (Z_S - Z_N + 2.0 * r) / 4.0, 1.25, p.mat("sandstone_bricks_muted.png"))
	_panel(g, "EastRoof", [Vector3(X_E, eave_e, Z_N - r), Vector3(X_E, eave_e, Z_S + r), Vector3(0.0, eave_e + 10.4, Z_S + r),
		Vector3(0.0, eave_e + 10.4, Z_N - r)], Vector3(-10.4, 8.7, 0), (Z_S - Z_N) / 2.0, 6.8, roof)
	var hx: float = X_W - 8.0
	_panel(g, "GreatHallRoof", [Vector3(hx, EAVE, Z_S), Vector3(hx, EAVE, Z_N + 6.0), Vector3(hx - 9.0, EAVE + 11.0, Z_N + 6.0),
		Vector3(hx - 9.0, EAVE + 11.0, Z_S)], Vector3(11, 9, 0), (Z_S - Z_N) / 2.0, 7.0, roof)
	for t in [[Vector3(X_W - 14.0, G, Z_N - 10.0), "TowerNW"]]:  # na SW stoi klub pojedynków
		var body: CylinderMesh = CylinderMesh.new()
		body.top_radius = 4.0
		body.bottom_radius = 4.0
		body.height = 30.0
		body.radial_segments = 20
		p.mesh_node(g, t[1], body, p.mat("sandstone_bricks_muted.png"), t[0] + Vector3(0, 15.0, 0))
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 5.0
		cone.height = 9.0
		cone.radial_segments = 20
		p.mesh_node(g, t[1] + "Roof", cone, roof, t[0] + Vector3(0, 34.5, 0))


func _panel(g: Node3D, n: String, pts: Array, nrm: Vector3, u: float, v: float, m: Material) -> void:
	p.mesh_node(g, n, Meshes.panel(pts, nrm, u, v), m)


# --- ogród i bluszcz ---------------------------------------------------------------------------

func _build_garden(g: Node3D) -> void:
	var c: Vector3 = CENTER
	var trees: RefCounted = Trees.new(p)
	var avoid: Array = [[Vector2(STAIR.x, STAIR.z), 4.5]]
	for t: Array in TREES:
		var q: Vector2 = t[1]
		trees.tree(g, t[0], Vector3(q.x, terrain.height(q.x, q.y) - 0.05, q.y), t[2], t[3], t[4])
		avoid.append([q, 0.9 * t[2]])
	Plants.new(p, terrain, avoid).scatter(b.group("Plants", g), 120, 46, 500, 0.5)
	for k in 4:
		p.bench_on_circle(g, c, 7.3, PI * 0.25 + k * PI * 0.5)
	for k in 4:
		var phi: float = k * PI * 0.5
		for s in [-0.24, 0.24]:
			p.lamp_post(g, c + Vector3(cos(phi + s), 0, sin(phi + s)) * 9.3)


func _build_ivy(g: Node3D) -> void:
	for x in [-55.3, -43.3, -35.3, -27.3, -19.3]:  # filary arkad (granice przęseł)
		p.ivy(g, Vector3(x + p.rng.randf_range(-0.2, 0.2), -0.5, Z_N), Vector3.BACK, p.rng.randf_range(2.2, 3.4))
	for x in [-59.3, -47.3, -31.3, -23.3, -15.3]:
		p.ivy(g, Vector3(x, -0.5, Z_S), Vector3.FORWARD, p.rng.randf_range(2.2, 3.4))
	for k in [2, 5, 9, 12]:
		p.ivy(g, Vector3(X_E, -0.5, Z_N + (Z_S - Z_N) / 13.0 * k), Vector3.LEFT, p.rng.randf_range(2.2, 3.4))
	for k in [1, 4, 7, 10, 12]:  # okap fasady zachodniej
		p.ivy(g, Vector3(X_W, 6.9, Z_S - (Z_S - Z_N) / 13.0 * k), Vector3.RIGHT, p.rng.randf_range(3.0, 5.5))
	for x in [-51.3, -39.3, -27.3]:  # okap korytarzy
		p.ivy(g, Vector3(x, 6.9, Z_N), Vector3.BACK, p.rng.randf_range(2.5, 4.0))
		p.ivy(g, Vector3(x + 6.0, 6.9, Z_S), Vector3.FORWARD, p.rng.randf_range(2.5, 4.0))
