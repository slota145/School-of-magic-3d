extends SceneTree
## Test planu lekcji: dane tygodnia, lekcja tylko o swojej porze, lekcja eliksirów (ocena, przerwanie),
## HUD z następną lekcją, panel i tablica planu. Użycie: godot --headless -s tools/godot/test_timetable.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var state: Node = root.get_node(^"GameState")
	root.get_node(^"KnownSpells").persistent = false
	state.persistent = false
	state.new_game()
	var tt: Timetable = state.rules.timetable
	_check(tt != null and tt.days.size() == 5, "plan: 5 dni")
	_check(tt.lesson_at(1, 0).id == &"plomien_lesson" and tt.lesson_at(1, 1).id == &"potions_refreshing", "dzień 1: zaklęcia, eliksiry")
	_check(tt.day_of(6) == tt.days[0] and tt.day_of(5).name == "Piątek", "tydzień się zapętla")
	_check(not state.start_lesson(&"potions_refreshing"), "rano eliksiry nie ruszają")
	_check(state.cycle.phase == DayCycle.Phase.MORNING, "pora bez zmian")

	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await physics_frame
	var next: Label = scene.get_node("DayHud/NextLesson")
	_check(next.text.begins_with("Następnie: Zaklęcia – Płomień · Sala zaklęć"), "HUD: następna lekcja (%s)" % next.text)
	var potion: PotionLesson = scene.get_node("PotionLesson")
	_check(potion.entry.zone.prompt_text == "[E] Warz miksturę", "rano stanowisko do swobodnego warzenia")

	# zaklęcia po południu: ławka nie zaczyna lekcji
	state.start_lesson(&"plomien_lesson")
	state.finish_lesson(true)
	var flame: SpellLesson = scene.get_node("FlameLesson")
	_check(not flame.day_link.can_start() and "Eliksiry" in flame.day_link.refusal_text(), "po południu zaklęcia odmawiają")
	_check(potion.entry.zone.prompt_text == "[E] Lekcja eliksirów", "po południu stanowisko = lekcja")

	# eliksiry: przerwanie
	potion.entry.open()
	_check(potion.is_active() and state.cycle.phase == DayCycle.Phase.LESSON_2, "otwarcie zaczyna lekcję")
	potion.entry.close()
	_check(state.cycle.phase == DayCycle.Phase.AFTERNOON and not potion.hud.visible, "wyjście bez mikstury przerywa")
	# eliksiry: ukończenie z oceną
	potion.entry.open()
	potion.entry.brewed.emit(potion.recipe, 0.95)
	_check(state.cycle.phase == DayCycle.Phase.EVENING, "uwarzona mikstura kończy lekcję")
	var g: Array[Dictionary] = state.grades_of_day(1)
	_check(g.size() == 1 and g[0].lesson == &"potions_refreshing", "ocena z eliksirów zapisana")
	_check("Wybitny" in potion.hud.subtitle_label.text, "nauczyciel podaje ocenę")
	potion.entry.close()
	await process_frame
	_check(not paused, "po wyjściu gra bez pauzy")
	_check(next.text.begins_with("Lekcje skończone"), "HUD wieczorem")

	# tablica w dormitorium otwiera kartę ucznia na planie
	var screen: CharacterScreen = scene.get_node("CharacterScreen")
	scene.get_node("Dormitory/CommonRoom/TimetableBoard").zone.interacted.emit()
	_check(screen.visible and screen.tabs.current_tab == CharacterScreen.Tab.PLAN and paused, "tablica otwiera plan (pauza)")
	screen.close()
	_check(not screen.visible and not paused, "zamknięcie wznawia grę")
	_end()


func _end() -> void:
	print("TIMETABLE_TESTS %s FAILS: %d" % ["OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok: ", what)
