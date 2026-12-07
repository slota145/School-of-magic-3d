class_name DayHud
extends Label
## Napis w rogu ekranu: „Dzień 1 · Rano” (GameState) i pod nim lekcja z planu (next_label).

@export var next_label: Label
@export var plan_hint: String = "  (Tab – karta ucznia)"


func _ready() -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null:
		visible = false
		if next_label:
			next_label.visible = false
		return
	state.phase_changed.connect(func(_p: DayCycle.Phase) -> void: _refresh())
	state.day_started.connect(func(_d: int) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	var state: Node = get_node(^"/root/GameState")
	var cycle: DayCycle = state.cycle
	text = "Dzień %d · %s" % [cycle.day, cycle.phase_name()]
	if next_label:
		next_label.text = lesson_text(state.scheduled_lesson(), cycle) + plan_hint


static func lesson_text(lesson: ScheduledLesson, cycle: DayCycle) -> String:
	if lesson == null:
		return "Lekcje skończone – odpocznij w dormitorium"
	if cycle.is_in_lesson():
		return "Trwa: %s" % lesson.label()
	return "Następnie: %s · %s" % [lesson.label(), lesson.room]
