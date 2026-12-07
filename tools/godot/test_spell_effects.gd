extends SceneTree
## Test zaklęć z efektem: magiczny pocisk (SW,E) i zasłona (SW,NE).
## Użycie: godot --headless -s tools/godot/test_spell_effects.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var book: SpellBook = SpellBook.from_dir("res://data/spells")
	var missile_spell: SpellData = book.find(PackedStringArray(["SW", "E"]))
	var shield_spell: SpellData = book.find(PackedStringArray(["SW", "NE"]))
	_check(missile_spell != null and missile_spell.id == &"magiczny_pocisk", "gest SW,E = magiczny pocisk")
	_check(shield_spell != null and shield_spell.id == &"zaslona", "gest SW,NE = zasłona")
	_check(book.find(PackedStringArray(["SW", "E", "SW", "E"])) != null, "piorun nadal działa")

	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false  # gracz zostaje w sali
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await physics_frame
	var player: CharacterBody3D = scene.get_node("Player")
	var spawner: SpellEffectSpawner = player.get_node("SpellEffectSpawner")
	var dummy: TrainingDummy = scene.get_node("SpellClassroom/Training/TrainingDummy")
	var cam: Node3D = Node3D.new()
	scene.add_child(cam)
	spawner.aim = cam
	spawner.targeting.aim = cam
	var origin: Vector3 = spawner.get_origin()
	_check(origin.distance_to(player.global_position) < 2.5, "pocisk startuje przy różdżce (%s)" % origin)

	# pocisk w kukłę
	cam.global_position = player.global_position + Vector3(0, 2.0, 1.0)
	cam.look_at(dummy.get_aim_point())
	await physics_frame
	var hits: int = dummy.hits
	player.get_node("SpellCaster").spell_cast.emit(missile_spell)
	_check(dummy.hits == hits, "pocisk nie trafia natychmiast")
	for i in 180:
		await physics_frame
		if dummy.hits > hits:
			break
	_check(dummy.hits == hits + 1, "pocisk doleciał do kukły")

	# zasłona: odbija piłkę i rozbija obcy pocisk
	player.get_node("SpellCaster").spell_cast.emit(shield_spell)
	await physics_frame
	var shields: Array[Node] = get_nodes_in_group(&"magic_shield")
	_check(shields.size() == 1, "zasłona powstała")
	var shield: MagicShield = shields[0]
	var blocks: Array[int] = [0]
	shield.blocked.connect(func(_p: Vector3, _n: Node3D) -> void: blocks[0] += 1)
	var fwd: Vector3 = -shield.global_basis.z
	var ball: RigidBody3D = load("res://scenes/training/practice_ball.tscn").instantiate()
	scene.add_child(ball)
	ball.global_position = shield.global_position + fwd * 3.0
	ball.linear_velocity = -fwd * 8.0
	var enemy: MagicMissile = load("res://scenes/spells/magic_missile.tscn").instantiate()
	scene.add_child(enemy)
	var enemy_aim: Node3D = Node3D.new()
	scene.add_child(enemy_aim)
	var side: Vector3 = shield.global_basis.x * 0.5  # obok odbitej piłki
	enemy_aim.global_position = shield.global_position + fwd * 5.0 + side
	enemy_aim.look_at(shield.global_position + side)
	enemy.setup(missile_spell, null, enemy_aim, enemy_aim.global_position, null)
	for i in 60:
		await physics_frame
	_check(ball.linear_velocity.dot(fwd) > 0.0, "zasłona odbija piłkę")
	_check(blocks[0] == 2, "zasłona blokuje piłkę i pocisk (%d)" % blocks[0])
	for i in 120:
		await physics_frame
	_check(not is_instance_valid(shield), "zasłona znika po ~2 s")

	print("FAILS: ", _fails)
	scene.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
