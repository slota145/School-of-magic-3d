class_name PlayerController
extends CharacterBody3D
## Ruch gracza względem kamery (WASD, Shift = bieg, Spacja = skok). Obraca tylko warstwę wizualną.
## Przy celowaniu (wyciągnięta różdżka) postać patrzy tam, gdzie kamera.

signal jumped
signal hit_taken(damage: float, direction: Vector3)

@export var camera_rig: Node3D
@export var visual: Node3D
@export var walk_speed: float = 1.5
@export var run_speed: float = 4.2
@export var acceleration: float = 10.0
@export var turn_speed: float = 10.0
@export var jump_velocity: float = 3.2

var is_running: bool = false
## Ogłuszenie: brak sterowania (ustawia PlayerHurt).
var stunned: bool = false
var is_aiming: bool = false
## Siedzi (PlayerSeating): brak ruchu i fizyki.
var seated: bool = false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func set_aiming(value: bool) -> void:
	is_aiming = value


func _physics_process(delta: float) -> void:
	if seated:
		velocity = Vector3.ZERO
		return
	var input: Vector2 = Vector2.ZERO if stunned else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_ref: Basis = camera_rig.global_basis if camera_rig else global_basis
	var dir: Vector3 = basis_ref * Vector3(input.x, 0.0, input.y)
	dir.y = 0.0
	dir = dir.normalized() * minf(input.length(), 1.0)
	is_running = Input.is_action_pressed("sprint")
	var target: Vector3 = dir * (run_speed if is_running else walk_speed)
	var blend: float = 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, target.x, blend)
	velocity.z = lerpf(velocity.z, target.z, blend)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif not stunned and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		jumped.emit()
	move_and_slide()
	if visual and is_aiming and camera_rig:
		var yaw: float = camera_rig.global_rotation.y - global_rotation.y + PI  # kamera patrzy w -Z, model w +Z
		visual.rotation.y = lerp_angle(visual.rotation.y, yaw, 1.0 - exp(-turn_speed * delta))
	elif visual and dir.length() > 0.1:
		var yaw: float = atan2(dir.x, dir.z)  # model patrzy w +Z
		visual.rotation.y = lerp_angle(visual.rotation.y, yaw, 1.0 - exp(-turn_speed * delta))


## Trafienie pociskiem/piłką; direction = kierunek lotu.
func take_hit(damage: float, direction: Vector3) -> void:
	hit_taken.emit(damage, direction)


func apply_knockback(impulse: Vector3) -> void:
	velocity += impulse
