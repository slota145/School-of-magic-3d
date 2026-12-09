extends SceneTree
## Klub pojedynków z salą treningową (parter, na zachód od krużganka południowego dziedzińca).
## Użycie: godot --headless -s tools/godot/build_duel_club.gd → scenes/castle/rooms/duel_club.tscn
## (+ scenes/npc/placements/duel_club_npcs.tscn). Instancja w świecie: (-78, -7, 12).
## Układ lokalny: sala x -10..10, z 0.7..32.7, ściany w dwóch kondygnacjach (14 m), sklepienie od y=7;
## przedsionek x 10.7..14.7, z 0.7..4.7 (drzwi do krużganka w x=14.7); sala treningowa z 33.4..49.4, 7 m.

const Builder: GDScript = preload("res://tools/godot/dorm_builder.gd")
const Props: GDScript = preload("res://tools/godot/courtyard_props.gd")
const Ornament: GDScript = preload("res://tools/godot/courtyard_ornament.gd")
const DuelHall: GDScript = preload("res://tools/godot/duel_hall.gd")
const Training: GDScript = preload("res://tools/godot/duel_training.gd")
const OUT: String = "res://scenes/castle/rooms/duel_club.tscn"
const OUT_NPCS: String = "res://scenes/npc/placements/duel_club_npcs.tscn"
const DOOR: String = "res://scenes/castle/kit/castle_door.tscn"
const TORCH: String = "res://scenes/castle/kit/torch_lit.tscn"
const W: float = 10.0
const Z0: float = 0.7
const Z1: float = 32.7  # południowa ściana sali
const T0: float = 33.4  # sala treningowa
const T1: float = 49.4
const HOUSES: Array = ["zmierzch", "pelnia", "now", "jutrzenka"]

var b: RefCounted
var p: RefCounted
var orn: RefCounted
var _sx: Vector3 = Vector3(W / 8.0, 1, 1)  # sklepienie 16 m → 20 m


func _init() -> void:
	b = Builder.new("DuelClub")
	p = Props.new(b)
	orn = Ornament.new(p)
	_hall_shell(b.group("Architecture"))
	_training_shell(b.group("TrainingArchitecture"))
	DuelHall.new(b, p).build(b.group("Hall"))
	Training.new(b, p, T0).build(b.group("Training"))
	_lighting(b.group("Lighting"))
	_decor(b.group("Decor"))
	var toon: Node = load("res://scripts/visual/toon_material_applier.gd").new()
	toon.name = "ToonMaterials"
	for kv in [["outline_width", 0.006], ["macro_noise", load("res://assets/textures/castle/macro_noise.png")],
			["macro_strength", 0.6], ["grime_height", 1.6], ["fill_light", 0.07], ["normal_strength", 0.5]]:
		toon.set(kv[0], kv[1])
	b.add(b.root, toon)
	var lm: LightmapGI = LightmapGI.new()
	lm.name = "LightmapGI"  # wypal w edytorze
	lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM
	lm.bounces = 3
	if ResourceLoader.exists(OUT.get_basename() + ".lmbake"):
		lm.light_data = load(OUT.get_basename() + ".lmbake")
	b.add(b.root, lm)
	var err: int = b.save(OUT)
	if err == OK:
		err = _npcs()
	quit(err)


func _wall() -> String:
	return ["wall", "wall_b", "wall_c"][p.rng.randi() % 3]


func _hall_shell(g: Node3D) -> void:
	for tier in 2:
		var y: float = tier * 7.0
		for i in 5:  # północ (rot 0) i południe (rot 180)
			var x: float = -W + i * 4.0
			b.place(g, "wall_window_stained" if tier == 1 and i == 2 else _wall(), Vector3(x, y, Z0))
			var sx: float = W - i * 4.0
			if tier == 0 and i == 2:
				b.place(g, "wall_doorway", Vector3(sx, y, Z1), 180)
				b.place(g, DOOR, Vector3(sx, y, Z1), 180).name = "TrainingDoor"
			else:
				b.place(g, _wall(), Vector3(sx, y, Z1), 180)
		for i in 8:
			var zw: float = Z1 - i * 4.0  # zachód: rot 90 od większego z
			b.place(g, "wall_window" if tier == 1 else _wall(), Vector3(-W, y, zw), 90)
			var ze: float = Z0 + i * 4.0  # wschód: rot -90 od mniejszego z
			if i == 0 and tier == 0:
				b.place(g, "wall_doorway", Vector3(W, y, ze), -90)
				b.place(g, DOOR, Vector3(W, y, ze), -90).name = "EntranceDoor"
			elif not (i == 0 and tier == 1):  # tu stoi już ściana końca korytarza piętra
				b.place(g, "wall_window" if tier == 1 else _wall(), Vector3(W, y, ze), -90)
		for c in [Vector3(-W - 0.7, y, Z0), Vector3(W, y, Z0), Vector3(-W - 0.7, y, Z1 + 0.7), Vector3(W, y, Z1 + 0.7)]:
			b.place(g, "wall_corner", c)
		for i in 7:
			var z: float = Z0 + 4.0 + i * 4.0
			b.place(g, "pillar", Vector3(-W, y, z), 90)
			b.place(g, "pillar", Vector3(W, y, z), -90)
	for i in 8:
		var zw: float = Z1 - i * 4.0
		b.place(g, "wall_crown", Vector3(-W, 7, zw), 90)
		if i < 7:
			b.place(g, "wall_crown", Vector3(W, 7, Z0 + 4.0 + i * 4.0), -90)
		b.place(g, "vault_16", Vector3(0, 7, Z0 + 4.0 + i * 4.0), 0, _sx)
		if i < 7:
			b.place(g, "vault_rib_16", Vector3(0, 7, Z0 + 4.0 + i * 4.0), 0, _sx)
	b.place(g, "vault_end_16", Vector3(0, 7, Z0), 0, _sx)
	b.place(g, "vault_end_16", Vector3(0, 7, Z1), 180, _sx)
	b.slab(g, -W, W, Z1, Z0, 0.0, "floor_stone", "floor_stone")
	# przedsionek pod końcem korytarza piętra
	b.place(g, _wall(), Vector3(W + 0.7, 0, Z0))
	b.place(g, _wall(), Vector3(W + 4.7, 0, Z0 + 4.0), 180)
	b.place(g, "floor_stone", Vector3(W + 0.7, 0, Z0 + 4.0))
	b.place(g, "corridor_vault", Vector3(W + 4.7, 0, Z0 + 2.0), 90, Vector3(1, 0.81, 1))
	b.place(g, TORCH, Vector3(W + 2.7, 3.2, Z0), 0)


func _training_shell(g: Node3D) -> void:
	for i in 4:
		b.place(g, "wall_window" if i % 2 == 1 else _wall(), Vector3(-W, 0, T1 - i * 4.0), 90)
		b.place(g, "wall_window" if i % 2 == 0 else _wall(), Vector3(W, 0, T0 + i * 4.0), -90)
		b.place(g, "wall_crown", Vector3(-W, 0, T1 - i * 4.0), 90)
		b.place(g, "wall_crown", Vector3(W, 0, T0 + i * 4.0), -90)
		b.place(g, "vault_16", Vector3(0, 0, T0 + 4.0 + i * 4.0), 0, _sx)
	for i in 5:
		b.place(g, _wall(), Vector3(W - i * 4.0, 0, T1), 180)
	for c in [Vector3(-W - 0.7, 0, T1 + 0.7), Vector3(W, 0, T1 + 0.7)]:
		b.place(g, "wall_corner", c)
	for z in [T0 + 4.0, T0 + 8.0, T0 + 12.0]:
		b.place(g, "pillar", Vector3(-W, 0, z), 90)
		b.place(g, "pillar", Vector3(W, 0, z), -90)
		b.place(g, "vault_rib_16", Vector3(0, 0, z), 0, _sx)
	b.place(g, "vault_end_16", Vector3(0, 0, T0), 0, _sx)
	b.place(g, "vault_end_16", Vector3(0, 0, T1), 180, _sx)
	b.slab(g, -W, W, T1, T0, 0.0, "floor_stone", "floor_stone")


func _lighting(g: Node3D) -> void:
	for z in [8.7, 16.7, 24.7]:
		b.place(g, "res://scenes/castle/kit/chandelier_lit.tscn", Vector3(0, 10.5, z), 22.5)
	for z in [T0 + 4.0, T0 + 12.0]:
		b.place(g, "res://scenes/castle/kit/chandelier_lit.tscn", Vector3(0, 5.2, z), 22.5)
	for i in 8:
		var z: float = Z0 + 2.0 + i * 4.0
		b.place(g, TORCH, Vector3(-W + 0.65, 4.4, z), 90)
		if i > 0:
			b.place(g, TORCH, Vector3(W - 0.65, 4.4, z), -90)
	for z in [T0 + 2.0, T0 + 10.0, T0 + 14.0]:
		b.place(g, TORCH, Vector3(-W + 0.65, 3.2, z), 90)
		b.place(g, TORCH, Vector3(W - 0.65, 3.2, z), -90)
	for x in [-6.0, 6.0]:
		b.place(g, TORCH, Vector3(x, 3.2, Z1), 180)
		b.place(g, TORCH, Vector3(x, 3.2, T0), 0)


func _decor(g: Node3D) -> void:
	for i in 7:  # sztandary domów na filarach górnej kondygnacji
		var z: float = Z0 + 4.0 + i * 4.0
		var tex: Texture2D = load("res://assets/textures/castle/banner_house_%s.png" % HOUSES[i % 4])
		orn.banner(g, Vector3(-W + 0.75, 10.0, z), Vector3.RIGHT, tex, 3.2)
		orn.banner(g, Vector3(W - 0.75, 10.0, z), Vector3.LEFT, load("res://assets/textures/castle/banner_house_%s.png" % HOUSES[(i + 2) % 4]), 3.2)
	orn.banner(g, Vector3(0, 6.0, Z0 + 0.25), Vector3.BACK, load("res://assets/textures/castle/tapestry_school.png"), 4.5)
	orn.banner(g, Vector3(0, 10.2, Z1 - 0.25), Vector3.FORWARD, load("res://assets/textures/castle/tapestry_school.png"), 4.5)


## Widzowie na trybunach, dwoje pojedynkujących się na scenie, nauczyciel przy scenie.
func _npcs() -> int:
	var root: Node3D = Node3D.new()
	root.name = "DuelClubNpcs"
	var spot: Script = load("res://scripts/npc/npc_spot.gd")
	var lines: Resource = load("res://data/npc/student_lines.tres")
	var kinds: Array = ["purple_girl", "navy_boy", "coral_girl", "silver_boy", "purple_boy", "navy_girl", "coral_boy", "silver_girl"]
	var seats: Array = [[1.0, 0, 11.0], [1.0, 1, 13.5], [1.0, 2, 20.0], [1.0, 0, 23.5], [-1.0, 1, 10.0], [-1.0, 0, 16.0],
		[-1.0, 2, 18.5], [-1.0, 1, 25.0]]
	for k in seats.size():
		var s: Array = DuelHall.seat(seats[k][0], seats[k][1], seats[k][2])
		var m: Marker3D = _spot(root, "Spectator%d" % k, spot, kinds[k], lines, s[0], s[1])
		m.set("base_animation", &"basic/sitting_1")
		m.set("scale_jitter", 0.0)
	var duel: Node3D = Node3D.new()
	duel.name = "DuelPractice"
	duel.set_script(load("res://scripts/npc/duel_practice.gd"))
	root.add_child(duel)
	var a: Marker3D = _spot(duel, "Duelist0", spot, "coral_boy", lines, Vector3(0, DuelHall.STAGE_H, 12.3), Vector3.BACK)
	var c: Marker3D = _spot(duel, "Duelist1", spot, "purple_girl", lines, Vector3(0, DuelHall.STAGE_H, 23.1), Vector3.FORWARD)
	for m in [a, c]:
		m.set("wand_drawn", true)
	duel.set("spot_a", a)
	duel.set("spot_b", c)
	var t: Marker3D = _spot(root, "Teacher", spot, "", load("res://data/npc/professor_spells_lines.tres"),
		Vector3(-3.4, 0, 30.2), Vector3(0.3, 0, -1))
	t.set("npc_scene", load("res://scenes/npc/characters/npc_teacher_astronomer.tscn"))
	for n in root.find_children("*", "", true, false):
		n.owner = root
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT_NPCS)
	print("BUILD ", OUT_NPCS, " err=", err)
	root.free()
	return err


func _spot(parent: Node, n: String, script: Script, kind: String, lines: Resource, at: Vector3, face: Vector3) -> Marker3D:
	var m: Marker3D = Marker3D.new()
	m.name = n
	m.set_script(script)
	parent.add_child(m)
	m.position = at
	m.rotation.y = atan2(face.x, face.z)
	if kind != "":
		m.set("npc_scene", load("res://scenes/npc/characters/npc_student_%s.tscn" % kind))
	m.set("lines", lines)
	m.set("turn_to_player", false)
	return m
