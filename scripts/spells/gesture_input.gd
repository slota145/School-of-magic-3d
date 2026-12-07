class_name GestureInput
extends Node
## Gest zaklęcia: wciśnięcie akcji (LPM) zaczyna, puszczenie kończy.
## Ruch myszy (kursor przechwycony) buduje wirtualny ślad od (0,0). Pauza w ruchu = nowa kreska.

signal gesture_started
signal gesture_point_added(point: Vector2)
signal gesture_split
## Tuż przed gesture_finished: prostota kresek gestu 0..1 (StrokeRecognizer.last_straightness).
signal gesture_measured(straightness: float)
signal gesture_finished(directions: PackedStringArray)
signal gesture_cancelled

@export var action: StringName = &"cast"
@export var min_stroke_length: float = 40.0
@export_range(0.05, 1.0, 0.01) var pause_split_time: float = 0.3
@export var pause_motion_threshold: float = 1.5  # px na zdarzenie poniżej = bezruch
@export var max_gesture_time: float = 4.0

var _recognizer: StrokeRecognizer = StrokeRecognizer.new()
var _active: bool = false
var _blocked: bool = false
var _enabled: bool = true  # false = różdżka schowana
var _cursor: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _still_time: float = 0.0
var _split_done: bool = false


func set_blocked(value: bool) -> void:
	_blocked = value
	if value and _active:
		_cancel()


func set_enabled(value: bool) -> void:
	_enabled = value
	if not value and _active:
		_cancel()


func is_active() -> bool:
	return _active


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(action) and _enabled and not _blocked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_begin()
		get_viewport().set_input_as_handled()
	elif event.is_action_released(action) and _active:
		_finish()
	elif _active and event is InputEventMouseMotion:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		if rel.length() > pause_motion_threshold:
			_still_time = 0.0
			_split_done = false
		_cursor += rel
		_recognizer.add_point(_cursor)
		gesture_point_added.emit(_cursor)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _active:
		_cancel()  # puszczenie LPM w menu pauzy by przepadło


func _process(delta: float) -> void:
	if not _active:
		return
	var real_delta: float = delta / maxf(Engine.time_scale, 0.01)  # niezależne od spowolnienia gry
	_elapsed += real_delta
	_still_time += real_delta
	if _elapsed > max_gesture_time:
		_cancel()
	elif not _split_done and _still_time > pause_split_time:
		_recognizer.split()
		_split_done = true
		gesture_split.emit()


func _begin() -> void:
	_active = true
	_cursor = Vector2.ZERO
	_elapsed = 0.0
	_still_time = 0.0
	_split_done = true  # pauza przed pierwszym ruchem nic nie dzieli
	_recognizer.min_stroke_length = min_stroke_length
	_recognizer.begin(_cursor)
	gesture_started.emit()


func _finish() -> void:
	_active = false
	var directions: PackedStringArray = _recognizer.finish()
	gesture_measured.emit(_recognizer.last_straightness)
	gesture_finished.emit(directions)


func _cancel() -> void:
	_active = false
	gesture_cancelled.emit()
