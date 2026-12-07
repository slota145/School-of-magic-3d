class_name SpellLesson
extends Node
## Lekcja zaklęcia: gracz siada w ławce → nauczyciel mówi wstęp, rysuje gest na tablicy i pokazuje
## zaklęcie, potem gracz powtarza gest N razy (LessonSession). Na koniec zaklęcie trafia do KnownSpells.
## Wstanie z ławki (Esc) przerywa lekcję.

signal lesson_started(lesson: LessonData)
signal lesson_completed(lesson: LessonData)
signal lesson_aborted(lesson: LessonData)

const DIRECTION_WORDS: Dictionary = {
	"N": "w górę", "NE": "w górę w prawo", "E": "w prawo", "SE": "w dół w prawo",
	"S": "w dół", "SW": "w dół w lewo", "W": "w lewo", "NW": "w górę w lewo",
}

@export var lesson: LessonData
@export var seat: LessonSeat
@export var board: LessonBoard
@export var hud: LessonHud
@export var demo: LessonDemo
## Plan lekcji: poza swoją porą lekcja nie rusza (opcjonalne).
@export var day_link: LessonDayLink
## Przerwa po pokazie, zanim gracz zacznie ćwiczyć.
@export var demo_pause: float = 1.8
@export var done_animation: StringName = &"gestures/happy_hand_gesture"

## Wynik ostatniej ukończonej lekcji 0..1 (LessonDayLink zapisuje go jako ocenę).
var last_score: float = 0.0

var _seating: PlayerSeating
var _session: LessonSession
var _grader: LessonGrader
var _run_id: int = 0  # zmiana unieważnia trwający przebieg (wstanie z ławki)


func _ready() -> void:
	seat.sat_down.connect(_on_sat_down)
	seat.stood_up.connect(_on_stood_up)


func is_practicing() -> bool:
	return _session != null and not _session.is_done()


func _on_sat_down(seating: PlayerSeating) -> void:
	_seating = seating
	_run_id += 1
	_run(_run_id)


func _run(id: int) -> void:
	var spell: SpellData = lesson.spell
	if day_link and not day_link.can_start():
		_say(day_link.refusal_text())
		return
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	var prepared: bool = known != null and known.knows(spell.id)
	var state: Node = get_node_or_null(^"/root/GameState")
	_grader = LessonGrader.new(state.rules if state else null, prepared)
	hud.open("Lekcja: %s" % spell.display_name)
	lesson_started.emit(lesson)
	if prepared:  # powtórka: od razu ćwiczenia
		board.show_spell(spell)
		_start_practice(spell)
		_say(lesson.known_line)
		return
	for line in lesson.intro_lines:
		if not await _say_and_wait(line, id):
			return
	board.show_spell(spell)
	demo.prepare()
	if not await _say_and_wait(lesson.demo_line, id):
		return
	demo.play(spell, seat.global_position)
	if not await _wait(demo_pause, id):
		return
	_start_practice(spell)
	_say(lesson.practice_line)


func _start_practice(spell: SpellData) -> void:
	_session = LessonSession.new(spell.sequence, lesson.repetitions)
	_session.progress_changed.connect(_on_progress)
	_session.attempt_failed.connect(_on_attempt_failed)
	_session.completed.connect(_on_completed)
	_seating.caster.allow_temporarily(spell.id)
	_seating.caster.spell_cast.connect(_on_spell_cast)
	_seating.caster.spell_failed.connect(_session.submit)
	hud.set_progress(0, _session.needed)
	hud.set_info("LPM – narysuj gest z tablicy • Esc – wstań")
	board.show_progress(0, _session.needed)


func _stop_practice() -> void:
	if _seating and _session:
		_seating.caster.clear_temporary()
		if _seating.caster.spell_cast.is_connected(_on_spell_cast):
			_seating.caster.spell_cast.disconnect(_on_spell_cast)
		if _seating.caster.spell_failed.is_connected(_session.submit):
			_seating.caster.spell_failed.disconnect(_session.submit)


func _on_spell_cast(spell: SpellData) -> void:
	if _session.submit(spell.sequence):
		_grader.add_sample(_seating.caster.last_straightness)


func _on_progress(count: int, needed: int) -> void:
	hud.set_progress(count, needed)
	board.show_progress(count, needed)
	if count < needed and not lesson.praise_lines.is_empty():
		_say(lesson.praise_lines.pick_random())


func _on_attempt_failed(directions: PackedStringArray) -> void:
	if lesson.hint_lines.is_empty():
		return
	var i: int = _session.first_wrong_stroke(directions)
	var seq: PackedStringArray = _session.sequence
	var hint: String = lesson.hint_lines.pick_random()
	_say(hint.format({"n": i + 1, "dir": DIRECTION_WORDS.get(seq[mini(i, seq.size() - 1)], ""),
		"count": seq.size()}))


func _on_completed() -> void:
	_stop_practice()
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	if known:
		known.learn(lesson.spell.id)
	last_score = _grader.score(_session.mistakes, _session.needed)
	_say(lesson.done_line.format({"grade": _grader.rules.grade_name(last_score)}))
	_teacher().perform(done_animation)
	hud.set_info(_grader.summary(_session.mistakes, _session.needed) + " • Esc – wstań")
	lesson_completed.emit(lesson)


func _on_stood_up() -> void:
	_run_id += 1
	var aborted: bool = _session == null or not _session.is_done()
	_stop_practice()
	_session = null
	_seating = null
	hud.close()
	board.clear()
	if aborted:
		lesson_aborted.emit(lesson)


func _teacher() -> Npc:
	return demo.teacher_spot.npc


func _say(line: String) -> void:
	_teacher().speech.say(line)
	if hud.visible:
		hud.say(line)


## Mówi i czeka, aż gracz przeczyta; false = lekcja przerwana.
func _say_and_wait(line: String, id: int) -> bool:
	_say(line)
	return await _wait(lesson.line_time(line), id)


func _wait(time: float, id: int) -> bool:
	await get_tree().create_timer(time).timeout
	return id == _run_id
