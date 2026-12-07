extends SceneTree
## Test obrażeń gracza: piłka rani, zasłona chroni, ogłuszenie przy zerze, regeneracja.
## Użycie: godot --headless -s tools/godot/test_player_damage.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false  # gracz zostaje w sali
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await physics_frame
	var player: PlayerController = scene.get_node("Player")
	var health: Health = player.get_node("Health")
	health.regen_delay = 100.0
	_check(is_equal_approx(health.hp, health.max_hp), "pełne zdrowie na starcie")

	# piłka w gracza
	var ball: PracticeBall = await _throw(scene, player, 3.0)
	_check(health.hp < health.max_hp, "piłka zadaje obrażenia (hp=%.0f)" % health.hp)
	_check(ball.spent, "piłka zużyta po trafieniu")
	var reaction: HitReaction = player.find_children("HitReaction", "HitReaction", true, false)[0]
	_check(absf(reaction._angle) > 0.05 or absf(reaction._velocity) > 0.1, "ciało odchyla się po trafieniu")

	# zasłona: piłka nie rani
	var hp_before: float = health.hp
	var cam: Node3D = Node3D.new()
	scene.add_child(cam)
	player.get_node("SpellEffectSpawner").aim = cam
	cam.global_position = player.global_position + Vector3(0, 1.6, 0)
	cam.look_at(cam.global_position + Vector3(0, 0, -1))
	player.get_node("SpellCaster").spell_cast.emit(load("res://data/spells/zaslona.tres"))
	await physics_frame
	await _throw(scene, player, 3.5, Vector3(0, 0, -1))
	_check(is_equal_approx(health.hp, hp_before), "zasłona chroni przed obrażeniami")
	for i in 150:
		await physics_frame

	# ogłuszenie
	var gesture: GestureInput = player.get_node("GestureInput")
	health.damage(health.max_hp, Vector3.FORWARD)
	_check(health.knocked and player.stunned, "zero zdrowia = ogłuszenie")
	_check(gesture._blocked, "ogłuszenie blokuje gesty")
	for i in int((health.stun_time + 0.3) * 60):
		await physics_frame
	_check(not player.stunned and is_equal_approx(health.hp, health.max_hp), "po ogłuszeniu pełne zdrowie i ruch")

	# regeneracja
	health.regen_delay = 0.2
	health.damage(30.0)
	var low: float = health.hp
	for i in 60:
		await process_frame
	_check(health.hp > low, "zdrowie wraca po chwili spokoju")

	print("FAILS: ", _fails)
	scene.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)


## Rzuca piłkę w klatkę gracza z odległości dist (od strony from_dir) i czeka na wynik.
func _throw(scene: Node, player: Node3D, dist: float, from_dir: Vector3 = Vector3(1, 0, 0)) -> PracticeBall:
	var ball: PracticeBall = load("res://scenes/training/practice_ball.tscn").instantiate()
	scene.add_child(ball)
	var chest: Vector3 = player.global_position + Vector3.UP * 1.2
	ball.global_position = chest + from_dir.normalized() * dist
	ball.linear_velocity = -from_dir.normalized() * 8.0
	for i in 40:
		await physics_frame
	return ball


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
