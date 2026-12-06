class_name StudentModel
extends Node3D
## Wizualna warstwa ucznia: odtwarza animacje z płynnym przejściem.

signal animation_finished(anim_name: StringName)

@export var default_animation: StringName = &"basic/idle"
@export_range(0.0, 1.0, 0.01) var blend_time: float = 0.2

@onready var _anim: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_anim.animation_finished.connect(animation_finished.emit)
	play(default_animation)


func play(anim_name: StringName, blend: float = -1.0, from_time: float = -1.0) -> void:
	if _anim.current_animation == anim_name and from_time < 0.0:
		return
	_anim.play(anim_name, blend_time if blend < 0.0 else blend)
	if from_time >= 0.0:
		_anim.seek(from_time, true)


func get_animation_position() -> float:
	return _anim.current_animation_position


func seek(time: float) -> void:
	_anim.seek(time, true)
