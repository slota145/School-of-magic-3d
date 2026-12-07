extends SceneTree
## Test sali zaklęć: podłoga, cele zaklęć, zapalanie/gaszenie, strzelanie kukły.
## Użycie: godot --headless -s tools/godot/test_spell_classroom.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false  # gracz zostaje w sali
	root.add_child(scene)
	for i in 60:
		await physics_frame
	var player: CharacterBody3D = scene.get_node("Player")
	_check(player.is_on_floor() and player.global_position.y > -0.1, "gracz stoi na podłodze (y=%.2f)" % player.global_position.y)

	player.global_position = Vector3(0, 0.05, -0.5)
	Input.action_press(&"move_forward")
	for i in 300:
		await physics_frame
		if player.global_position.z < -5.0:
			break
	Input.action_release(&"move_forward")
	_check(player.global_position.y > 0.75, "wejście po schodach na podest (y=%.2f, z=%.2f)" % [player.global_position.y, player.global_position.z])

	# kręcone schody: start przy dolnym stopniu, idziemy po łuku (test: stoi na rampie i wchodzi)
	player.global_position = Vector3(6.0 - 1.5, 0.85, -10.0 + 0.3)
	for i in 10:
		await physics_frame
	_check(player.is_on_floor(), "gracz stoi na dole kręconych schodów")

	var targeting: SpellTargeting = player.get_node("SpellTargeting")
	var cam: Node3D = Node3D.new()
	scene.add_child(cam)
	targeting.aim = cam
	var dummy: TrainingDummy = scene.get_node("SpellClassroom/Training/TrainingDummy")
	var fire: Lightable = scene.get_node("SpellClassroom/Furniture/FireplaceLit")
	# trafienie natychmiastowe (kopie bez effect_scene – efekty trafiają same, test_spell_fx)
	var piorun: SpellData = load("res://data/spells/piorun.tres").duplicate()
	piorun.effect_scene = null
	var wind: SpellData = load("res://data/spells/odepchniecie.tres").duplicate()
	wind.effect_scene = null

	_aim(cam, Vector3(0, 2.5, -2), dummy.get_aim_point())
	await physics_frame
	_check(targeting.find_target() == dummy, "celowanie w kukłę")
	targeting.on_spell_cast(piorun)
	_check(dummy.hits == 1, "kukła liczy trafienie")

	_aim(cam, Vector3(1, 2.2, -6.5), fire.get_aim_point())
	await physics_frame
	_check(targeting.find_target() == fire, "celowanie w kominek")
	targeting.on_spell_cast(wind)
	_check(not fire.lit, "odepchnięcie gasi kominek")
	targeting.on_spell_cast(piorun)
	_check(fire.lit, "piorun zapala kominek")

	dummy.launcher.interval = 0.1
	dummy.zone.interacted.emit()
	_check(dummy.launcher.active, "interakcja włącza strzelanie")
	var before: int = _count_balls()
	for i in 20:
		await physics_frame
	_check(_count_balls() > before, "kukła wystrzeliwuje piłki")
	dummy.zone.interacted.emit()
	_check(not dummy.launcher.active, "interakcja wyłącza strzelanie")

	print("FAILS: ", _fails)
	scene.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)


func _aim(cam: Node3D, from: Vector3, to: Vector3) -> void:
	cam.global_position = from
	cam.look_at(to)


func _count_balls() -> int:
	return get_nodes_in_group(&"projectile").size()


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
