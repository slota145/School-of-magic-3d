extends SceneTree
## Test modelu postaci z AI: szkielet (BoneMap -> GeneralSkeleton), animacje ruszają kośćmi i siatką,
## tekstura własna (nie podmieniana przez strój). Opcjonalnie zapisuje zrzut (bez --headless).
## Użycie: godot --headless -s tools/godot/test_character_model.gd [-- scena.tscn zrzut.png]

const DEFAULT_SCENE: String = "res://scenes/npc/characters/student_silver_boy_model.tscn"

var _fails: int = 0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else DEFAULT_SCENE
	var shot: String = args[1] if args.size() > 1 else ""
	var world: Node3D = Node3D.new()
	root.add_child(world)
	var model: Node3D = load(scene_path).instantiate()
	world.add_child(model)
	var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	_check(skel.name == &"GeneralSkeleton", "szkielet po BoneMap (%s)" % skel.name)
	var hand: int = skel.find_bone("LeftHand")
	var foot: int = skel.find_bone("LeftFoot")
	_check(hand >= 0 and foot >= 0 and skel.find_bone("Hips") >= 0, "kości humanoidalne")
	var anim: AnimationPlayer = model.get_node("AnimationPlayer")
	_check(anim.has_animation(&"basic/idle") and anim.has_animation(&"basic/walk"), "animacje idle i walk")
	var head_y: float = skel.get_bone_global_pose(skel.find_bone("Head")).origin.y
	_check(head_y > 1.1 and head_y < 1.8, "wysokość głowy %.2f m" % head_y)
	anim.play(&"basic/walk")
	var positions: Array[Vector3] = []
	for t in [0.0, 0.25, 0.5]:
		anim.seek(t, true)
		await process_frame
		positions.append(skel.get_bone_global_pose(foot).origin)
	_check(positions[0].distance_to(positions[2]) > 0.05, "stopa rusza się w chodzie")
	var mi: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	_check(mi.skin != null or mi.skeleton != NodePath(), "siatka podpięta do szkieletu")
	if not shot.is_empty():
		anim.play(&"basic/idle")
		anim.seek(1.0, true)
		await _screenshot(world, shot)
	print("WYNIK: %s" % ("OK" if _fails == 0 else "%d błędów" % _fails))
	quit(_fails)


func _screenshot(world: Node3D, path: String) -> void:
	var cam: Camera3D = Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0.9, 1.1, 2.3), Vector3(0, 0.85, 0))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees = Vector3(-45, 30, 0)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.57, 0.6)
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.add_child(env)
	root.size = Vector2i(900, 900)
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png(path)
	print("ZRZUT ", path)


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "BŁĄD ") + what)
	if not ok:
		_fails += 1
