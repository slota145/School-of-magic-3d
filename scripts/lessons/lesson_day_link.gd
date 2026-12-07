class_name LessonDayLink
extends Node
## Łączy lekcję (węzeł z sygnałami lesson_started / lesson_completed / lesson_aborted) z dniem
## (GameState) i planem: lekcja rusza tylko o swojej porze; ukończenie przesuwa dzień dalej,
## przerwanie wraca do pory sprzed lekcji. Po ukończeniu zapisuje ocenę (`lesson.last_score`).

@export var lesson: Node
## Id pozycji planu (ScheduledLesson.id) tej lekcji.
@export var lesson_id: StringName
@export var wrong_time_text: String = "To nie pora na tę lekcję. Teraz masz: {lesson} ({room})."
@export var no_lessons_text: String = "Na dziś koniec lekcji."

var _active: bool = false


func _ready() -> void:
	lesson.lesson_started.connect(_on_started)
	lesson.lesson_completed.connect(_on_ended.bind(true))
	lesson.lesson_aborted.connect(_on_ended.bind(false))


## Czy lekcja może się teraz zacząć (bez GameState – zawsze).
func can_start() -> bool:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null:
		return true
	var due: ScheduledLesson = state.scheduled_lesson()
	return due != null and due.id == lesson_id and not state.cycle.is_in_lesson()


func refusal_text() -> String:
	var state: Node = get_node_or_null(^"/root/GameState")
	var due: ScheduledLesson = state.scheduled_lesson() if state else null
	if due == null:
		return no_lessons_text
	return wrong_time_text.format({"lesson": due.label(), "room": due.room})


func _on_started(_data: Resource) -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	_active = state != null and state.start_lesson(lesson_id)


func _on_ended(_data: Resource, completed: bool) -> void:
	if not _active:
		return
	_active = false
	var state: Node = get_node(^"/root/GameState")
	if completed and "last_score" in lesson:
		state.record_grade(lesson_id, lesson.last_score)
	state.finish_lesson(completed)
