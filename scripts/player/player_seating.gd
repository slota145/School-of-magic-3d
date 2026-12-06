class_name PlayerSeating
extends Node
## Siadanie gracza (np. w ławce na lekcji): postać siada na miejscu, kamera patrzy przed siebie
## i stoi, ruch zablokowany, różdżka wyciągnięta. Esc (pause) = wstań.

signal seated(seat: Node3D)
signal stood_up

@export var body: PlayerController
@export var visual: Node3D
@export var model: StudentModel
@export var animator: PlayerAnimator
@export var camera_rig: ThirdPersonCamera
@export var wand_toggle: WandToggle
@export var wand_holder: WandHolder
## Poza ręki z różdżką na siedząco (nad blatem ławki), jak WandArmPose.directions.
@export var seated_arm_directions: PackedVector3Array = [
	Vector3(-0.1, -0.3, 0.95), Vector3(0.1, 0.6, 0.8), Vector3(0.1, 0.4, 0.92)]
## Rzucanie zaklęć gracza (np. lekcja słucha prób).
@export var caster: SpellCaster
@export var sit_animation: StringName = &"basic/sitting_1"
@export var camera_pitch_deg: float = -8.0
## Przybliżenie kamery na siedząco (0 = bez zmiany).
@export var camera_fov: float = 42.0
@export var leave_action: StringName = &"pause"

var seat: Node3D

var _return_position: Vector3
var _was_drawn: bool = false
var _arm_directions: PackedVector3Array


func _ready() -> void:
	add_to_group(&"player_seating")


func is_seated() -> bool:
	return seat != null


## Siada na znaczniku: pozycja = podłoga pod siedzącym, model patrzy w +Z znacznika.
func sit(p_seat: Node3D) -> void:
	if seat:
		return
	seat = p_seat
	_return_position = body.global_position
	body.seated = true
	body.global_position = seat.global_position
	var yaw: float = seat.global_rotation.y
	visual.global_rotation.y = yaw
	animator.suspended = true
	model.play(sit_animation, 0.3)
	camera_rig.lock_look(true, yaw + PI, deg_to_rad(camera_pitch_deg), camera_fov)  # kamera patrzy w -Z
	_arm_directions = wand_holder.get_arm_directions()
	wand_holder.set_arm_directions(seated_arm_directions)
	_was_drawn = wand_toggle.drawn
	wand_toggle.set_drawn(true)
	seated.emit(seat)


func stand_up() -> void:
	if seat == null:
		return
	seat = null
	body.global_position = _return_position
	body.seated = false
	animator.suspended = false
	camera_rig.lock_look(false)
	wand_holder.set_arm_directions(_arm_directions)
	wand_toggle.set_drawn(_was_drawn)
	stood_up.emit()


func _input(event: InputEvent) -> void:
	if seat and event.is_action_pressed(leave_action):
		get_viewport().set_input_as_handled()
		stand_up()
