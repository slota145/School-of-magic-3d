extends SceneTree
## Buduje rozstawienie NPC (NpcSpot – postacie powstają w grze, poza lightmapami):
##   scenes/npc/placements/spell_classroom_npcs.tscn  – nauczyciel na podwyższeniu + uczniowie w ławkach
##   scenes/npc/placements/potion_classroom_npcs.tscn – nauczyciel przy kociołku + uczniowie przy stanowiskach
##     (układ sali eliksirów jest lustrem sali zaklęć: z -> -z; instancja w z = -29.4 jak PotionClassroom)
##   scenes/npc/placements/corridor_npcs.tscn – spacerowicze po korytarzach (Path3D w kształcie U) i grupki
## Współrzędne mebli z tools/godot/build_spell_classroom.gd i build_courtyard_corridors.gd.
## Uruchom: godot --headless -s tools/godot/build_npc_spots.gd

const OUT: String = "res://scenes/npc/placements/%s.tscn"
const STUDENT: String = "res://scenes/npc/npc_student.tscn"
const PROFESSOR: String = "res://scenes/npc/npc_professor.tscn"
const OUTFITS: Array[String] = ["purple", "silver", "gold", "copper"]
const GESTURES: Array[StringName] = [&"gestures/head_nod_yes", &"gestures/happy_hand_gesture", &"gestures/thoughtful_head_shake",
	&"gestures/acknowledging", &"gestures/weight_shift", &"gestures/look_away_gesture"]
const TEACHER_GESTURES: Array[StringName] = [&"gestures/happy_hand_gesture", &"gestures/dismissing_gesture",
	&"gestures/lengthy_head_nod", &"gestures/thoughtful_head_shake"]
const STAGE_H: float = 0.8
const SEAT_Z: float = 0.663  # od biurka do miejsca modelu (biodra nad ławką z + 0.85)
const STATION_STAND: float = 0.75
## Korytarze (build_courtyard_corridors.gd): osie N/S/E i zachodni koniec (zamknięte skrzydło)
const NORTH_Z: float = -44.1
const SOUTH_Z: float = 14.7
const EAST_X: float = 10.7
const WEST_END: float = -60.0
const CORNER_R: float = 1.5

var _root: Node3D
var _outfits: Array[Texture2D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 2024
	for o in OUTFITS:
		_outfits.append(load("res://assets/models/student/variants/student_%s.png" % o))
	_save("spell_classroom_npcs", _spells())
	_save("potion_classroom_npcs", _potions())
	_save("corridor_npcs", _corridor())
	quit()


func _spells() -> Node3D:
	_root = _new_root("SpellClassroomNpcs")
	_spot("Professor", PROFESSOR, Vector3(-3.3, STAGE_H, -6.4), 15.0, "professor_spells_lines", TEACHER_GESTURES)
	var seats: Array = []
	for x in [-5.2, -3.0, 3.0, 5.2]:
		for z in [0.2, 1.9, 3.6, 5.3, 7.0, 8.7]:
			for off in [-0.5, 0.5]:
				seats.append(Vector3(x + off, 0.0, z + SEAT_Z))
	_shuffle(seats)
	for i in 6:
		var s: NpcSpot = _spot("Student%d" % i, STUDENT, seats[i], 180.0, "student_lines", [])
		s.base_animation = &"basic/sitting_1"
		s.turn_to_player = false
	return _root


func _potions() -> Node3D:
	_root = _new_root("PotionClassroomNpcs")
	_spot("Professor", PROFESSOR, Vector3(1.9, STAGE_H, 8.6), 205.0, "professor_potions_lines", TEACHER_GESTURES)
	var stations: Array = []
	for x in [-5.4, -2.9, 2.9, 5.4]:
		for z in [1.4, 4.8, 8.2]:
			if not (x == -2.9 and z == 1.4):  # stanowisko gracza (BrewingSpot)
				stations.append(Vector3(x, 0.0, -(z + STATION_STAND)))
	_shuffle(stations)
	for i in 5:
		_spot("Student%d" % i, STUDENT, stations[i], 0.0, "student_lines", GESTURES)
	return _root


func _corridor() -> Node3D:
	_root = _new_root("CorridorNpcs")
	var path: Path3D = Path3D.new()
	path.name = "WalkPath"
	path.curve = _u_curve()
	_add(_root, path)
	var starts: Array = [0.04, 0.22, 0.45, 0.63, 0.86]
	for i in starts.size():
		var s: NpcSpot = _spot("Walker%d" % i, STUDENT, Vector3.ZERO, 0.0, "student_lines", [])
		s.walk_path = path
		s.walk_start = starts[i]
		s.walk_forward = i % 2 == 0
	# grupki rozmawiających (przy ścianie zewnętrznej, poza pasami spacerowiczów)
	var groups: Array = [[Vector3(-8.2, 0, 16.0), 90.0], [Vector3(-7.0, 0, 16.0), -90.0], [Vector3(-7.6, 0, 15.6), 180.0],
		[Vector3(4.0, 0, -45.4), 90.0], [Vector3(5.2, 0, -45.4), -90.0]]
	for i in groups.size():
		_spot("Chat%d" % i, STUDENT, groups[i][0], groups[i][1], "student_lines", GESTURES)
	return _root


## U: południe (od zachodu) -> wschód -> północ (na zachód), zaokrąglone narożniki.
func _u_curve() -> Curve3D:
	var c: Curve3D = Curve3D.new()
	var r: float = CORNER_R
	c.add_point(Vector3(WEST_END, 0, SOUTH_Z))
	c.add_point(Vector3(EAST_X - r, 0, SOUTH_Z), Vector3.ZERO, Vector3(r * 0.55, 0, 0))
	c.add_point(Vector3(EAST_X, 0, SOUTH_Z - r), Vector3(0, 0, r * 0.55))
	c.add_point(Vector3(EAST_X, 0, NORTH_Z + r), Vector3.ZERO, Vector3(0, 0, -r * 0.55))
	c.add_point(Vector3(EAST_X - r, 0, NORTH_Z), Vector3(r * 0.55, 0, 0))
	c.add_point(Vector3(WEST_END, 0, NORTH_Z))
	return c


func _spot(n: String, scene: String, pos: Vector3, yaw: float, lines: String, gestures: Array) -> NpcSpot:
	var s: NpcSpot = NpcSpot.new()
	s.name = n
	s.position = pos
	s.rotation_degrees.y = yaw
	s.npc_scene = load(scene)
	s.lines = load("res://data/npc/%s.tres" % lines)
	s.gestures.assign(gestures)
	if scene == STUDENT:
		s.outfit_pool = _outfits
	else:
		s.scale_jitter = 0.0
	_add(_root, s)
	return s


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


func _new_root(n: String) -> Node3D:
	var r: Node3D = Node3D.new()
	r.name = n
	return r


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = _root


func _save(n: String, root: Node3D) -> void:
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT % n)
	print("BUILD ", OUT % n, " err=", err)
	root.free()
