extends SceneTree
## Test dziedzińca: grunt, arkady z ozdobami, fontanna, schody kręcone do korytarza północnego, uczniowie.
## Użycie: godot --headless -s tools/godot/test_courtyard.gd

const TOWER: Vector3 = Vector3(-13.3, -7.0, -39.0)
const CENTER: Vector3 = Vector3(-35.65, -7.0, -14.7)

var _fails: int = 0


func _init() -> void:
	var world: Node3D = Node3D.new()
	root.add_child(world)
	var court: Node3D = load("res://scenes/castle/courtyard/courtyard.tscn").instantiate()
	world.add_child(court)
	world.add_child(load("res://scenes/castle/corridors/courtyard_corridors.tscn").instantiate())
	for i in 3:
		await physics_frame
	_check(court.has_node("Props/Fountain/Basin"), "fontanna")
	_check(court.has_node("Props/StairTower/StairRamp"), "rampa schodów")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ground: Dictionary = _ray(space, Vector3(-48, 0, -14.7), Vector3(-48, -10, -14.7))
	_check(not ground.is_empty() and absf(ground.position.y + 7.0) < 0.05, "ścieżka na y = -7")
	var hill: Dictionary = _ray(space, Vector3(-43.5, 0, -6), Vector3(-43.5, -10, -6))
	_check(not hill.is_empty() and hill.position.y > -6.8, "pagórek trawnika (kolizja terenu)")
	var plants: int = 0
	for n: Node in court.find_children("*", "FoliageScatter", true, false):
		plants += (n as FoliageScatter).multimesh.instance_count
	_check(plants > 500, "trawa i kwiaty (%d)" % plants)
	_check(court.has_node("Props/TreeNW/Leaves"), "korona drzewa")
	var through: Dictionary = _ray(space, Vector3(-37.3, -5.5, 8.0), Vector3(-37.3, -5.5, 20.0))
	_check(not through.is_empty() and through.position.z > 16.0, "otwarta arkada południowa (trafia w tylną ścianę krużganka)")
	var rim: Dictionary = _ray(space, CENTER + Vector3(-7, 0.4, 0), CENTER + Vector3(0, 0.4, 0))
	_check(not rim.is_empty() and rim.position.x < CENTER.x - 4.0, "kolizja niecki fontanny")
	_check(court.has_node("Cloisters/ArcadeNTracery") and court.get_node("Cloisters/ArcadeNColumns").get_child_count() > 20,
		"maswerk i kolumienki arkad")
	var decor: Node = court.get_node("Cloisters/CloisterDecor")
	var lanterns: int = decor.find_children("HangingLantern*", "", false, false).size()
	var banners: int = decor.find_children("Banner*", "", false, false).size()
	_check(lanterns >= 18 and banners == 9, "latarnie (%d) i sztandary (%d) w krużgankach" % [lanterns, banners])
	await _walk_stairs(world)
	var npcs: Node3D = load("res://scenes/npc/placements/courtyard_npcs.tscn").instantiate()
	world.add_child(npcs)
	for i in 3:
		await physics_frame
	var people: Array = npcs.find_children("*", "Npc", true, false)
	var sitting: int = 0
	for n: Npc in people:
		sitting += 1 if n.base_animation == &"basic/sitting_1" else 0
	_check(people.size() >= 15 and sitting >= 6, "uczniowie na dziedzińcu (%d, siedzi %d)" % [people.size(), sitting])
	print("test_courtyard: ", "OK" if _fails == 0 else "%d błędów" % _fails)
	quit(1 if _fails > 0 else 0)


## Kapsuła gracza idzie po spirali w górę wieży, potem na północ przez przejście do korytarza.
func _walk_stairs(world: Node3D) -> void:
	var body: CharacterBody3D = CharacterBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	shape.shape = cap
	body.add_child(shape)
	body.floor_snap_length = 0.4
	body.floor_max_angle = deg_to_rad(50)
	world.add_child(body)
	var to_c: Vector3 = CENTER - TOWER
	var a: float = atan2(to_c.z, to_c.x) + 0.5
	body.global_position = TOWER + Vector3(cos(a) * 1.25, 1.0, sin(a) * 1.25)
	var t: float = 0.0
	while t < 30.0 and body.global_position.y < 0.8:  # środek kapsuły 0.9 nad stopami
		var rel: Vector3 = body.global_position - TOWER
		var ang: float = atan2(rel.z, rel.x)
		var tangent: Vector3 = Vector3(-sin(ang), 0, cos(ang))
		var radial: Vector3 = Vector3(cos(ang), 0, sin(ang)) * (1.25 - Vector2(rel.x, rel.z).length())
		var v: Vector3 = (tangent + radial).normalized() * 3.0
		body.velocity = Vector3(v.x, body.velocity.y - 9.8 / 60.0, v.z)
		if body.is_on_floor():
			body.velocity.y = 0.0
		body.move_and_slide()
		t += 1.0 / 60.0
		await physics_frame
	var rel_top: Vector3 = body.global_position - TOWER
	print("  góra schodów po %.1f s: y=%.2f, kąt=%.0f°" % [t, body.global_position.y, rad_to_deg(atan2(rel_top.z, rel_top.x))])
	_check(body.global_position.y > 0.7, "wejście po schodach na poziom piętra")
	for i in 120:  # na północ, do korytarza
		var dx: float = (TOWER.x - body.global_position.x) * 2.0
		body.velocity = Vector3(dx, body.velocity.y - 9.8 / 60.0, -3.0)
		if body.is_on_floor():
			body.velocity.y = 0.0
		body.move_and_slide()
		await physics_frame
	print("  w korytarzu: ", body.global_position)
	_check(body.global_position.z < -42.6 and absf(body.global_position.y - 0.9) < 0.3, "przejście z wieży do korytarza N")


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print("  [%s] %s" % ["OK" if ok else "BŁĄD", what])
