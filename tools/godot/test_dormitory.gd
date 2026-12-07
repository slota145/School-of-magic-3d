extends SceneTree
## Test dormitorium: start przy łóżku, odmowa snu przed lekcjami, podsumowanie dnia, sen → dzień 2,
## barwienie tkanin kolorem domu. Użycie: godot --headless -s tools/godot/test_dormitory.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var state: Node = root.get_node(^"GameState")
	var known: Node = root.get_node(^"KnownSpells")
	state.persistent = false
	known.persistent = false
	state.new_game()

	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("HouseSelect").open_on_start = false
	root.add_child(scene)
	current_scene = scene
	for i in 10:
		await physics_frame
	var player: PlayerController = scene.get_node("Player")
	var bed: PlayerBed = scene.get_node("Dormitory/Bedroom/PlayerBed")
	_check(player.global_position.distance_to(bed.wake_point.global_position) < 0.3, "start gry przy łóżku")
	_check(scene.get_node("DayHud/Label").text == "Dzień 1 · Rano", "napis dnia")

	bed.zone.interacted.emit()
	_check("najpierw zajęcia" in bed.zone.prompt_text, "rano łóżko odmawia")
	_check(_panel(bed) == null, "brak podsumowania rano")

	for i in 2:
		state.start_lesson()
		state.finish_lesson(true)
	state.record_grade(&"plomien_lesson", 0.95)
	known.learn(&"plomien")
	state.add_popularity(5)
	state.choose_house(&"jutrzenka")
	state.add_house_points(&"jutrzenka", 10)
	await process_frame
	var fabric: Color = _fabric_color(bed)
	_check(fabric.is_equal_approx(state.house().robe_color), "tkanina łóżka w kolorze domu (%s)" % fabric)

	bed._busy = false
	bed.zone.interacted.emit()
	var panel: DaySummaryPanel = _panel(bed)
	_check(panel != null and paused, "wieczorem podsumowanie, gra na pauzie")
	if panel == null:
		_end()
		return
	var text: String = panel.body_label.text
	_check("Zaklęcia – Płomień: Wybitny" in text, "ocena w podsumowaniu")
	_check("Popularność:[/b] 7" in text and "(+7)" in text, "popularność z deltą")
	_check("Punkty domu:[/b] 10" in text, "punkty domu")
	_check("Nowe zaklęcia:[/b] Płomień" in text, "nowe zaklęcie")

	player.global_position += Vector3(3, 0, 0)
	panel.sleep_button.pressed.emit()
	await bed.slept
	_check(state.cycle.day == 2 and state.cycle.phase == DayCycle.Phase.MORNING, "sen: dzień 2 rano")
	_check(not paused, "po śnie gra bez pauzy")
	_check(player.global_position.distance_to(bed.wake_point.global_position) < 0.3, "pobudka przy łóżku")
	var s2: DaySummary = DaySummary.build(state)
	_check(s2.popularity_delta == 0 and s2.new_spells.is_empty(), "nowy dzień: zrzut stanu od nowa")
	await _check_floors(scene, player)
	_end()


## Dwa piętra: schody prowadzą na strop piętra, strop trzyma gracza, drzwi sypialni gracza otwarte.
func _check_floors(scene: Node, player: PlayerController) -> void:
	var dorm: Node3D = scene.get_node("Dormitory")
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var mid: Vector3 = dorm.to_global(Vector3(7.25, 6.0, -6.9))
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid + Vector3.DOWN * 7.0))
	var h: float = hit.position.y - dorm.global_position.y if hit else -1.0
	_check(h > 1.2 and h < 2.6, "schody w połowie biegu (%.2f m)" % h)
	player.global_position = dorm.to_global(Vector3(-4.0, 4.5, -10.95))
	for i in 30:
		await physics_frame
	var y: float = player.global_position.y - dorm.global_position.y
	_check(absf(y - 3.7) < 0.3, "gracz stoi na piętrze (%.2f)" % y)
	var doors: Array = dorm.find_children("*", "CastleDoor", true, false)
	var open: Array = doors.filter(func(d: Node) -> bool: return not d.locked)
	_check(doors.size() == 4 and open.size() == 1 and open[0].name == "PlayerRoomDoor", "drzwi: 3 zamknięte, 1 do pokoju gracza")


func _end() -> void:
	print("DORM_TESTS %s FAILS: %d" % ["OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _panel(bed: Node) -> DaySummaryPanel:
	for c in bed.get_children():
		if c is DaySummaryPanel:
			return c
	return null


func _fabric_color(bed: Node) -> Color:
	for mi in bed.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			if src and src.resource_name == "HouseFabric":
				var active: Material = m.get_active_material(i)
				return active.get_shader_parameter("albedo_color") if active is ShaderMaterial else (active as BaseMaterial3D).albedo_color
	return Color.BLACK


func _check(ok: bool, msg: String) -> void:
	print("%s  %s" % ["OK  " if ok else "FAIL", msg])
	if not ok:
		_fails += 1
