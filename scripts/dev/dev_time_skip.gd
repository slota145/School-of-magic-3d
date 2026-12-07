class_name DevTimeSkip
extends Node
## Narzędzie deweloperskie (tylko build debug): klawisz przesuwa porę dnia dalej
## (lekcja zaliczona bez grania) – do testowania pętli dnia, póki nie ma planu zajęć.

@export var key: Key = KEY_F9


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if (event as InputEventKey).keycode != key:
		return
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null:
		return
	if state.cycle.is_in_lesson():
		state.finish_lesson(true)
	elif state.start_lesson():
		state.finish_lesson(true)
	get_viewport().set_input_as_handled()
	print("DevTimeSkip: dzień %d, %s" % [state.cycle.day, state.cycle.phase_name()])
