extends SceneTree
## Buduje rozstawienie NPC (NpcSpot – postacie powstają w grze, poza lightmapami):
##   scenes/npc/placements/spell_classroom_npcs.tscn  – nauczyciel na podwyższeniu + uczniowie w ławkach
##   scenes/npc/placements/potion_classroom_npcs.tscn – nauczyciel przy kociołku + uczniowie przy stanowiskach
##     (układ sali eliksirów jest lustrem sali zaklęć: z -> -z; instancja w z = -29.4 jak PotionClassroom)
##   scenes/npc/placements/corridor_npcs.tscn – spacerowicze po korytarzach (Path3D w kształcie U) i grupki
##   scenes/npc/placements/courtyard_npcs.tscn – dziedziniec: spacer po krużgankach, ławki przy fontannie, grupki
## Współrzędne mebli z tools/godot/build_spell_classroom.gd i build_courtyard_corridors.gd.
## Uruchom: godot --headless -s tools/godot/build_npc_spots.gd

const OUT: String = "res://scenes/npc/placements/%s.tscn"
const STUDENT: String = "res://scenes/npc/npc_student.tscn"
const PROFESSOR: String = "res://scenes/npc/npc_professor.tscn"
const OUTFITS: Array[String] = ["purple", "silver", "navy", "coral"]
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
## Dziedziniec (build_courtyard.gd): poziom, osie krużganków, fontanna i ławki na okręgu
const COURT_G: float = -7.0
const CLOISTER_N: float = -44.1
const CLOISTER_S: float = 14.7
const CLOISTER_E: float = -6.0
const CLOISTER_W: float = -58.0
const FOUNTAIN: Vector3 = Vector3(-35.65, -7.0, -14.7)
const BENCH_R: float = 7.3
const SIT_BACK: float = 0.19  # od środka ławki do miejsca modelu (biodra nad siedziskiem)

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
	_save("courtyard_npcs", _courtyard())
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


func _courtyard() -> Node3D:
	_root = _new_root("CourtyardNpcs")
	var path: Path3D = Path3D.new()
	path.name = "CloisterPath"
	path.curve = _u_curve_at(CLOISTER_W, CLOISTER_E, CLOISTER_N, CLOISTER_S, COURT_G)
	_add(_root, path)
	for i in 4:
		var s: NpcSpot = _spot("Walker%d" % i, STUDENT, Vector3.ZERO, 0.0, "student_lines", [])
		s.walk_path = path
		s.walk_start = [0.1, 0.35, 0.6, 0.85][i]
		s.walk_forward = i % 2 == 1
	# ławki przy fontannie (kąt ławki: π/4 + k·π/2, przodem do fontanny); miejsca: -1 lewe, 1 prawe
	var seats: Array = [[0, [-1, 1]], [1, [1]], [2, [-1, 1]], [3, [-1]]]
	var n: int = 0
	for b: Array in seats:
		var phi: float = PI * 0.25 + b[0] * PI * 0.5
		var radial: Vector3 = Vector3(cos(phi), 0, sin(phi))
		var facing: Vector3 = -radial
		for side: int in b[1]:
			var at: Vector3 = FOUNTAIN + radial * BENCH_R + facing * SIT_BACK + facing.cross(Vector3.UP) * 0.5 * side
			_sitter("Sitter%d" % n, at, facing)
			n += 1
	# ławki pod sztandarami w krużgankach (tylne ściany N i S)
	_sitter("Sitter%d" % n, Vector3(-38.6, COURT_G, -45.65 + SIT_BACK), Vector3.BACK)
	_sitter("Sitter%d" % (n + 1), Vector3(-34.0, COURT_G, 16.25 - SIT_BACK), Vector3.FORWARD)
	# grupki rozmawiających na placu i przy arkadach
	var groups: Array = [[Vector3(-27.0, 0, -12.9), -100.0], [Vector3(-27.0, 0, -11.6), -170.0], [Vector3(-28.1, 0, -12.2), 60.0],
		[Vector3(-46.0, 0, -40.3), 90.0], [Vector3(-44.9, 0, -40.3), -90.0],
		[Vector3(-41.5, 0, 9.6), 135.0], [Vector3(-42.4, 0, 8.7), -45.0]]
	for i in groups.size():
		_spot("Chat%d" % i, STUDENT, groups[i][0] + Vector3(0, COURT_G, 0), groups[i][1], "student_lines", GESTURES)
	return _root


func _sitter(n: String, at: Vector3, facing: Vector3) -> void:
	var s: NpcSpot = _spot(n, STUDENT, at, rad_to_deg(atan2(facing.x, facing.z)), "student_lines", [])
	s.base_animation = &"basic/sitting_1"
	s.turn_to_player = false


## Krużganki: północ (od zachodu) -> wschód -> południe (na zachód), zaokrąglone narożniki.
func _u_curve_at(x_w: float, x_e: float, z_n: float, z_s: float, y: float) -> Curve3D:
	var c: Curve3D = Curve3D.new()
	var r: float = CORNER_R
	c.add_point(Vector3(x_w, y, z_n))
	c.add_point(Vector3(x_e - r, y, z_n), Vector3.ZERO, Vector3(r * 0.55, 0, 0))
	c.add_point(Vector3(x_e, y, z_n + r), Vector3(0, 0, -r * 0.55))
	c.add_point(Vector3(x_e, y, z_s - r), Vector3.ZERO, Vector3(0, 0, r * 0.55))
	c.add_point(Vector3(x_e - r, y, z_s), Vector3(r * 0.55, 0, 0))
	c.add_point(Vector3(x_w, y, z_s))
	return c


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
