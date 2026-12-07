extends SceneTree
## Test stanu gry: cykl dnia (pory przez zdarzenia, sen tylko wieczorem), domy, popularność,
## oceny, zapis i odczyt. Użycie: godot --headless -s tools/godot/test_game_state.gd

const TEST_SAVE: String = "user://test_save_game.cfg"

var _fails: int = 0


func _init() -> void:
	await process_frame
	_test_cycle()
	_test_state()
	print("GAME_STATE_TESTS %s FAILS: %d" % ["OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _test_cycle() -> void:
	var c: DayCycle = DayCycle.new()
	_check(c.day == 1 and c.phase == DayCycle.Phase.MORNING, "start: dzień 1, rano")
	_check(not c.can_sleep() and not c.sleep(), "rano nie można spać")
	_check(c.next_lesson_slot() == 0 and c.start_lesson(), "rano zaczyna się lekcja 1")
	_check(not c.start_lesson(), "nie dwie lekcje naraz")
	c.finish_lesson(false)
	_check(c.phase == DayCycle.Phase.MORNING, "przerwana lekcja wraca do rana")
	c.start_lesson()
	c.finish_lesson()
	_check(c.phase == DayCycle.Phase.AFTERNOON and c.next_lesson_slot() == 1, "po lekcji 1 popołudnie")
	c.start_lesson()
	var saved: Dictionary = c.to_dict()
	c.finish_lesson()
	_check(c.phase == DayCycle.Phase.EVENING and c.can_sleep(), "po lekcji 2 wieczór, można spać")
	_check(c.sleep() and c.day == 2 and c.phase == DayCycle.Phase.MORNING, "sen: dzień 2 rano")
	var c2: DayCycle = DayCycle.new()
	c2.from_dict(saved)
	_check(c2.day == 1 and c2.phase == DayCycle.Phase.AFTERNOON, "zapis w trakcie lekcji 2 wraca na popołudnie")


func _test_state() -> void:
	var gs: Node = root.get_node_or_null(^"GameState")
	_check(gs != null, "autoload GameState")
	if gs == null:
		return
	gs.save_path = TEST_SAVE
	var known: Node = root.get_node_or_null(^"KnownSpells")
	if known:
		known.persistent = false  # nie nadpisuj prawdziwego zapisu zaklęć
	gs.new_game()
	_check(gs.house() == null and gs.rules.houses.size() == 4, "nowa gra: brak domu, 4 domy")
	_check(not gs.choose_house(&"nie_ma") and gs.choose_house(&"now"), "wybór domu")
	_check(gs.house().display_name == "Nów", "dom gracza: Nów")
	gs.add_house_points(&"now", 15)
	gs.add_popularity(30)
	gs.add_popularity(500)
	_check(gs.popularity == gs.rules.popularity_max, "popularność ograniczona z góry")
	gs.add_popularity(-120)
	gs.start_lesson()
	gs.record_grade(&"plomien", 0.9)
	gs.finish_lesson()
	_check(gs.grades_of_day(1).size() == 1, "ocena z dnia 1")

	gs._reset()
	_check(gs.house_id == &"" and gs.grades.is_empty(), "reset czyści stan")
	gs._load()
	_check(gs.house_id == &"now", "odczyt: dom")
	_check(gs.house_points[&"now"] == 25 and gs.house_points[&"pelnia"] == 0, "odczyt: punkty domów")
	_check(gs.popularity == -18, "odczyt: popularność z nagrodą za ocenę (%d)" % gs.popularity)
	_check(gs.grades.size() == 1 and is_equal_approx(gs.grades[0].score, 0.9), "odczyt: oceny")
	_check(gs.cycle.day == 1 and gs.cycle.phase == DayCycle.Phase.AFTERNOON, "odczyt: dzień i pora")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _check(ok: bool, msg: String) -> void:
	print("%s  %s" % ["OK  " if ok else "FAIL", msg])
	if not ok:
		_fails += 1
