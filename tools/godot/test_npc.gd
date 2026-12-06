# Testy NPC: kwestie bez powtórzeń, NpcSpot tworzy postać ze strojem, spacerowicz idzie, zawraca na końcu
# ścieżki i staje przed graczem, rozmowa pokazuje dymek.
# Użycie: godot --headless -s tools/godot/test_npc.gd
extends SceneTree

var _fails: int = 0


func _init() -> void:
	await process_frame
	var lines: NpcLines = NpcLines.new()
	lines.lines.assign(["a", "b"])
	var same: bool = false
	var prev: String = lines.pick()
	for i in 20:
		var l: String = lines.pick()
		same = same or l == prev
		prev = l
	_check("kwestie bez powtórzeń z rzędu", not same)
	# ścieżka 6 m wzdłuż x
	var path: Path3D = Path3D.new()
	path.curve = Curve3D.new()
	path.curve.add_point(Vector3.ZERO)
	path.curve.add_point(Vector3(6, 0, 0))
	root.add_child(path)
	var spot: NpcSpot = NpcSpot.new()
	spot.npc_scene = load("res://scenes/npc/npc_student.tscn")
	spot.lines = load("res://data/npc/student_lines.tres")
	spot.outfit = load("res://assets/models/student/variants/student_gold.png")
	spot.walk_path = path
	spot.walk_start = 0.9
	root.add_child(spot)
	await _frames(5)
	var npc: Npc = spot.get_child(0) as Npc
	_check("NpcSpot tworzy NPC", npc != null)
	var walker: NpcWalker = npc.find_children("*", "NpcWalker", true, false)[0]
	var x0: float = npc.global_position.x
	await create_timer(1.5).timeout
	_check("spacerowicz zawrócił na końcu ścieżki (x %.2f -> %.2f)" % [x0, npc.global_position.x], npc.global_position.x < x0)
	_check("animacja chodu", npc.base_animation == &"basic/walk")
	var player: Node3D = Node3D.new()
	player.add_to_group(&"player")
	root.add_child(player)
	player.global_position = npc.global_position + Vector3(-0.8, 0, 0)
	await _frames(3)
	var xs: float = npc.global_position.x
	await create_timer(0.5).timeout
	_check("staje przed graczem", is_equal_approx(npc.global_position.x, xs) and npc.base_animation == &"basic/idle")
	npc.zone.interacted.emit()
	await process_frame
	_check("dymek po rozmowie", npc.speech.visible and npc.speech.text != "")
	_check("strój podmieniony", _has_outfit(npc, spot.outfit))
	print("NPC_TESTS ", "OK" if _fails == 0 else "FAILED", " FAILS: ", _fails)
	quit(1 if _fails else 0)


func _has_outfit(npc: Npc, tex: Texture2D) -> bool:
	for mi in npc.model.find_children("*", "MeshInstance3D", true, false):
		var m: Material = (mi as MeshInstance3D).get_active_material(0)
		if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("albedo_texture") == tex:
			return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(label: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print("OK  " if ok else "FAIL", "  ", label)
