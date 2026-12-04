extends SceneTree
## Składa salę zaklęć z kitu zamku i zapisuje scenę.
## Użycie: godot --headless -s tools/godot/build_spell_classroom.gd
## Układ (Godot): wnętrze x -8..8, z -12..12; podest (scena) z -12..-4, wejście w z=+12.

const KIT: String = "res://assets/models/castle_kit/"
const OUT: String = "res://scenes/castle/rooms/spell_classroom.tscn"
const STAGE_H: float = 0.8
const W: float = 8.0  # połowa szerokości
const L: float = 12.0  # połowa długości

var _root: Node3D


func _init() -> void:
	_root = Node3D.new()
	_root.name = "SpellClassroom"
	_build_shell(_group("Architecture"))
	_build_furniture(_group("Furniture"))
	_build_props(_group("Props"))
	_build_lighting(_group("Lighting"))
	_build_training(_group("Training"))
	_build_markers(_group("Connections"))
	var toon: Node = load("res://scripts/visual/toon_material_applier.gd").new()
	toon.name = "ToonMaterials"
	toon.set("outline_width", 0.006)
	_add(_root, toon)
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("BUILD ", OUT, " err=", err)
	_root.free()
	quit(err)


func _group(n: String) -> Node3D:
	var g: Node3D = Node3D.new()
	g.name = n
	_add(_root, g)
	return g


func _add(parent: Node, n: Node) -> Node:
	parent.add_child(n, true)
	n.owner = _root
	return n


func _place(parent: Node, res: String, pos: Vector3, rot_y_deg: float = 0.0, scale: float = 1.0) -> Node3D:
	var path: String = res if res.begins_with("res://") else KIT + res + ".gltf"
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	if scale != 1.0:
		inst.scale = Vector3.ONE * scale
	_add(parent, inst)
	return inst


func _build_shell(g: Node3D) -> void:
	var window_bays: Array = [8.0, 4.0, 0.0, -8.0]  # lewa ściana (okna), z początku elementu
	for i in 4:
		var x: float = -W + i * 4.0
		_place(g, "wall_door_raised" if i == 3 else "wall", Vector3(x, 0, -L))  # przód (scena)
		_place(g, "wall_door" if i == 1 else "wall", Vector3(-x, 0, L), 180)  # tył (wejście)
	for i in 6:
		var z: float = L - i * 4.0
		_place(g, "wall_window" if z in window_bays else "wall", Vector3(-W, 0, z), 90)
		_place(g, "wall", Vector3(W, 0, -z), -90)
	for c in [Vector3(-W - 0.7, 0, -L), Vector3(W, 0, -L), Vector3(-W - 0.7, 0, L + 0.7), Vector3(W, 0, L + 0.7)]:
		_place(g, "wall_corner", c)
	for z in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		_place(g, "pillar", Vector3(-W, 0, z), 90)
		_place(g, "pillar", Vector3(W, 0, z), -90)
		_place(g, "vault_rib_16", Vector3(0, 0, z))
	for i in 6:
		_place(g, "vault_16", Vector3(0, 0, -L + 4.0 + i * 4.0))
	_place(g, "vault_end_16", Vector3(0, 0, -L))
	_place(g, "vault_end_16", Vector3(0, 0, L), 180)
	for ix in 4:
		var x: float = -W + ix * 4.0
		for iz in 4:
			_place(g, "floor_stone", Vector3(x, 0, iz * 4.0))
		_place(g, "stage_floor", Vector3(x, 0, -8))
		_place(g, "stage_floor", Vector3(x, 0, -4))
		_place(g, "stage_edge", Vector3(x, 0, -4))
	_place(g, "stage_stairs", Vector3(0, 0, -4))
	_place(g, "tower_stairs", Vector3(6, STAGE_H, -10))


func _build_furniture(g: Node3D) -> void:
	var items: Array = ["book_closed", "book_open", "inkwell", "book_stack"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for x in [-5.0, 0.0, 5.0]:
		for z in [0.8, 4.2, 7.6]:
			_place(g, "desk", Vector3(x, 0, z))
			_place(g, "bench", Vector3(x, 0, z + 0.85))
			for side in [-0.5, 0.5]:
				var item: String = items[rng.randi() % items.size()]
				_place(g, item, Vector3(x + side + rng.randf_range(-0.2, 0.2), 0.8, z + rng.randf_range(-0.1, 0.12)), rng.randf_range(-25, 25))
	var s: float = STAGE_H
	_place(g, "teacher_desk", Vector3(-4.6, s, -7.2))
	_place(g, "teacher_chair", Vector3(-4.6, s, -8.2))
	_place(g, "chalkboard", Vector3(-4.6, s + 1.4, -L))
	_place(g, "res://scenes/castle/kit/fireplace_lit.tscn", Vector3(1.0, s, -L))
	_place(g, "bookshelf", Vector3(-1.6, s, -L))
	_place(g, "bookshelf", Vector3(3.6, s, -L))
	_place(g, "side_table", Vector3(-6.7, s, -10.6))
	_place(g, "stool", Vector3(-5.8, s, -10.2))


func _build_props(g: Node3D) -> void:
	var top: float = STAGE_H + 0.86
	_place(g, "globe", Vector3(-3.9, top, -7.35), 30)
	_place(g, "book_stack", Vector3(-5.4, top, -7.1), 10)
	_place(g, "book_open", Vector3(-4.5, top, -6.95))
	_place(g, "potion_pink", Vector3(-5.0, top, -6.9))
	_place(g, "potion_green", Vector3(-4.85, top, -7.15))
	_place(g, "inkwell", Vector3(-4.05, top, -6.9))
	_place(g, "globe", Vector3(-6.7, STAGE_H + 0.745, -10.6), -20, 1.4)
	_place(g, "book_stack", Vector3(-6.3, STAGE_H, -6.8), 40)
	_place(g, "book_stack", Vector3(-6.3, STAGE_H + 0.18, -6.8), 75)
	_place(g, "book_stack", Vector3(-2.7, STAGE_H, -11.6), -15)
	var banners: Array = [["banner_green", Vector3(W, 6.3, -10), -90], ["banner_red", Vector3(W, 6.3, -2), -90],
		["banner_purple", Vector3(W, 6.3, 6), -90], ["banner_red", Vector3(-W, 6.3, 10), 90],
		["banner_green", Vector3(-W, 6.3, -6), 90], ["banner_purple", Vector3(-7.0, 6.3, -L), 0],
		["banner_green", Vector3(-W + 4.0, 6.3, L), 180], ["banner_purple", Vector3(W - 1.0, 6.3, L), 180]]
	for b in banners:
		_place(g, b[0], b[1], b[2])


func _build_lighting(g: Node3D) -> void:
	var torch: String = "res://scenes/castle/kit/torch_lit.tscn"
	for z in [-8.0, 0.0, 8.0]:
		_place(g, torch, Vector3(-W + 0.65, 3.4, z), 90)
		_place(g, torch, Vector3(W - 0.65, 3.4, z), -90)
	_place(g, torch, Vector3(0.3, 2.6, L), 180)
	_place(g, torch, Vector3(3.7, 2.6, L), 180)
	_place(g, torch, Vector3(4.3, STAGE_H + 2.6, -L))
	var candle: String = "res://scenes/castle/kit/candle_lit.tscn"
	var top: float = STAGE_H + 0.86
	_place(g, candle, Vector3(-5.65, top, -7.45))
	_place(g, candle, Vector3(-3.55, top, -7.0))
	_place(g, candle, Vector3(-6.9, STAGE_H + 0.745, -10.35))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.light_volumetric_fog_energy = 2.5
	_add(g, sun)
	sun.basis = Basis.looking_at(Vector3(1.0, -0.75, -0.35).normalized(), Vector3.UP)
	sun.position = Vector3(0, 10, 0)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "WorldEnvironment"
	env.environment = load("res://assets/materials/classroom_environment.tres")
	_add(g, env)


func _build_training(g: Node3D) -> void:
	_place(g, "res://scenes/castle/kit/rune_frame.tscn", Vector3(0.3, STAGE_H, -8.2))
	_place(g, "res://scenes/training/training_dummy.tscn", Vector3(-1.2, STAGE_H, -9.4), 10)
	_place(g, "res://scenes/training/training_dummy.tscn", Vector3(1.9, STAGE_H, -9.4), -10)


func _build_markers(g: Node3D) -> void:
	## Punkty łączenia z resztą zamku (przyszłe korytarze / gabinet) i start gracza.
	var marks: Array = [["EntranceDoor", Vector3(2, 0, L + 0.7), 0.0], ["OfficeDoor", Vector3(6, STAGE_H + 1.6, -L - 0.7), 180.0],
		["PlayerSpawn", Vector3(2, 0, 10.0), 0.0]]
	for m in marks:
		var mk: Marker3D = Marker3D.new()
		mk.name = m[0]
		mk.position = m[1]
		mk.rotation_degrees.y = m[2]
		_add(g, mk)
