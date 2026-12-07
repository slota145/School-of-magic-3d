class_name DaySummaryPanel
extends CanvasLayer
## Podsumowanie dnia przy łóżku: oceny, punkty domu, popularność, nowe zaklęcia.
## „Śpij” = sleep_confirmed, „Jeszcze nie” / Esc = cancelled. Gra stoi na pauzie, kursor widoczny.

signal sleep_confirmed
signal cancelled

@export var title_label: Label
@export var body_label: RichTextLabel
@export var sleep_button: Button
@export var cancel_button: Button
@export_dir var spells_dir: String = "res://data/spells"
@export_dir var lessons_dir: String = "res://data/lessons"
@export var up_color: Color = Color(0.55, 0.9, 0.55)
@export var down_color: Color = Color(0.95, 0.5, 0.45)

var _mouse_mode: Input.MouseMode


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sleep_button.pressed.connect(_close.bind(true))
	cancel_button.pressed.connect(_close.bind(false))


func open(summary: DaySummary, rules: GameRules) -> void:
	title_label.text = "Koniec dnia %d" % summary.day
	body_label.text = describe(summary, rules)
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	sleep_button.grab_focus()


## Tekst podsumowania (BBCode).
func describe(s: DaySummary, rules: GameRules) -> String:
	var lines: PackedStringArray = ["[b]Oceny[/b]"]
	if s.grades.is_empty():
		lines.append("  brak ocen")
	for g in s.grades:
		lines.append("  %s – %s" % [_lesson_name(g.lesson), rules.grade_name(g.score)])
	lines.append("")
	lines.append("[b]Punkty domu:[/b] %d %s" % [s.house_points, _delta(s.house_points_delta)])
	lines.append("[b]Popularność:[/b] %d %s" % [s.popularity, _delta(s.popularity_delta)])
	if not s.new_spells.is_empty():
		var names: PackedStringArray = []
		for id in s.new_spells:
			names.append(_spell_name(id))
		lines.append("")
		lines.append("[b]Nowe zaklęcia:[/b] %s" % ", ".join(names))
	return "\n".join(lines)


func _delta(d: int) -> String:
	if d == 0:
		return ""
	return "[color=#%s](%+d)[/color]" % [(up_color if d > 0 else down_color).to_html(false), d]


func _spell_name(id: StringName) -> String:
	for spell in SpellBook.from_dir(spells_dir).all():
		if spell.id == id:
			return spell.display_name
	return String(id)


func _lesson_name(id: Variant) -> String:
	var path: String = lessons_dir.path_join(String(id) + ".tres")
	if ResourceLoader.exists(path):
		var data: LessonData = load(path) as LessonData
		if data and data.spell:
			return "Lekcja: %s" % data.spell.display_name
	return String(id)


func _close(sleep: bool) -> void:
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode
	(sleep_confirmed if sleep else cancelled).emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close(false)
