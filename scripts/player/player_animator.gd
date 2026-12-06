class_name PlayerAnimator
extends Node
## Wybiera animację (stanie / chód / bieg) z prędkości ciała; obsługuje skok (sygnał `jumped`).

@export var body: CharacterBody3D
@export var model: StudentModel
@export var idle_animation: StringName = &"basic/idle"
@export var walk_animation: StringName = &"basic/walk"
@export var run_animation: StringName = &"basic/run"
@export var move_threshold: float = 0.2
@export var run_threshold: float = 2.6
@export var jump_animation: StringName = &"basic/jump"
@export var jump_start_time: float = 0.72  # moment odbicia
@export var jump_air_time: float = 1.38  # klatka lotu trzymana do lądowania
@export var jump_end_time: float = 2.2

## Animacją steruje kto inny (np. siedzenie w ławce).
var suspended: bool = false

var _jumping: bool = false


func _ready() -> void:
	if body and body.has_signal("jumped"):
		body.connect("jumped", _on_jumped)


func _process(_delta: float) -> void:
	if body == null or model == null or suspended:
		return
	var speed: float = Vector2(body.velocity.x, body.velocity.z).length()
	if _jumping and _update_jump(speed):
		return
	if speed < move_threshold:
		model.play(idle_animation)
	elif speed < run_threshold:
		model.play(walk_animation)
	else:
		model.play(run_animation)


func _on_jumped() -> void:
	_jumping = true
	model.play(jump_animation, 0.1, jump_start_time)


## Zwraca true, dopóki skok steruje animacją.
func _update_jump(speed: float) -> bool:
	var t: float = model.get_animation_position()
	if not body.is_on_floor():
		if t > jump_air_time:
			model.seek(jump_air_time)
		return true
	if t >= jump_end_time or (t > jump_air_time and speed >= move_threshold):
		_jumping = false
		return false
	return true
