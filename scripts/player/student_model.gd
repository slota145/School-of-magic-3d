class_name StudentModel
extends Node3D
## Wizualna warstwa ucznia: odtwarza animacje z płynnym przejściem.

@export var default_animation: StringName = &"basic/idle"
@export_range(0.0, 1.0, 0.01) var blend_time: float = 0.2

@onready var _anim: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	play(default_animation)


func play(anim_name: StringName, blend: float = -1.0) -> void:
	if _anim.current_animation == anim_name:
		return
	_anim.play(anim_name, blend_time if blend < 0.0 else blend)
