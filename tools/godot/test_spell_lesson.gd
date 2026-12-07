extends SceneTree
## Test lekcji zaklęcia: logika powtórzeń, blokada nieznanych zaklęć, przebieg lekcji Płomienia
## (siadanie, pokaz ze świecą, 3 powtórzenia, nauczenie, wstanie).
## Użycie: godot --headless -s tools/godot/test_spell_lesson.gd

const FLAME: PackedStringArray = ["NE", "SE", "W"]

var _fails: int = 0


func _init() -> void:
	await process_frame
	_test_session()
	await _test_lesson()
	print("LESSON_TESTS %s FAILS: %d" % ["OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _test_session() -> void:
	var s: LessonSession = LessonSession.new(FLAME, 2)
	var done: Array[bool] = [false]
	s.completed.connect(func() -> void: done[0] = true)
	_check(not s.submit(PackedStringArray(["NE", "S", "W"])), "zły gest nie liczy się")
	_check(s.first_wrong_stroke(PackedStringArray(["NE", "S", "W"])) == 1, "błąd w 2. kresce")
	_check(s.first_wrong_stroke(PackedStringArray(["NE", "SE"])) == 2, "brak 3. kreski")
	_check(s.submit(FLAME) and s.count == 1, "dobry gest = 1")
	_check(s.submit(FLAME) and done[0] and s.is_done(), "2/2 kończy ćwiczenie")
	_check(not s.submit(FLAME) and s.count == 2, "po końcu nie liczy")
	_check(s.mistakes == 1, "liczba pomyłek")


func _test_lesson() -> void:
	var known: Node = root.get_node_or_null(^"KnownSpells")
	_check(known != null, "autoload KnownSpells")
	if known == null:
		return
	known.persistent = false
	known.reset()
	var state: Node = root.get_node(^"GameState")
	state.persistent = false
	state.new_game()
	_check(known.knows(&"magiczny_pocisk") and known.knows(&"zaslona"), "znane na start: pocisk, zasłona")
	_check(not known.knows(&"plomien"), "płomień nieznany na start")

	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false  # gracz zostaje w sali
	root.add_child(scene)
	current_scene = scene
	for i in 20:
		await physics_frame
	var player: PlayerController = scene.get_node("Player")
	var caster: SpellCaster = player.get_node("SpellCaster")
	var seating: PlayerSeating = player.get_node("PlayerSeating")
	var lesson: SpellLesson = scene.get_node("FlameLesson")
	var candle: Lightable = scene.get_node("SpellClassroom/Lighting/CandleLit")
	var casts: Array[StringName] = []
	caster.spell_cast.connect(func(sp: SpellData) -> void: casts.append(sp.id))

	caster.on_gesture_finished(FLAME)
	_check(casts.is_empty(), "nieznany płomień się nie rzuca")
	await create_timer(1.1).timeout  # blokada po błędzie

	var start: Vector3 = player.global_position
	lesson.seat._on_interacted()
	_check(seating.is_seated() and player.seated, "gracz siedzi")
	_check(player.global_position.distance_to(lesson.seat.global_position) < 0.01, "na miejscu w ławce")
	_check(lesson.hud.visible, "pasek lekcji widoczny")

	Engine.time_scale = 8.0
	var t: int = 0
	while not lesson.is_practicing() and t < 600:
		await process_frame
		t += 1
	_check(lesson.is_practicing(), "lekcja doszła do ćwiczeń")
	_check(candle.lit, "pokaz zapalił świecę")
	_check(lesson.board.arrows_box.get_child_count() == 3, "3 strzałki na tablicy")
	Engine.time_scale = 1.0

	caster.on_gesture_finished(PackedStringArray(["NE", "S", "W"]))
	await create_timer(1.1).timeout
	for i in 3:
		caster.on_gesture_finished(FLAME)
		await process_frame
	_check(casts.count(&"plomien") == 3, "3 płomienie rzucone na lekcji (%d)" % casts.count(&"plomien"))
	_check(known.knows(&"plomien"), "płomień nauczony")
	_check(state.cycle.phase == DayCycle.Phase.AFTERNOON, "po lekcji 1 popołudnie (GameState)")
	_check(lesson.hud.counter_label.text.contains("3 / 3"), "licznik 3/3")
	var g: Array[Dictionary] = state.grades_of_day(1)
	_check(g.size() == 1 and g[0].lesson == &"plomien_lesson", "ocena lekcji zapisana")
	_check(is_equal_approx(lesson.last_score, 0.7), "1 pomyłka, płynnie, bez przygotowania = 0.7 (%.2f)" % lesson.last_score)
	_check("Dobry" in lesson.hud.info_label.text and "pomyłki: 1" in lesson.hud.info_label.text, "rozbicie oceny w pasku (%s)" % lesson.hud.info_label.text)
	_check(state.popularity == 1, "nagroda: popularność za Dobry")
	var grader: LessonGrader = LessonGrader.new(state.rules, true)
	grader.add_sample(0.95)
	_check(state.rules.grade_name(grader.score(0, 3)) == "Wybitny", "powtórka bez pomyłek = Wybitny")
	var puffs: int = 0
	for n in scene.get_children():
		if n is FlamePuff:
			puffs += 1
	_check(puffs >= 3, "efekty płomienia w scenie (%d)" % puffs)

	seating.stand_up()
	_check(not player.seated and not lesson.hud.visible, "wstał, pasek schowany")
	_check(player.global_position.distance_to(start) < 0.01, "wraca na miejsce sprzed siadania")
	caster.on_gesture_finished(FLAME)
	_check(casts.count(&"plomien") == 4, "po lekcji płomień działa poza ławką")
	known.reset()


func _check(ok: bool, msg: String) -> void:
	print("%s  %s" % ["OK  " if ok else "FAIL", msg])
	if not ok:
		_fails += 1
