class_name BallLauncher
extends Marker3D
## Wystrzeliwuje piłki ćwiczebne w kierunku -Z znacznika (do ćwiczenia tarczy).

signal shooting_changed(active: bool)
signal ball_launched(ball: Node3D)

@export var ball_scene: PackedScene
@export var active: bool = false:
	set(value):
		active = value
		if _timer:
			_update_timer()
		shooting_changed.emit(active)
@export var interval: float = 1.6
@export var speed: float = 7.0
@export_range(0.0, 30.0) var spread_deg: float = 6.0

var _timer: Timer


func _ready() -> void:
	_timer = Timer.new()
	_timer.timeout.connect(launch)
	add_child(_timer)
	_update_timer()


func toggle() -> void:
	active = not active


func launch() -> void:
	var ball: RigidBody3D = ball_scene.instantiate() as RigidBody3D
	var parent: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	parent.add_child(ball)
	ball.global_position = global_position
	var dir: Vector3 = -global_basis.z
	dir = dir.rotated(Vector3.UP, deg_to_rad(randf_range(-spread_deg, spread_deg)))
	ball.linear_velocity = dir.normalized() * speed
	ball_launched.emit(ball)


func _update_timer() -> void:
	if active:
		_timer.start(interval)
	else:
		_timer.stop()
