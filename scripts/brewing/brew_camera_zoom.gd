class_name BrewCameraZoom
extends Camera3D
## Kamera stanowiska: `toggle` przybliża do celu (np. księgi) i wraca do widoku ogólnego.

@export var target: Node3D
## Położenie kamery względem celu przy przybliżeniu (w układzie celu – księga na pulpicie jest pochylona).
@export var zoom_offset: Vector3 = Vector3(0.0, 0.44, 0.1)
@export var zoom_fov: float = 45.0
@export var time: float = 0.45

var zoomed: bool = false

var _home: Transform3D
var _home_fov: float
var _tween: Tween


func _ready() -> void:
	_home = global_transform
	_home_fov = fov


func toggle() -> void:
	zoomed = not zoomed
	var dest: Transform3D = _home
	var dest_fov: float = _home_fov
	if zoomed:
		var at: Vector3 = target.global_position
		dest = Transform3D(Basis(), at + target.global_basis * zoom_offset).looking_at(at, Vector3.UP)
		dest_fov = zoom_fov
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "global_transform", dest, time)
	_tween.tween_property(self, "fov", dest_fov, time)
