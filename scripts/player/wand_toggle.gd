class_name WandToggle
extends Node
## Przycisk wyciągania/chowania różdżki. Stan rozgłasza sygnałem (też na starcie).

signal wand_drawn_changed(drawn: bool)

@export var action: StringName = &"toggle_wand"
@export var drawn: bool = false


func _ready() -> void:
	wand_drawn_changed.emit.call_deferred(drawn)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(action):
		set_drawn(not drawn)
		get_viewport().set_input_as_handled()


func set_drawn(value: bool) -> void:
	drawn = value
	wand_drawn_changed.emit(drawn)
