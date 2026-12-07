extends SceneTree
## Buduje scenes/castle/rooms/dormitory.tscn – dwupiętrowe dormitorium domu gracza (sala północna 2. piętra,
## za korytarzem północnym, docs/castle_plan.md). Wyposażenie pokoi: dormitory_rooms.gd.
## Układ lokalny: wejście z korytarza w x -2..2 na z = 0; x -8..8, z 0..-24.7; strop piętra na y = FH.
##  Parter: pokój wspólny z 0..-12.45 (kominek, schody pod ścianą wschodnią x 6.65..7.85, z -4.41..-9.45),
##   za ścianką: czytelnia (x -8..0) i pokój gier (x 0..8), z -12.7..-24.7, okna na północ.
##  Piętro: korytarz z -9.45..-12.45; sypialnie zamknięte: płd.-zach., płd.-wsch., płn.-wsch.;
##   sypialnia gracza płn.-zach. (x -8..0, z -12.7..-24.7) z PlayerBed (węzeł Bedroom/PlayerBed).
## W świecie: instancja w (-25.3, 0, -46.8). Tkaniny barwi HouseTint kolorem domu gracza.
## Użycie: godot --headless -s tools/godot/build_dormitory.gd

const Builder: GDScript = preload("res://tools/godot/dorm_builder.gd")
const Rooms: GDScript = preload("res://tools/godot/dormitory_rooms.gd")
const OUT: String = "res://scenes/castle/rooms/dormitory.tscn"
const DOOR: String = "res://scenes/dormitory/dorm_door.tscn"
const W: float = 8.0
const NORTH: float = -24.7
const FH: float = 3.7
const CEIL: float = 7.35  # wierzch stropu nad piętrem (spód 7.05, tuż nad koroną murów)
const CROSS: float = -12.45  # lico ścianek poprzecznych (pokój wspólny / korytarz od południa)
const CORR_S: float = -9.45  # lico południowej ściany korytarza
const WELL_X: float = 6.65  # zachodnia krawędź otworu schodów
const WELL_Z: Array = [-5.45, -9.45]
const LOCKED_TEXT: String = "Zamknięte – cudza sypialnia"

var _b: RefCounted
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 31
	_b = Builder.new("Dormitory")
	_build_outer(_b.group("Architecture"))
	_build_ground(_b.group("GroundFloor"))
	_build_upper(_b.group("UpperFloor"))
	Rooms.new(_b).build()
	var spawn: Marker3D = Marker3D.new()
	spawn.name = "EntranceSpawn"
	_b.add(_b.root, spawn)
	spawn.position = Vector3(0, 0, -1.5)
	var toon: Node = load("res://scripts/visual/toon_material_applier.gd").new()
	toon.name = "ToonMaterials"
	toon.set("outline_width", 0.006)
	toon.set("macro_noise", load("res://assets/textures/castle/macro_noise.png"))
	toon.set("macro_strength", 0.6)
	toon.set("grime_height", 1.6)
	toon.set("fill_light", 0.14)
	toon.set("normal_strength", 0.5)
	_b.add(_b.root, toon)
	var tint: Node = load("res://scripts/castle/house_tint.gd").new()
	tint.name = "HouseTint"
	_b.add(_b.root, tint)
	var lm: LightmapGI = LightmapGI.new()
	lm.name = "LightmapGI"  # wypal w edytorze: zaznacz węzeł -> Bake Lightmaps
	lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM
	lm.bounces = 3
	_b.add(_b.root, lm)
	quit(_b.save(OUT))


# --- mury zewnętrzne, stropy --------------------------------------------------------------------

func _build_outer(g: Node3D) -> void:
	for z in [0.0, -4.0, -8.0, -12.0, -16.0, -20.0]:
		_b.place(g, _wall(), Vector3(-W, 0, z), 90)
		_b.place(g, _wall(), Vector3(W, 0, z - 4.0), -90)
		for y in [0.0, FH]:
			_b.place(g, "wainscot", Vector3(-W, y, z), 90)
			_b.place(g, "wainscot", Vector3(W, y, z - 4.0), -90)
	_b.place(g, "wall_half", Vector3(-W, 0, -24.0), 90, Vector3(0.35, 1, 1))
	_b.place(g, "wall_half", Vector3(W, 0, NORTH), -90, Vector3(0.35, 1, 1))
	for x in [-8.0, -4.0, 0.0, 4.0]:
		_b.place(g, "wall_window_double", Vector3(x, 0, NORTH))
	_b.place(g, "res://scenes/castle/kit/window_backdrop.tscn", Vector3(0, 22.0, NORTH - 150.0), 0, Vector3.ONE * 2.2)
	for c in [Vector3(-W - 0.7, 0, NORTH), Vector3(W, 0, NORTH)]:
		_b.place(g, "wall_corner", c)
	# boazeria na murze korytarza (od strony pokoju; rot 180 biegnie w -x), przerwa na drzwi x -2..2
	for e in [["wainscot", 8.0], ["wainscot_half", 4.0], ["wainscot_half", -2.0], ["wainscot", -4.0]]:
		_b.place(g, e[0], Vector3(e[1], 0, 0), 180)
	for ix in 4:
		for iz in 7:
			_b.place(g, "floor_wood", Vector3(-W + ix * 4.0, 0, -iz * 4.0), 0, Vector3(1, 1, 0.175 if iz == 6 else 1.0))
	# strop parteru z otworem na schody i strop nad piętrem
	var fl: Node3D = _b.group("Floors", g)
	_b.slab(fl, -W, WELL_X, 0.0, NORTH, FH, "dorm_floor", "dorm_floor_plain")
	_b.slab(fl, WELL_X, W, 0.0, WELL_Z[0], FH, "dorm_floor", "dorm_floor_plain")
	_b.slab(fl, WELL_X, W, WELL_Z[1], NORTH, FH, "dorm_floor", "dorm_floor_plain")
	_b.slab(fl, -W, W, 0.0, NORTH, CEIL, "dorm_floor", "dorm_floor_plain")


func _wall() -> String:
	return ["wall", "wall_b", "wall_c"][_rng.randi() % 3]


# --- parter ------------------------------------------------------------------------------------

func _build_ground(g: Node3D) -> void:
	for e in [["dorm_partition", -8.0], ["dorm_partition_arch", -4.0], ["dorm_partition_arch", 0.0], ["dorm_partition", 4.0]]:
		_b.place(g, e[0], Vector3(e[1], 0, CROSS))
	for e in [["dorm_partition", -12.7], ["dorm_partition_arch", -16.7], ["dorm_partition", -20.7]]:
		_b.place(g, e[0], Vector3(0.125, 0, e[1]), 90)
	_b.place(g, "dorm_stairs", Vector3(7.25, 0, WELL_Z[1] + 5.04)).name = "Stairs"


# --- piętro ------------------------------------------------------------------------------------

func _build_upper(g: Node3D) -> void:
	# korytarz: ściana południowa (rot 180, biegnie w -x) i północna
	var south: Array = [["door", 6.4, true], ["dorm_partition", 2.4], ["door", -1.6, true], ["dorm_partition", -5.6, 0.6]]
	for e in south:
		_wall_or_door(g, e, Vector3(e[1], FH, CORR_S), 180)
	var north: Array = [["dorm_partition", -8.0], ["door", -4.0, false], ["door", 0.0, true], ["dorm_partition", 4.0]]
	for e in north:
		_wall_or_door(g, e, Vector3(e[1], FH, CROSS), 0)
	# ścianki między sypialniami (x = 0) i ściana klatki schodowej (x = 6.4)
	for z in [0.0, -4.0, -8.0]:
		_b.place(g, "dorm_partition", Vector3(0.125, FH, z), 90, Vector3(0.3 if z == -8.0 else 1.0, 1, 1))
	for z in [-12.7, -16.7, -20.7]:
		_b.place(g, "dorm_partition", Vector3(0.125, FH, z), 90)
	for z in [-9.2, -5.2, -1.2]:
		_b.place(g, "dorm_partition", Vector3(6.4, FH, z), -90, Vector3(0.3 if z == -1.2 else 1.0, 1, 1))
	_b.place(g, "dorm_railing", Vector3(WELL_X, FH, WELL_Z[0]), 0, Vector3((W - WELL_X) / 4.0, 1, 1))


func _wall_or_door(g: Node3D, e: Array, pos: Vector3, rot: float) -> void:
	if e[0] != "door":
		_b.place(g, e[0], pos, rot, Vector3(e[2] if e.size() > 2 else 1.0, 1, 1))
		return
	_b.place(g, "dorm_partition_door", pos, rot)
	var door: Node3D = _b.place(g, DOOR, pos, rot)
	door.set("locked", e[2])
	door.set("prompt_locked", LOCKED_TEXT)
	if not e[2]:
		door.name = "PlayerRoomDoor"
