extends SceneTree
## Buduje scenes/castle/rooms/dormitory.tscn – dormitorium domu gracza (sala północna 2. piętra,
## za korytarzem północnym, docs/castle_plan.md): pokój wspólny + sypialnia.
## Układ lokalny: wejście z korytarza w x -2..2 na z = 0 (lico muru korytarza od strony pokoju),
## pokój wspólny z 0..-12, ściana działowa z -12..-12.7, sypialnia z -12.7..-24.7; x -8..8.
## W świecie: instancja w (-25.3, 0, -46.8) (drzwi korytarza północnego w x -27.3..-23.3).
## Tkaniny (łóżka, fotele, proporce) barwi HouseTint kolorem domu gracza.
## Użycie: godot --headless -s tools/godot/build_dormitory.gd

const KIT: String = "res://assets/models/castle_kit/"
const OUT: String = "res://scenes/castle/rooms/dormitory.tscn"
const W: float = 8.0
const COMMON_END: float = -12.0
const BED_START: float = -12.7
const NORTH: float = -24.7
const BED_Z: Array = [-14.9, -18.7, -22.5]
const PLAYER_BED: String = "res://scenes/dormitory/player_bed.tscn"
const TORCH: String = "res://scenes/castle/kit/torch_lit.tscn"
const CHANDELIER: String = "res://scenes/castle/kit/chandelier_lit.tscn"
const CANDLE: String = "res://scenes/castle/kit/candle_lit.tscn"

var _root: Node3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 31
	_root = Node3D.new()
	_root.name = "Dormitory"
	_build_shell(_group("Architecture"))
	_build_common_room(_group("CommonRoom"))
	_build_bedroom(_group("Bedroom"))
	_build_lights(_group("Lighting"))
	var spawn: Marker3D = Marker3D.new()
	spawn.name = "EntranceSpawn"
	_add(_root, spawn)
	spawn.position = Vector3(0, 0, -1.5)
	var toon: Node = load("res://scripts/visual/toon_material_applier.gd").new()
	toon.name = "ToonMaterials"
	toon.set("outline_width", 0.006)
	toon.set("macro_noise", load("res://assets/textures/castle/macro_noise.png"))
	toon.set("macro_strength", 0.6)
	toon.set("grime_height", 1.6)
	toon.set("fill_light", 0.12)
	toon.set("normal_strength", 0.5)
	_add(_root, toon)
	var tint: Node = load("res://scripts/castle/house_tint.gd").new()
	tint.name = "HouseTint"
	_add(_root, tint)
	var lm: LightmapGI = LightmapGI.new()
	lm.name = "LightmapGI"  # wypal w edytorze: zaznacz węzeł -> Bake Lightmaps
	lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM
	lm.bounces = 3
	var baked: String = OUT.get_basename() + ".lmbake"
	if ResourceLoader.exists(baked):
		lm.light_data = load(baked)
	_add(_root, lm)
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("BUILD ", OUT, " err=", err)
	_root.free()
	quit(err)


# --- architektura ----------------------------------------------------------------------------

func _build_shell(g: Node3D) -> void:
	# ściany boczne (lewa: rot 90 biegnie w -z; prawa: rot -90 biegnie w +z)
	for z in [0.0, -4.0, -8.0, BED_START, BED_START - 4.0, BED_START - 8.0]:
		_place(g, _wall(), Vector3(-W, 0, z), 90)
		_place(g, _wall(), Vector3(W, 0, z - 4.0), -90)
		_place(g, "wall_crown", Vector3(-W, 0, z), 90)
		_place(g, "wall_crown", Vector3(W, 0, z - 4.0), -90)
		_place(g, "wainscot", Vector3(-W, 0, z), 90)
		_place(g, "wainscot", Vector3(W, 0, z - 4.0), -90)
	# wypełnienie boków w grubości ściany działowej
	_place(g, "wall_half", Vector3(-W, 0, COMMON_END), 90, Vector3(0.35, 1, 1))
	_place(g, "wall_half", Vector3(W, 0, BED_START), -90, Vector3(0.35, 1, 1))
	# ściana działowa z przejściem na środku (lico od strony pokoju wspólnego)
	for e in [[_wall(), -8.0], ["wall_half", -4.0], ["wall_doorway", -2.0], ["wall_half", 2.0], [_wall(), 4.0]]:
		_place(g, e[0], Vector3(e[1], 0, COMMON_END))
		if e[0] != "wall_doorway":
			_place(g, "wainscot_half" if e[0] == "wall_half" else "wainscot", Vector3(e[1], 0, COMMON_END))
	# ściana północna sypialni z oknami na zewnątrz
	for x in [-8.0, -4.0, 0.0, 4.0]:
		_place(g, "wall_window" if x in [-4.0, 0.0] else _wall(), Vector3(x, 0, NORTH))
	_place(g, "res://scenes/castle/kit/window_backdrop.tscn", Vector3(0, 22.0, NORTH - 150.0), 0, Vector3.ONE * 2.2)
	# boazeria od strony pokoju na murze korytarza
	for x in [8.0, 4.0, -4.0]:
		_place(g, "wainscot", Vector3(x, 0, 0), 180)
	for c in [Vector3(-W - 0.7, 0, NORTH), Vector3(W, 0, NORTH)]:
		_place(g, "wall_corner", c)
	# sklepienia, filary, podłoga
	_place(g, "vault_end_16", Vector3(0, 0, 0), 180)
	_place(g, "vault_end_16", Vector3(0, 0, COMMON_END))
	_place(g, "vault_end_16", Vector3(0, 0, BED_START), 180)
	_place(g, "vault_end_16", Vector3(0, 0, NORTH))
	for z in [0.0, -4.0, -8.0, BED_START, BED_START - 4.0, BED_START - 8.0]:
		_place(g, "vault_16", Vector3(0, 0, z))
		for ix in 4:
			_place(g, "floor_wood", Vector3(-W + ix * 4.0, 0, z))
	for z in [-4.0, -8.0, BED_START - 4.0, BED_START - 8.0]:
		_place(g, "pillar", Vector3(-W, 0, z), 90)
		_place(g, "pillar", Vector3(W, 0, z), -90)
		_place(g, "vault_rib_16", Vector3(0, 0, z))
	for x in [-8.0, 0.0]:  # pas podłogi pod ścianą działową
		_place(g, "floor_wood", Vector3(x, 0, COMMON_END), 0, Vector3(2, 1, 0.175))


func _wall() -> String:
	return ["wall", "wall_b", "wall_c"][_rng.randi() % 3]


# --- pokój wspólny ---------------------------------------------------------------------------

func _build_common_room(g: Node3D) -> void:
	_place(g, "res://scenes/castle/kit/fireplace_lit.tscn", Vector3(-W, 0, -6.0), 90)
	_place(g, "rug_square", Vector3(-4.6, 0.005, -6.0), 90)
	_place(g, "sofa", Vector3(-2.6, 0, -6.0), -90)
	_place(g, "armchair", Vector3(-4.8, 0, -3.4), 190)
	_place(g, "armchair", Vector3(-4.8, 0, -8.6), -10)
	_place(g, "side_table", Vector3(-2.7, 0, -3.6))
	_place(g, CANDLE, Vector3(-2.7, 0.745, -3.6))
	# kącik nauki
	_place(g, "desk", Vector3(3.6, 0, -6.0), 90)
	for z in [-6.7, -5.3]:
		_place(g, "stool", Vector3(4.4, 0, z))
		_place(g, "stool", Vector3(2.8, 0, z))
	_place(g, "book_stack", Vector3(3.6, 0.8, -6.5), 20)
	_place(g, "book_open", Vector3(3.5, 0.8, -5.6), -80)
	_place(g, CANDLE, Vector3(3.7, 0.8, -6.0))
	for z in [-2.5, -9.5]:
		_place(g, "bookshelf", Vector3(W, 0, z), -90)
	_place(g, "grandfather_clock", Vector3(W, 0, -6.0), -90)
	_place(g, "coat_rack", Vector3(-4.0, 1.9, -0.05), 180)
	_place(g, "chest", Vector3(6.6, 0, -11.3))
	for x in [-6.0, 6.0]:
		_place(g, "banner_house", Vector3(x, 5.6, COMMON_END + 0.05))
		_place(g, "banner_house", Vector3(x, 5.6, -0.05), 180)


# --- sypialnia -------------------------------------------------------------------------------

func _build_bedroom(g: Node3D) -> void:
	for i in BED_Z.size():
		var z: float = BED_Z[i]
		for side in [-1.0, 1.0]:
			var pos: Vector3 = Vector3(side * (W - 1.15), 0, z)
			var rot: float = 90.0 if side < 0.0 else -90.0  # wezgłowie przy ścianie
			if side < 0.0 and i == 1:
				_place(g, PLAYER_BED, pos, rot).name = "PlayerBed"
			else:
				_place(g, "bed_canopy", pos, rot)
			_place(g, "chest", Vector3(side * (W - 2.7), 0, z), rot)
			if i < BED_Z.size() - 1:  # stolik między łóżkami
				var tz: float = z - 1.9
				_place(g, "side_table", Vector3(side * (W - 0.6), 0, tz))
				_place(g, CANDLE, Vector3(side * (W - 0.6), 0.745, tz))
	_place(g, "rug_square", Vector3(0, 0.005, -18.7), 90, Vector3(1.6, 1.0, 1.0))
	for x in [-6.0, 6.0]:
		_place(g, "banner_house", Vector3(x, 5.6, NORTH + 0.05))
	_place(g, "plant_pot", Vector3(-2.6, 0, NORTH + 0.5))


# --- światło ---------------------------------------------------------------------------------

func _build_lights(g: Node3D) -> void:
	for z in [-4.0, -8.0, BED_START - 4.0, BED_START - 8.0]:
		_place(g, TORCH, Vector3(-W + 0.65, 3.4, z), 90)
		_place(g, TORCH, Vector3(W - 0.65, 3.4, z), -90)
	_place(g, CHANDELIER, Vector3(0, 5.2, -6.0), 22.5)
	_place(g, CHANDELIER, Vector3(0, 5.2, -18.7), 22.5)


# --- narzędzia -------------------------------------------------------------------------------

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
	inst.scale = sc
	_add(parent, inst)
	return inst
