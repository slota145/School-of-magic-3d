class_name LessonHud
extends CanvasLayer
## Pasek lekcji: tytuł, licznik powtórzeń „2/3”, podpowiedź klawiszy i napis z kwestią nauczyciela.
## Ukryty poza lekcją.

@export var title_label: Label
@export var counter_label: Label
@export var info_label: Label
@export var subtitle_label: Label
@export var pulse_color: Color = Color(1.0, 0.85, 0.4)


func _ready() -> void:
	visible = false


func open(title: String) -> void:
	title_label.text = title
	counter_label.text = ""
	info_label.text = "Esc – wstań"
	subtitle_label.text = ""
	visible = true


func close() -> void:
	visible = false


func set_info(text: String) -> void:
	info_label.text = text


func say(line: String) -> void:
	subtitle_label.text = line


func set_progress(count: int, needed: int) -> void:
	counter_label.text = "Powtórzenia: %d / %d" % [count, needed]
	counter_label.pivot_offset = counter_label.size * 0.5
	var tw: Tween = create_tween()
	counter_label.modulate = pulse_color
	counter_label.scale = Vector2.ONE * 1.25
	tw.set_parallel().tween_property(counter_label, "scale", Vector2.ONE, 0.3)
	tw.tween_property(counter_label, "modulate", Color.WHITE, 0.5)
