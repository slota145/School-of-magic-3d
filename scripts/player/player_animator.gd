class_name PlayerAnimator
extends Node
## Wybiera animację (stanie / chód / bieg) z prędkości ciała.

@export var body: CharacterBody3D
@export var model: StudentModel
@export var idle_animation: StringName = &"basic/idle"
@export var walk_animation: StringName = &"basic/walk"
@export var run_animation: StringName = &"basic/run"
@export var move_threshold: float = 0.2
@export var run_threshold: float = 2.6


func _process(_delta: float) -> void:
	if body == null or model == null:
		return
	var speed: float = Vector2(body.velocity.x, body.velocity.z).length()
	if speed < move_threshold:
		model.play(idle_animation)
	elif speed < run_threshold:
		model.play(walk_animation)
	else:
		model.play(run_animation)
