class_name ThirdPersonCamera
extends Node3D
## Kamera TPP: mysz obraca (yaw na tym węźle, pitch na SpringArm3D).
## Klik przechwytuje kursor. `look_enabled = false` zamraża kamerę (np. przy rysowaniu gestu).
## `set_aiming(true)` przesuwa kamerę bliżej, nad prawe ramię (wyciągnięta różdżka).

@export_range(0.0005, 0.02, 0.0005) var mouse_sensitivity: float = 0.003
@export var min_pitch_deg: float = -60.0
@export var max_pitch_deg: float = 35.0
@export var look_enabled: bool = true
@export var aim_offset: Vector3 = Vector3(0.6, 0.12, 0.0)  # pozycja SpringArm względem riga
@export var aim_spring_length: float = 1.6
@export var aim_blend_time: float = 0.3

@onready var _arm: SpringArm3D = $SpringArm3D
@onready var _cam: Camera3D = $SpringArm3D/Camera3D
@onready var _base_offset: Vector3 = _arm.position
@onready var _base_length: float = _arm.spring_length

var _shake: float = 0.0
var _shake_time: float = 0.0
var _shake_left: float = 0.0
var _aim_tween: Tween


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var body: CollisionObject3D = get_parent() as CollisionObject3D
	if body:
		_arm.add_excluded_object(body.get_rid())


## Krótki wstrząs kamery (przesunięcie h/v_offset), zanika liniowo.
func shake(strength: float, time: float) -> void:
	_shake = maxf(strength, _shake * _shake_left / maxf(_shake_time, 0.001))
	_shake_time = time
	_shake_left = time


func _process(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left -= delta
	var k: float = _shake * maxf(_shake_left, 0.0) / _shake_time
	_cam.h_offset = randf_range(-k, k)
	_cam.v_offset = randf_range(-k, k)


func set_aiming(value: bool) -> void:
	if _aim_tween:
		_aim_tween.kill()
	_aim_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_aim_tween.tween_property(_arm, "position", aim_offset if value else _base_offset, aim_blend_time)
	_aim_tween.tween_property(_arm, "spring_length", aim_spring_length if value else _base_length, aim_blend_time)


func freeze_look() -> void:
	look_enabled = false


func unfreeze_look() -> void:
	look_enabled = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and look_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = (event as InputEventMouseMotion).relative * mouse_sensitivity
		rotation.y -= motion.x
		_arm.rotation.x = clampf(_arm.rotation.x - motion.y, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
