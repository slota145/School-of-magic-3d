class_name RuneZone
extends Area3D
## Strefa ćwiczeń: krąg runiczny rozjaśnia się, gdy gracz stoi w środku.

signal player_entered
signal player_exited

@export var rune_mesh: MeshInstance3D
@export var idle_intensity: float = 0.8
@export var active_intensity: float = 2.2
@export var fade_time: float = 0.6

var _tween: Tween


func _ready() -> void:
	body_entered.connect(_on_body.bind(true))
	body_exited.connect(_on_body.bind(false))
	_set_intensity(idle_intensity)


func _on_body(body: Node3D, entered: bool) -> void:
	if not body.is_in_group(&"player"):
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_intensity, _get_intensity(), active_intensity if entered else idle_intensity, fade_time)
	if entered:
		player_entered.emit()
	else:
		player_exited.emit()


func _get_intensity() -> float:
	return rune_mesh.get_surface_override_material(0).get_shader_parameter("intensity")


func _set_intensity(v: float) -> void:
	rune_mesh.get_surface_override_material(0).set_shader_parameter("intensity", v)
