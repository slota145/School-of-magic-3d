class_name GestureTrail
extends Control
## Rysuje ślad gestu od środka ekranu; po zakończeniu zanika.

@export var trail_color: Color = Color(0.85, 0.7, 1.0, 0.9)
@export var width: float = 4.0
@export var trail_scale: float = 1.0
@export var fade_time: float = 0.5

var _points: PackedVector2Array = []
var _alpha: float = 0.0
var _fading: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func on_gesture_started() -> void:
	_points = [Vector2.ZERO]
	_alpha = 1.0
	_fading = false
	queue_redraw()


func on_point_added(point: Vector2) -> void:
	_points.append(point * trail_scale)
	queue_redraw()


func on_gesture_ended() -> void:
	_fading = true


func flash_color(color: Color) -> void:
	trail_color = Color(color, trail_color.a)
	queue_redraw()


func _process(delta: float) -> void:
	if _fading and _alpha > 0.0:
		_alpha = maxf(0.0, _alpha - delta / fade_time)
		queue_redraw()


func _draw() -> void:
	if _points.size() < 2 or _alpha <= 0.0:
		return
	var center: Vector2 = size * 0.5
	var shifted: PackedVector2Array = []
	for p in _points:
		shifted.append(center + p)
	draw_polyline(shifted, Color(trail_color, trail_color.a * _alpha), width, true)
