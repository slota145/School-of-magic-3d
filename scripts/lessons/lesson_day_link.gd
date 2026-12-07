class_name LessonDayLink
extends Node
## Łączy lekcję z dniem (GameState): start lekcji zajmuje porę lekcji, ukończenie przesuwa dzień
## dalej, przerwanie wraca do pory sprzed lekcji.

@export var lesson: SpellLesson

var _active: bool = false


func _ready() -> void:
	lesson.lesson_started.connect(_on_started)
	lesson.lesson_completed.connect(_on_ended.bind(true))
	lesson.lesson_aborted.connect(_on_ended.bind(false))


func _on_started(_data: LessonData) -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	_active = state != null and state.start_lesson()


func _on_ended(_data: LessonData, completed: bool) -> void:
	if not _active:
		return
	_active = false
	get_node(^"/root/GameState").finish_lesson(completed)
