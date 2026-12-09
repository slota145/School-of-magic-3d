extends SceneTree
## Test klubu pojedynków: przejście z krużganka, scena z kolizją, trybuny, sala treningowa, NPC.
## Użycie: godot --headless -s tools/godot/test_duel_club.gd

const ORIGIN: Vector3 = Vector3(-78.0, -7.0, 12.0)

var _fails: int = 0


func _init() -> void:
	var world: Node3D = Node3D.new()
	root.add_child(world)
	var club: Node3D = load("res://scenes/castle/rooms/duel_club.tscn").instantiate()
	club.position = ORIGIN
	world.add_child(club)
	var court: Node3D = load("res://scenes/castle/courtyard/courtyard.tscn").instantiate()
	world.add_child(court)
	var npcs: Node3D = load("res://scenes/npc/placements/duel_club_npcs.tscn").instantiate()
	npcs.position = ORIGIN
	world.add_child(npcs)
	for i in 3:
		await physics_frame
	for path in ["Architecture/EntranceDoor", "Architecture/TrainingDoor"]:
		_check(club.has_node(path) and not club.get_node(path).get("locked"), "otwarte drzwi " + path)
	var west: Array = court.find_children("CastleDoor*", "", true, false).filter(
		func(d: Node) -> bool: return (d as Node3D).global_position.x < -62.0)
	_check(west.size() == 1 and not west[0].get("locked"), "drzwi z krużganka do klubu (otwarte)")
	_check(not court.find_child("TowerSW", true, false), "bez wieży SW w miejscu klubu")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var stage: Dictionary = _ray(space, ORIGIN + Vector3(0, 5, 17), ORIGIN + Vector3(0, -1, 17))
	_check(not stage.is_empty() and absf(stage.position.y - ORIGIN.y - 0.8) < 0.05, "podest sceny 0.8 m")
	var step: Dictionary = _ray(space, ORIGIN + Vector3(0, 5, 7.6), ORIGIN + Vector3(0, -1, 7.6))
	_check(not step.is_empty() and step.position.y - ORIGIN.y < 0.5, "schodki sceny")
	var tier: Dictionary = _ray(space, ORIGIN + Vector3(9.5, 5, 17), ORIGIN + Vector3(9.5, -1, 17))
	_check(not tier.is_empty() and tier.position.y - ORIGIN.y > 2.0, "najwyższy stopień trybun")
	var walk: Dictionary = _ray(space, ORIGIN + Vector3(16, 1.2, 2.7), ORIGIN + Vector3(4.5, 1.2, 2.7), true)
	_check(walk.is_empty(), "przejście z krużganka do sali bez przeszkód")
	_check(club.find_children("TrainingDummy*", "", true, false).size() >= 3, "kukły treningowe")
	var spots: Array = npcs.find_children("*", "Marker3D", true, false).filter(
		func(m: Node) -> bool: return m.get_script() == load("res://scripts/npc/npc_spot.gd"))
	_check(spots.size() == 11, "widzowie, pojedynkujący się i nauczyciel (%d)" % spots.size())
	_check(npcs.get_node("DuelPractice").get("spot_a") != null, "DuelPractice ma uczestników")
	print("FAILS: ", _fails)
	quit(_fails)


## Promień; skip_doors pomija skrzydła drzwi (zamknięte blokują przejście).
func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, c: Vector3, skip_doors: bool = false) -> Dictionary:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(a, c)
	while true:
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or not skip_doors or not (hit.collider as Node).get_parent().name.begins_with("CastleDoor") \
				and (hit.collider as Node).get_parent().name not in ["EntranceDoor", "TrainingDoor"]:
			return hit
		q.exclude = q.exclude + [hit.rid]
	return {}


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
