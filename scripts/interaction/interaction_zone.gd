class_name InteractionZone
extends Area3D
## Strefa interakcji: gdy gracz jest w środku, pokazuje podpowiedź i reaguje na "interact".

signal interacted

@export var prompt_label: Label3D
@export var prompt_text: String = "[E] Użyj"

var _player_inside: bool = false


func _ready() -> void:
	body_entered.connect(_on_body.bind(true))
	body_exited.connect(_on_body.bind(false))
	_update_label()


func set_prompt(text: String) -> void:
	prompt_text = text
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if _player_inside and event.is_action_pressed(&"interact"):
		interacted.emit()
		get_viewport().set_input_as_handled()


func _on_body(body: Node3D, entered: bool) -> void:
	if body.is_in_group(&"player"):
		_player_inside = entered
		_update_label()


func _update_label() -> void:
	if prompt_label:
		prompt_label.text = prompt_text
		prompt_label.visible = _player_inside
