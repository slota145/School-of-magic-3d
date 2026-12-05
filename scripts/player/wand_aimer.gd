class_name WandAimer
extends Node
## Podczas gestu (LPM) kieruje różdżkę na cel (SpellTargeting, inaczej punkt trafiony promieniem z kamery),
## a czubek powtarza w małej skali ruch myszy i powoli wraca do środka.

@export var holder: WandHolder
@export var targeting: SpellTargeting
## Oś celowania (kamera).
@export var aim: Node3D
## Ciało rzucającego – pomijane przez promień celowania.
@export var caster_body: CollisionObject3D
@export var free_aim_distance: float = 15.0
@export var blend_in_time: float = 0.15
@export var blend_out_time: float = 0.35
@export var wiggle_per_px: float = 0.0012  # rad na piksel ruchu myszy
@export var max_wiggle: float = 0.3  # rad
@export var wiggle_recenter: float = 2.5  # 1/s – powrót do środka
@export var wiggle_smooth: float = 18.0  # 1/s – wygładzanie ruchu czubka

var _active: bool = false
var _weight: float = 0.0
var _target: Node3D
var _last_cursor: Vector2 = Vector2.ZERO
var _wiggle_goal: Vector2 = Vector2.ZERO
var _wiggle: Vector2 = Vector2.ZERO


func on_gesture_started() -> void:
	_active = true
	_last_cursor = Vector2.ZERO
	_wiggle_goal = Vector2.ZERO
	_target = targeting.find_target() if targeting else null


func on_gesture_ended() -> void:
	_active = false


func on_point_added(cursor: Vector2) -> void:
	var delta: Vector2 = cursor - _last_cursor
	_last_cursor = cursor
	# ekran: x w prawo, y w dół -> odchylenie: w prawo postaci (-X modelu) i w górę
	_wiggle_goal = (_wiggle_goal + Vector2(-delta.x, -delta.y) * wiggle_per_px).limit_length(max_wiggle)


func _process(delta: float) -> void:
	var real_delta: float = delta / maxf(Engine.time_scale, 0.01)
	var goal_weight: float = 1.0 if _active else 0.0
	var speed: float = 1.0 / maxf(blend_in_time if _active else blend_out_time, 0.01)
	_weight = move_toward(_weight, goal_weight, speed * real_delta)
	_wiggle_goal = _wiggle_goal.lerp(Vector2.ZERO, 1.0 - exp(-wiggle_recenter * real_delta))
	_wiggle = _wiggle.lerp(_wiggle_goal, 1.0 - exp(-wiggle_smooth * real_delta))
	if holder == null or aim == null:
		return
	if _weight <= 0.0:
		holder.set_aim(0.0, Vector3.ZERO, Vector2.ZERO)
		return
	holder.set_aim(smoothstep(0.0, 1.0, _weight), _aim_point(), _wiggle)


func _aim_point() -> Vector3:
	if is_instance_valid(_target):
		return _target.get_aim_point() if _target.has_method(&"get_aim_point") else _target.global_position
	var from: Vector3 = aim.global_position
	var to: Vector3 = from - aim.global_basis.z * free_aim_distance
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	if caster_body:
		q.exclude = [caster_body.get_rid()]
	var hit: Dictionary = aim.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else to
