extends SceneTree
## Test efektów: Świetlik, Odepchnięcie, Piorun, Kometa (na scenie dev, w kukłę).
## Użycie: godot --headless -s tools/godot/test_spell_fx.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var book: SpellBook = SpellBook.from_dir("res://data/spells")
	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await physics_frame
	var player: CharacterBody3D = scene.get_node("Player")
	var spawner: SpellEffectSpawner = player.get_node("SpellEffectSpawner")
	var caster: Node = player.get_node("SpellCaster")
	var dummy: TrainingDummy = scene.get_node("SpellClassroom/Training/TrainingDummy")
	var cam: Node3D = Node3D.new()
	scene.add_child(cam)
	spawner.aim = cam
	spawner.targeting.aim = cam
	cam.global_position = player.global_position + Vector3(0, 2.0, 1.0)
	cam.look_at(dummy.get_aim_point())
	for s in [&"swietlik", &"odepchniecie", &"piorun", &"kometa"]:
		_check(_spell(book, s).effect_scene != null, "%s ma efekt" % s)

	# Świetlik: światło na końcu różdżki; ponowne rzucenie gasi, schowanie różdżki gasi
	var holder: WandHolder = player.get_node("StudentModel/WandHolder")
	holder.set_drawn(true)
	var light_spell: SpellData = _spell(book, &"swietlik")
	caster.spell_cast.emit(light_spell)
	for i in 10:
		await process_frame
	var lights: Array[Node] = get_nodes_in_group(&"wand_light")
	_check(lights.size() == 1, "świetlik się zapala (%d)" % lights.size())
	if lights.size() == 1:
		var tip: Node3D = WandLight._find_tip(player)
		_check(tip != null and tip.is_ancestor_of(lights[0]), "światło na końcu różdżki")
	caster.spell_cast.emit(light_spell)
	await process_frame
	_check(get_nodes_in_group(&"wand_light").is_empty(), "ponowne rzucenie gasi")
	caster.spell_cast.emit(light_spell)
	await process_frame
	_check(get_nodes_in_group(&"wand_light").size() == 1, "i znów zapala")
	holder.set_drawn(false)
	for i in 3:
		await process_frame
	_check(get_nodes_in_group(&"wand_light").is_empty(), "schowanie różdżki gasi")

	# Odepchnięcie: kukła się przechyla, piłka odlatuje
	player.global_position = dummy.global_position + (player.global_position - dummy.global_position).normalized() * 3.0
	await physics_frame
	cam.global_position = player.global_position + Vector3(0, 1.6, 0) + (player.global_position - dummy.global_position).normalized() * 0.5
	cam.look_at(dummy.get_aim_point())
	var ball: RigidBody3D = load("res://scenes/training/practice_ball.tscn").instantiate()
	scene.add_child(ball)
	var fwd: Vector3 = (dummy.global_position - player.global_position).normalized()
	ball.global_position = player.global_position + fwd * 1.6 + Vector3.UP * 1.0 + fwd.cross(Vector3.UP) * 0.6
	ball.linear_velocity = Vector3.ZERO
	var hits: int = dummy.hits
	caster.spell_cast.emit(_spell(book, &"odepchniecie"))
	for i in 20:
		await physics_frame
	_check(dummy.hits == hits + 1, "fala trafia kukłę")
	_check(absf(dummy.model.rotation.x) + absf(dummy.model.rotation.z) > 0.05, "kukła przechylona")
	_check(ball.linear_velocity.dot(fwd) > 2.0, "piłka odepchnięta (%.1f)" % ball.linear_velocity.dot(fwd))

	# Piorun: trafia od razu, zostawia ślad
	hits = dummy.hits
	caster.spell_cast.emit(_spell(book, &"piorun"))
	for i in 5:
		await process_frame
	_check(dummy.hits == hits + 1, "piorun trafia kukłę")
	_check(scene.find_children("*", "Decal", true, false).size() >= 1, "ślad po piorunie")

	# Kometa: spada z opóźnieniem i wybucha
	hits = dummy.hits
	var comets: Array[CometStrike] = []
	spawner.effect_spawned.connect(func(e: Node3D, _s: SpellData) -> void:
		if e is CometStrike:
			comets.append(e))
	caster.spell_cast.emit(_spell(book, &"kometa"))
	await process_frame
	_check(dummy.hits == hits, "kometa jeszcze leci")
	_check(comets.size() == 1 and comets[0]._start.y > comets[0].point.y + 2.0, "kometa startuje wysoko")
	var exploded: Array[int] = [-1]
	if comets.size() == 1:
		comets[0].exploded.connect(func(_p: Vector3, n: int) -> void: exploded[0] = n)
	await create_timer(1.3).timeout
	_check(exploded[0] >= 1 and dummy.hits == hits + 1, "kometa wybucha i trafia (%d)" % exploded[0])

	print("SPELL_FX_TESTS ", "OK" if _fails == 0 else "FAILED", " FAILS: ", _fails)
	scene.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)


func _spell(book: SpellBook, id: StringName) -> SpellData:
	for s in book.all():
		if s.id == id:
			return s
	return null


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
