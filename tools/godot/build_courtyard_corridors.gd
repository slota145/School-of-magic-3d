extends SceneTree
## Buduje scenes/castle/corridors/courtyard_corridors.tscn – korytarze 2. piętra wokół dziedzińca
## (docs/castle_plan.md). Współrzędne sali zaklęć: wnętrze x -8..8, z -12..12; mury 0.7 m.
##   północny:  wnętrze z -16.7..-12.7, x -35.3..12.7 (okna na dziedziniec w x -31.3..-11.3)
##   południowy: wnętrze z 12.7..16.7, ten sam zakres x (drzwi sali w x -0.9..0.9)
##   wschodni:  wnętrze x 8.7..12.7, z -12.7..12.7 (6 przęseł wydłużonych o EAST_STRETCH)
##   zachodni:  za zamkniętymi drzwiami w x -35.3..-31.3 – przyszła antresola Wielkiej sali
## Użycie: godot --headless -s tools/godot/build_courtyard_corridors.gd

const KIT: String = "res://assets/models/castle_kit/"
const OUT: String = "res://scenes/castle/corridors/courtyard_corridors.tscn"
const X_EAST: float = 12.7
const X_WEST: float = -35.3
const NORTH_Z: float = -14.7  # oś korytarza północnego
const SOUTH_Z: float = 14.7
const EAST_X: float = 10.7
const COURT_X: Array[float] = [-31.3, -27.3, -23.3, -19.3, -15.3]  # przęsła z oknami (początek w x)
const EAST_STRETCH: float = 25.4 / 24.0
const TORCH: String = "res://scenes/castle/kit/torch_lit.tscn"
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

## Korytarz północny i południowy są lustrzane: side = -1 (północ) / +1 (południe).
func _build_ns(g: Node3D, side: float) -> void:
	var axis_z: float = NORTH_Z if side < 0.0 else SOUTH_Z
	var court_z: float = axis_z - side * 2.0  # lico od dziedzińca
	var outer_z: float = axis_z + side * 2.0  # lico zewnętrzne
	var court_rot: float = 180.0 if side < 0.0 else 0.0
	var outer_rot: float = 0.0 if side < 0.0 else 180.0
	var outer_doors: Array = [-23.3, 0.7] if side < 0.0 else [-19.3, 4.7]
	for k in 12:
		var x0: float = X_EAST - 4.0 * (k + 1)
		var x1: float = x0 + 4.0
		_place(g, "corridor_vault", Vector3(x1, 0, axis_z), 90)
		_place(g, "floor_stone", Vector3(x0, 0, maxf(court_z, outer_z)))
		# ściana zewnętrzna (pomieszczenia za nią)
		var ox: float = x0 if side < 0.0 else x1
		if x0 in outer_doors:
			_door(g, Vector3(ox, 0, outer_z), outer_rot, true)
		else:
			_place(g, _wall(), Vector3(ox, 0, outer_z), outer_rot)
			_place(g, "wainscot", Vector3(ox, 0, outer_z), outer_rot)
		if k > 0:
			_place(g, "pillar", Vector3(x1, 0, outer_z), outer_rot)
		# ściana od dziedzińca
		var cx: float = x1 if side < 0.0 else x0
		if x0 == X_WEST:  # drzwi do zachodniego korytarza (antresola Wielkiej sali)
			_door(g, Vector3(cx, 0, court_z), court_rot, true, "Antresola Wielkiej sali – zamknięte")
		elif x0 in COURT_X:
			_place(g, "wall_window", Vector3(cx, 0, court_z), court_rot)
		elif x0 == -11.3:  # styk z murem sali: 2 m + 0.6 m
			var a: float = -9.3 if side < 0.0 else -11.3
			var b: float = -8.7 if side < 0.0 else -9.3
			_place(g, "wall_half", Vector3(a, 0, court_z), court_rot)
			_place(g, "wall_half", Vector3(b, 0, court_z), court_rot, Vector3(0.3, 1, 1))
		var by_door: bool = side > 0.0 and absf(x1) < 1.5  # drzwi sali w x -0.9..0.9
		if x1 > -31.0 and x1 < X_EAST - 1.0 and not by_door:
			_place(g, "pillar", Vector3(x1, 0, court_z), court_rot)
	# końce: tympanony sklepienia i ściany szczytowe
	_place(g, _wall(), Vector3(X_WEST, 0, axis_z + 2.0), 90)
	_place(g, "corridor_vault_end", Vector3(X_WEST, 0, axis_z), 90)
	_place(g, "corridor_vault_end", Vector3(X_EAST, 0, axis_z), -90)


func _build_north(g: Node3D) -> void:
	_build_ns(g, -1.0)


func _build_south(g: Node3D) -> void:
	_build_ns(g, 1.0)


func _build_east(g: Node3D) -> void:
	var bay: float = 4.0 * EAST_STRETCH
	for k in 6:
		var z1: float = 12.7 - bay * k
		_place(g, "corridor_vault", Vector3(EAST_X, 0, z1), 0.0, Vector3(1, 1, EAST_STRETCH))
		_place(g, "floor_stone", Vector3(EAST_X - 2.0, 0, z1), 0.0, Vector3(1, 1, EAST_STRETCH))
		var z0: float = z1 - bay
		if k == 3:  # drzwi na klatkę schodową
			_door(g, Vector3(X_EAST, 0, z0), -90.0, true, "Klatka schodowa – zamknięte", Vector3(EAST_STRETCH, 1, 1))
		else:
			_place(g, _wall(), Vector3(X_EAST, 0, z0), -90, Vector3(EAST_STRETCH, 1, 1))
			_place(g, "wainscot", Vector3(X_EAST, 0, z0), -90, Vector3(EAST_STRETCH, 1, 1))
		if k > 0:
			_place(g, "pillar", Vector3(X_EAST, 0, z1), -90)
			_place(g, "pillar", Vector3(EAST_X - 2.0, 0, z1), 90)
	# tympanony nad wejściami w korytarze poprzeczne
	_place(g, "corridor_vault_end", Vector3(EAST_X, 0, -12.3), 0)
	_place(g, "corridor_vault_end", Vector3(EAST_X, 0, 12.3), 180)
	# narożniki: ściana wschodnia na wysokości korytarzy N i S
	_place(g, _wall(), Vector3(X_EAST, 0, -16.7), -90)
	_place(g, _wall(), Vector3(X_EAST, 0, 12.7), -90)


func _build_corners(g: Node3D) -> void:
	for c in [Vector3(X_WEST - 0.7, 0, -16.7), Vector3(X_EAST, 0, -16.7), Vector3(X_WEST - 0.7, 0, 17.4), Vector3(X_EAST, 0, 17.4)]:
		_place(g, "wall_corner", c)


func _door(g: Node3D, pos: Vector3, rot: float, locked: bool, prompt: String = "Zamknięte", sc: Vector3 = Vector3.ONE) -> void:
	_place(g, "wall_doorway", pos, rot, sc)
	var d: Node3D = _place(g, DOOR, pos, rot, sc)
	d.set("locked", locked)
	d.set("prompt_locked", prompt)


func _wall() -> String:
	return ["wall", "wall_b", "wall_c"][_rng.randi() % 3]


# --- światło i wystrój -----------------------------------------------------------------------

func _build_lights(g: Node3D) -> void:
	# pochodnie na filarach (filar wystaje 0.65 m), co drugie przęsło, naprzemiennie
	for k in range(1, 12, 2):
		var x: float = X_EAST - 4.0 * k
		_place(g, TORCH, Vector3(x, 3.4, -16.7 + 0.65), 0)
		_place(g, TORCH, Vector3(x - 4.0, 3.4, 16.7 - 0.65), 180)
	# od strony dziedzińca / sali – przesunięte o przęsło względem ściany zewnętrznej
	for k in range(2, 12, 2):
		var x: float = X_EAST - 4.0 * k
		if x > -31.0 and absf(x) > 1.5:
			_place(g, TORCH, Vector3(x, 3.4, -12.7 - 0.65), 180)
			_place(g, TORCH, Vector3(x - 4.0, 3.4, 12.7 + 0.65), 0)
	var bay: float = 4.0 * EAST_STRETCH
	for k in [1, 3, 5]:
		_place(g, TORCH, Vector3(X_EAST - 0.65, 3.4, 12.7 - bay * k), -90)
	for k in [2, 4]:
		_place(g, TORCH, Vector3(EAST_X - 2.0 + 0.65, 3.4, 12.7 - bay * k), 90)
	# latarnie nad osią co dwa przęsła
	for k in range(1, 12, 2):
		var x: float = X_EAST - 4.0 * k - 2.0
		_place(g, "res://scenes/castle/kit/lantern_lit.tscn", Vector3(x, 4.6, NORTH_Z))
		_place(g, "res://scenes/castle/kit/lantern_lit.tscn", Vector3(x, 4.6, SOUTH_Z))
	# latarnie na skrzyżowaniach i przy drzwiach sali
	for p in [Vector3(EAST_X, 4.6, -6.35), Vector3(EAST_X, 4.6, 6.35), Vector3(0.0, 4.6, SOUTH_Z)]:
		_place(g, "res://scenes/castle/kit/lantern_lit.tscn", p)


func _build_decor(g: Node3D) -> void:
	# chodniki (13 m)
	for x in [11.6, -2.0, -15.6]:
		_place(g, "rug_runner", Vector3(x, 0, NORTH_Z), 90)
		_place(g, "rug_runner", Vector3(x, 0, SOUTH_Z), 90)
	_place(g, "rug_runner", Vector3(EAST_X, 0, 12.2))
	_place(g, "rug_runner", Vector3(EAST_X, 0, -0.6))
	# ławki pod oknami na dziedziniec
	for x in [-29.3, -21.3, -13.3]:
		_place(g, "bench", Vector3(x, 0, -13.35), 0)
		_place(g, "bench", Vector3(x + 4.0, 0, 13.35), 0)
	# parapety
	var sill: Array = ["plant_small", "candle", "book_stack", "plant_small"]
	for i in COURT_X.size():
		if i % 2 == 0:
			_place(g, sill[i % sill.size()], Vector3(COURT_X[i] + 2.0, 1.15, -12.85), _rng.randf_range(0, 360))
		else:
			_place(g, sill[(i + 1) % sill.size()], Vector3(COURT_X[i] + 2.0, 1.15, 12.85), _rng.randf_range(0, 360))
	# rośliny w narożnikach, skrzynie, stoliki
	for p in [Vector3(12.0, 0, -16.0), Vector3(12.0, 0, 16.0), Vector3(-34.6, 0, -16.0), Vector3(-34.6, 0, 16.0),
			Vector3(-2.3, 0, 13.4), Vector3(2.3, 0, 13.4)]:
		_place(g, "plant_pot", p, _rng.randf_range(0, 360))
	_place(g, "chest", Vector3(-9.3, 0, -16.2), 0)
	_place(g, "side_table", Vector3(12.1, 0, 2.0), -90)
	_place(g, "book_stack", Vector3(12.1, 0.78, 2.1), 30)
	_place(g, "candle", Vector3(12.1, 0.78, 1.7))
	_place(g, "side_table", Vector3(6.0, 0, 16.1), 180)
	_place(g, "scroll_basket", Vector3(-30.0, 0, 16.2))
	_place(g, "grandfather_clock", Vector3(-13.3, 0, -16.44), 0)
	# sztandary nad drzwiami i między filarami
	var banners: Array = ["banner_red", "banner_green", "banner_purple"]
	for i in 6:
		var x: float = X_EAST - 2.0 - 8.0 * i
		_place(g, banners[i % 3], Vector3(x, 6.4, -16.6), 0)
		_place(g, banners[(i + 1) % 3], Vector3(x - 4.0, 6.4, 16.6), 180)


func _build_pictures(g: Node3D) -> void:
	## [plik, pozycja (dół-środek na licu ściany), obrót, wysokość]
	var bay: float = 4.0 * EAST_STRETCH
	var pics: Array = [
		["portrait_professor_witch_b", Vector3(-17.3, 1.5, -16.7), 0.0, 1.8],
		["painting_castle_cliff", Vector3(-5.3, 1.7, -16.7), 0.0, 1.6],
		["poster_creatures", Vector3(6.7, 1.5, -16.7), 0.0, 1.5],
		["map_kingdom", Vector3(-29.3, 1.6, -16.7), 0.0, 1.4],
		["portrait_headmaster", Vector3(-13.3, 1.5, 16.7), 180.0, 1.8],
		["poster_potion_ingredients", Vector3(-1.3, 1.5, 16.7), 180.0, 1.5],
		["painting_dragon", Vector3(-29.3, 1.6, 16.7), 180.0, 1.6],
		["notice_board", Vector3(10.7, 1.4, 16.7), 180.0, 1.2],
		["star_chart_constellations", Vector3(X_EAST, 1.7, 12.7 - bay * 1.5), -90.0, 1.7],
		["portrait_headmaster_staff", Vector3(X_EAST, 1.5, 12.7 - bay * 4.5), -90.0, 1.9],
		["clock_face_zodiac", Vector3(8.7, 4.6, 12.7 - bay * 2.5), 90.0, 1.0],
		["crest_academy", Vector3(0.0, 4.4, 12.7), 0.0, 1.2],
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
