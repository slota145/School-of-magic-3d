class_name SleepTransition
extends CanvasLayer
## Przejście snu: ściemnienie, w ciemności wywołuje `on_dark` (zmiana dnia, pobudka przy łóżku),
## napis „Dzień N”, rozjaśnienie. Gra stoi na pauzie; usuwa się sam.

signal finished

@export var fade: ColorRect
@export var label: Label
@export var fade_out_time: float = 0.9
@export var hold_time: float = 1.6
@export var fade_in_time: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fade.color.a = 0.0
	label.modulate.a = 0.0


## on_dark: Callable bez argumentów, zwraca tekst napisu (np. „Dzień 2”).
func play(on_dark: Callable) -> void:
	get_tree().paused = true
	var tw: Tween = create_tween()
	tw.tween_property(fade, "color:a", 1.0, fade_out_time)
	await tw.finished
	label.text = on_dark.call()
	tw = create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.4)
	tw.tween_interval(hold_time)
	tw.tween_property(label, "modulate:a", 0.0, 0.4)
	tw.tween_property(fade, "color:a", 0.0, fade_in_time)
	await tw.finished
	get_tree().paused = false
	finished.emit()
	queue_free()
