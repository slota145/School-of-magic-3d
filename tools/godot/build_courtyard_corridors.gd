extends SceneTree
## Buduje scenes/castle/corridors/courtyard_corridors.tscn – korytarze 2. piętra wokół dziedzińca
## (docs/castle_plan.md). Współrzędne sali zaklęć: wnętrze x -8..8, z -12..12; mury 0.7 m.
## Skrzydło wschodnie (od południa): sala zaklęć z -12..12, gabinet nauczycieli z -16.7..-12.7,
## sala eliksirów (lustrzana sala zaklęć, potion_classroom.tscn w z = POTIONS_Z) z -41.4..-17.4.
##   południowy: wnętrze z 12.7..16.7, x -67.3..12.7 (20 przęseł; drzwi sali zaklęć w x -0.9..0.9)
##   północny:   wnętrze z -46.1..-42.1, ten sam zakres x (drzwi sali eliksirów w x -0.9..0.9)
##   wschodni:   wnętrze x 8.7..12.7, z -42.1..12.7 (14 przęseł ściśniętych o EAST_STRETCH)
##   zachodni:   za zamkniętymi drzwiami w x -67.3..-63.3 – przyszła antresola Wielkiej sali
## Dziedziniec (kwadrat ~54 m): x -62.6..-8.7, z -41.4..12.0 (lica murów od strony dziedzińca).
## Użycie: godot --headless -s tools/godot/build_courtyard_corridors.gd

const KIT: String = "res://assets/models/castle_kit/"
const OUT: String = "res://scenes/castle/corridors/courtyard_corridors.tscn"
const BAYS: int = 20  # przęsła korytarzy N i S
const X_EAST: float = 12.7
const X_WEST: float = X_EAST - 4.0 * BAYS  # -67.3
const NORTH_Z: float = -44.1  # oś korytarza północnego
const SOUTH_Z: float = 14.7
const EAST_X: float = 10.7
const EAST_BAYS: int = 14
const EAST_STRETCH: float = (SOUTH_Z - 2.0 - (NORTH_Z + 2.0)) / (4.0 * EAST_BAYS)
const OFFICE_Z: float = -12.7  # północna ściana sali zaklęć; gabinet do -16.7
const POTIONS_Z: float = -29.4  # środek sali eliksirów
const STAIR_X: float = -15.3  # przęsło N z przejściem do wieży schodowej dziedzińca (build_courtyard.gd)
const DORM_DOOR_X: float = -27.3  # otwarte drzwi z korytarza północnego do dormitorium (build_dormitory.gd)
const TORCH: String = "res://scenes/castle/kit/torch_lit.tscn"
const LANTERN: String = "res://scenes/castle/kit/lantern_lit.tscn"
const DOOR: String = "res://scenes/castle/kit/castle_door.tscn"

var _root: Node3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 77
	_root = Node3D.new()
	_root.name = "CourtyardCorridors"
	var arch: Node3D = _group("Architecture")
	_build_north(arch)
	_build_south(arch)
	_build_east(arch)
	_build_corners(arch)
	var decor: Node3D = _group("Decor")
	_build_lights(_group("Lighting"))
	_build_decor(decor)
	_build_pictures(decor)
	var toon: Node = load("res://scripts/visual/toon_material_applier.gd").new()
	toon.name = "ToonMaterials"
	toon.set("outline_width", 0.006)
	toon.set("macro_noise", load("res://assets/textures/castle/macro_noise.png"))
	toon.set("macro_strength", 0.6)
	toon.set("grime_height", 1.6)
	toon.set("fill_light", 0.07)
	toon.set("normal_strength", 0.5)
	_add(_root, toon)
	var lm: LightmapGI = LightmapGI.new()
	lm.name = "LightmapGI"  # wypal w edytorze: zaznacz węzeł -> Bake Lightmaps
	lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM
	lm.bounces = 3
	lm.directional = true
	var baked: String = OUT.get_basename() + ".lmbake"
	if ResourceLoader.exists(baked):
		lm.light_data = load(baked)
	_add(_root, lm)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("BUILD ", OUT, " err=", err)
	_root.free()
	quit(err)


# --- korytarze -------------------------------------------------------------------------------

func _court_x() -> Array:
	## Przęsła z oknami na dziedziniec (początek w x): od zachodniego narożnika do styku z salami.
	var xs: Array = []
	var x: float = X_WEST + 4.0
	while x <= -15.0:
		xs.append(x)
		x += 4.0
	return xs


## Korytarz północny i południowy są lustrzane: side = -1 (północ) / +1 (południe).
func _build_ns(g: Node3D, side: float) -> void:
	var axis_z: float = NORTH_Z if side < 0.0 else SOUTH_Z
	var court_z: float = axis_z - side * 2.0  # lico od dziedzińca
	var outer_z: float = axis_z + side * 2.0  # lico zewnętrzne
	var court_rot: float = 180.0 if side < 0.0 else 0.0
	var outer_rot: float = 0.0 if side < 0.0 else 180.0
	var outer_doors: Array = [-51.3, -27.3, 0.7] if side < 0.0 else [-47.3, -19.3, 4.7]
	var court_x: Array = _court_x()
	for k in BAYS:
		var x0: float = X_EAST - 4.0 * (k + 1)
		var x1: float = x0 + 4.0
		_place(g, "corridor_vault", Vector3(x1, 0, axis_z), 90)
		_place(g, "floor_stone", Vector3(x0, 0, maxf(court_z, outer_z)))
		# ściana zewnętrzna (pomieszczenia za nią)
		var ox: float = x0 if side < 0.0 else x1
		if _has(outer_doors, x0):
			var dorm: bool = side < 0.0 and is_equal_approx(x0, DORM_DOOR_X)
			_door(g, Vector3(ox, 0, outer_z), outer_rot, not dorm)
		else:
			_place(g, _wall(), Vector3(ox, 0, outer_z), outer_rot)
			_place(g, "wainscot", Vector3(ox, 0, outer_z), outer_rot)
		if k > 0:
			_place(g, "pillar", Vector3(x1, 0, outer_z), outer_rot)
		# ściana od dziedzińca
		var cx: float = x1 if side < 0.0 else x0
		if is_equal_approx(x0, X_WEST):  # drzwi do zachodniego korytarza (antresola Wielkiej sali)
			_door(g, Vector3(cx, 0, court_z), court_rot, true, "Antresola Wielkiej sali – zamknięte")
		elif side < 0.0 and is_equal_approx(x0, STAIR_X):  # otwarte przejście do schodów na dziedziniec
			_place(g, "wall_doorway", Vector3(cx, 0, court_z), court_rot)
		elif _has(court_x, x0):
			_place(g, "wall_window", Vector3(cx, 0, court_z), court_rot)
		elif is_equal_approx(x0, -11.3):  # styk z murem sali: 2 m + 0.6 m
			var a: float = -9.3 if side < 0.0 else -11.3
			var b: float = -8.7 if side < 0.0 else -9.3
			_place(g, "wall_half", Vector3(a, 0, court_z), court_rot)
			_place(g, "wall_half", Vector3(b, 0, court_z), court_rot, Vector3(0.3, 1, 1))
		var by_door: bool = absf(x1) < 1.5  # drzwi sal w x -0.9..0.9
		if x1 > X_WEST + 4.5 and x1 < X_EAST - 1.0 and not by_door:
			_place(g, "pillar", Vector3(x1, 0, court_z), court_rot)
	# końce: ściany szczytowe i tympanony nad ich koroną
	_place(g, _wall(), Vector3(X_WEST, 0, axis_z + 2.0), 90)
	_place(g, "corridor_vault_cap", Vector3(X_WEST, 0, axis_z), 90)
	_place(g, "corridor_vault_cap", Vector3(X_EAST, 0, axis_z), -90)


func _build_north(g: Node3D) -> void:
	_build_ns(g, -1.0)


func _build_south(g: Node3D) -> void:
	_build_ns(g, 1.0)


func _build_east(g: Node3D) -> void:
	var bay: float = 4.0 * EAST_STRETCH
	var z_top: float = SOUTH_Z - 2.0
	for k in EAST_BAYS:
		var z1: float = z_top - bay * k
		_place(g, "corridor_vault", Vector3(EAST_X, 0, z1), 0.0, Vector3(1, 1, EAST_STRETCH))
		_place(g, "floor_stone", Vector3(EAST_X - 2.0, 0, z1), 0.0, Vector3(1, 1, EAST_STRETCH))
		var z0: float = z1 - bay
		if k == 6:  # drzwi na klatkę schodową (naprzeciw gabinetu)
			_door(g, Vector3(X_EAST, 0, z0), -90.0, true, "Klatka schodowa – zamknięte", Vector3(EAST_STRETCH, 1, 1))
		elif k in [2, 11]:
			_door(g, Vector3(X_EAST, 0, z0), -90.0, true, "Zamknięte", Vector3(EAST_STRETCH, 1, 1))
		else:
			_place(g, _wall(), Vector3(X_EAST, 0, z0), -90, Vector3(EAST_STRETCH, 1, 1))
			_place(g, "wainscot", Vector3(X_EAST, 0, z0), -90, Vector3(EAST_STRETCH, 1, 1))
		if k > 0:
			_place(g, "pillar", Vector3(X_EAST, 0, z1), -90)
			if absf(z1 - (OFFICE_Z - 2.0)) > 2.5:  # nie przed drzwiami gabinetu
				_place(g, "pillar", Vector3(EAST_X - 2.0, 0, z1), 90)
	# gabinet nauczycieli między salami: drzwi od korytarza, ściana od dziedzińca
	_door(g, Vector3(EAST_X - 2.0, 0, OFFICE_Z), 90.0, true, "Gabinet nauczycieli – zamknięte")
	_place(g, _wall(), Vector3(-8.0, 0, OFFICE_Z), 90)
	# tympanony nad wejściami w korytarze poprzeczne
	_place(g, "corridor_vault_end", Vector3(EAST_X, 0, NORTH_Z + 2.4), 0)
	_place(g, "corridor_vault_end", Vector3(EAST_X, 0, SOUTH_Z - 2.4), 180)
	# narożniki: ściana wschodnia na wysokości korytarzy N i S
	_place(g, _wall(), Vector3(X_EAST, 0, NORTH_Z - 2.0), -90)
	_place(g, _wall(), Vector3(X_EAST, 0, SOUTH_Z - 2.0), -90)


func _build_corners(g: Node3D) -> void:
	var n: float = NORTH_Z - 2.0
	var s: float = SOUTH_Z + 2.7
	for c in [Vector3(X_WEST - 0.7, 0, n), Vector3(X_EAST, 0, n), Vector3(X_WEST - 0.7, 0, s), Vector3(X_EAST, 0, s)]:
		_place(g, "wall_corner", c)


func _has(arr: Array, v: float) -> bool:
	for a in arr:
		if is_equal_approx(a, v):
			return true
	return false


func _door(g: Node3D, pos: Vector3, rot: float, locked: bool, prompt: String = "Zamknięte", sc: Vector3 = Vector3.ONE) -> void:
	_place(g, "wall_doorway", pos, rot, sc)
	var d: Node3D = _place(g, DOOR, pos, rot, sc)
	d.set("locked", locked)
	d.set("prompt_locked", prompt)


func _wall() -> String:
	return ["wall", "wall_b", "wall_c"][_rng.randi() % 3]


# --- światło i wystrój -----------------------------------------------------------------------

func _build_lights(g: Node3D) -> void:
	var n_out: float = NORTH_Z - 2.0
	var s_out: float = SOUTH_Z + 2.0
	# pochodnie na filarach (filar wystaje 0.65 m), co drugie przęsło, naprzemiennie
	for k in range(1, BAYS, 2):
		var x: float = X_EAST - 4.0 * k
		_place(g, TORCH, Vector3(x, 3.4, n_out + 0.65), 0)
		_place(g, TORCH, Vector3(x - 4.0, 3.4, s_out - 0.65), 180)
	# od strony dziedzińca / sal – przesunięte o przęsło względem ściany zewnętrznej
	for k in range(2, BAYS, 2):
		var x: float = X_EAST - 4.0 * k
		if x > X_WEST + 4.5 and absf(x) > 1.5:
			_place(g, TORCH, Vector3(x, 3.4, NORTH_Z + 2.0 - 0.65), 180)
		if x - 4.0 > X_WEST + 4.5 and absf(x - 4.0) > 1.5:
			_place(g, TORCH, Vector3(x - 4.0, 3.4, SOUTH_Z - 2.0 + 0.65), 0)
	var bay: float = 4.0 * EAST_STRETCH
	var z_top: float = SOUTH_Z - 2.0
	for k in range(1, EAST_BAYS, 2):
		_place(g, TORCH, Vector3(X_EAST - 0.65, 3.4, z_top - bay * k), -90)
	for k in range(2, EAST_BAYS, 2):
		var z: float = z_top - bay * k
		if absf(z - (OFFICE_Z - 2.0)) > 2.5:
			_place(g, TORCH, Vector3(EAST_X - 2.0 + 0.65, 3.4, z), 90)
	# latarnie nad osią: co dwa przęsła w N/S, co trzy we wschodnim
	for k in range(1, BAYS, 2):
		var x: float = X_EAST - 4.0 * k - 2.0
		_place(g, LANTERN, Vector3(x, 4.6, NORTH_Z))
		_place(g, LANTERN, Vector3(x, 4.6, SOUTH_Z))
	for k in range(1, EAST_BAYS - 1, 3):
		_place(g, LANTERN, Vector3(EAST_X, 4.6, z_top - bay * (k + 0.5)))


func _build_decor(g: Node3D) -> void:
	# chodniki (13 m, w osi korytarzy; odstępy zamiast nakładania)
	var span: float = (X_EAST - 0.7) - (X_WEST + 0.4) - 13.0
	for i in 6:
		var x: float = X_EAST - 0.7 - span / 5.0 * i
		_place(g, "rug_runner", Vector3(x, 0, NORTH_Z), 90)
		_place(g, "rug_runner", Vector3(x, 0, SOUTH_Z), 90)
	var zspan: float = (SOUTH_Z - 2.5) - (NORTH_Z + 2.5) - 13.0
	for i in 4:
		_place(g, "rug_runner", Vector3(EAST_X, 0, SOUTH_Z - 2.5 - zspan / 3.0 * i))
	# ławki i drobiazgi pod oknami na dziedziniec (naprzemiennie N/S)
	var court_x: Array = _court_x()
	var sill: Array = ["plant_small", "candle", "book_stack", "plant_small", "scroll"]
	for i in court_x.size():
		var cx: float = court_x[i] + 2.0
		var n: bool = i % 2 == 0
		var face: float = NORTH_Z + 2.0 if n else SOUTH_Z - 2.0
		var into: float = -1.0 if n else 1.0  # w głąb korytarza
		if n and is_equal_approx(court_x[i], STAIR_X):
			continue
		_place(g, "bench", Vector3(cx, 0, face + into * 0.65), 0)
		_place(g, sill[i % sill.size()], Vector3(cx + _rng.randf_range(-0.6, 0.6), 1.15, face - into * 0.15), _rng.randf_range(0, 360))
	# rośliny w narożnikach i przy drzwiach sal, skrzynie, stoliki
	var n_in: float = NORTH_Z - 1.3
	var s_in: float = SOUTH_Z + 1.3
	for p in [Vector3(12.0, 0, n_in), Vector3(12.0, 0, s_in), Vector3(X_WEST + 0.7, 0, n_in),
			Vector3(X_WEST + 0.7, 0, s_in), Vector3(-2.3, 0, 13.4), Vector3(2.3, 0, 13.4),
			Vector3(-2.3, 0, NORTH_Z + 1.3), Vector3(2.3, 0, NORTH_Z + 1.3), Vector3(9.4, 0, OFFICE_Z + 0.4),
			Vector3(9.4, 0, OFFICE_Z - 4.4)]:
		_place(g, "plant_pot", p, _rng.randf_range(0, 360))
	_place(g, "chest", Vector3(-9.3, 0, NORTH_Z - 1.5), 0)
	_place(g, "chest", Vector3(-41.3, 0, SOUTH_Z + 1.5), 180)
	for z in [-2.0, -26.0]:
		_place(g, "side_table", Vector3(12.1, 0, z), -90)
		_place(g, "book_stack", Vector3(12.1, 0.78, z + 0.1), 30)
		_place(g, "candle", Vector3(12.1, 0.78, z - 0.3))
	_place(g, "side_table", Vector3(-5.0, 0, 16.1), 180)
	_place(g, "side_table", Vector3(-37.3, 0, NORTH_Z - 1.6), 0)
	_place(g, "scroll_basket", Vector3(-30.0, 0, 16.2))
	_place(g, "scroll_basket", Vector3(-58.0, 0, NORTH_Z - 1.6))
	_place(g, "grandfather_clock", Vector3(-13.3, 0, NORTH_Z - 1.74), 0)
	_place(g, "grandfather_clock", Vector3(-55.3, 0, SOUTH_Z + 1.74), 180)
	# sztandary między filarami
	var banners: Array = ["banner_red", "banner_green", "banner_purple"]
	for i in BAYS / 2:
		var x: float = X_EAST - 2.0 - 8.0 * i
		_place(g, banners[i % 3], Vector3(x, 6.4, NORTH_Z - 1.9), 0)
		_place(g, banners[(i + 1) % 3], Vector3(x - 4.0, 6.4, SOUTH_Z + 1.9), 180)


func _build_pictures(g: Node3D) -> void:
	## [plik, pozycja (dół-środek na licu ściany), obrót, wysokość]
	var bay: float = 4.0 * EAST_STRETCH
	var z_top: float = SOUTH_Z - 2.0
	var n: float = NORTH_Z - 2.0
	var s: float = SOUTH_Z + 2.0
	var pics: Array = [
		["portrait_professor_witch_b", Vector3(-17.3, 1.5, n), 0.0, 1.8],
		["painting_castle_cliff", Vector3(-5.3, 1.7, n), 0.0, 1.6],
		["poster_creatures", Vector3(6.7, 1.5, n), 0.0, 1.5],
		["map_kingdom", Vector3(-33.3, 1.6, n), 0.0, 1.4],
		["tapestry_wizards", Vector3(-45.3, 1.3, n), 0.0, 2.4],
		["portrait_professor_witch", Vector3(-61.3, 1.5, n), 0.0, 1.8],
		["portrait_headmaster", Vector3(-13.3, 1.5, s), 180.0, 1.8],
		["poster_potion_ingredients", Vector3(-1.3, 1.5, s), 180.0, 1.5],
		["painting_dragon", Vector3(-29.3, 1.6, s), 180.0, 1.6],
		["poster_wand_gestures", Vector3(-37.3, 1.5, s), 180.0, 1.5],
		["painting_castle_cliff", Vector3(-57.3, 1.7, s), 180.0, 1.6],
		["notice_board", Vector3(10.7, 1.4, s), 180.0, 1.2],
		["star_chart_constellations", Vector3(X_EAST, 1.7, z_top - bay * 1.5), -90.0, 1.7],
		["portrait_headmaster_staff", Vector3(X_EAST, 1.5, z_top - bay * 4.5), -90.0, 1.9],
		["map_kingdom", Vector3(X_EAST, 1.6, z_top - bay * 8.5), -90.0, 1.4],
		["poster_creatures", Vector3(X_EAST, 1.5, z_top - bay * 12.5), -90.0, 1.5],
		["clock_face_zodiac", Vector3(8.7, 4.6, 3.0), 90.0, 1.0],
		["crest_academy", Vector3(0.0, 4.4, SOUTH_Z - 2.0), 0.0, 1.2],
		["crest_academy", Vector3(0.0, 4.4, NORTH_Z + 2.0), 180.0, 1.2],
	]
	for p in pics:
		var pic: Node3D = _picture(p[0], p[3], p[0] == "crest_academy" or p[0] == "clock_face_zodiac")
		_add(g, pic)
		for c in pic.get_children():
			c.owner = _root
		pic.position = p[1]
		pic.rotation_degrees.y = p[2]


func _picture(file: String, height: float, transparent: bool) -> Node3D:
	## Płaski obraz (rama namalowana) na cienkiej desce; dół-środek na licu ściany, przód w +Z.
	var tex: Texture2D = load("res://assets/textures/decor/%s.png" % file)
	var size: Vector2 = Vector2(height * tex.get_width() / tex.get_height(), height)
	var root: Node3D = Node3D.new()
	root.name = file.to_pascal_case()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 1.0
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = mat
	var front: MeshInstance3D = MeshInstance3D.new()
	front.name = "Picture"
	front.mesh = quad
	front.position = Vector3(0, size.y * 0.5, 0.05)
	front.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(front)
	if not transparent:
		var board: BoxMesh = BoxMesh.new()
		board.size = Vector3(size.x * 0.98, size.y * 0.98, 0.045)
		var wood: StandardMaterial3D = StandardMaterial3D.new()
		wood.albedo_color = Color(0.22, 0.14, 0.08)
		board.material = wood
		var back: MeshInstance3D = MeshInstance3D.new()
		back.name = "Board"
		back.mesh = board
		back.position = Vector3(0, size.y * 0.5, 0.025)
		back.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(back)
	return root


# --- pomocnicze ------------------------------------------------------------------------------

func _group(n: String) -> Node3D:
	var g: Node3D = Node3D.new()
	g.name = n
	_add(_root, g)
	return g


func _add(parent: Node, n: Node) -> Node:
	parent.add_child(n, true)
	n.owner = _root
	return n


func _place(parent: Node, res: String, pos: Vector3, rot_y_deg: float = 0.0, sc: Vector3 = Vector3.ONE) -> Node3D:
	var path: String = res if res.begins_with("res://") else KIT + res + ".gltf"
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	if sc != Vector3.ONE:
		inst.scale = sc
	_add(parent, inst)
	return inst
