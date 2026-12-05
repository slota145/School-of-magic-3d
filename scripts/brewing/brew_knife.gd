class_name BrewKnife
extends StationItem
## Nóż (narzędzie): chwycony staje nad deską; ruch myszy w bok przesuwa ostrze wzdłuż deski,
## w górę/dół unosi i opuszcza. Cięcie liczy się, gdy ostrze opadnie na deskę z wysokości.

signal cut_made(success: bool)

@export var board: BrewBoard
@export var max_lift: float = 0.06
## Metry na piksel ruchu myszy (pionowo / poziomo).
@export var sensitivity: float = 0.0006
@export var slide_sensitivity: float = 0.0004
## Zasięg przesuwania ostrza od środka deski.
@export var slide_range: float = 0.11
## Najniższe uniesienie (ułamek max_lift), z którego opadnięcie jeszcze tnie.
@export var min_drop: float = 0.3

var _home: Transform3D
var _lift: float = 0.0
var _slide: float = 0.0
var _peak: float = 0.0
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform


func is_tool() -> bool:
	return true


func hover_text() -> String:
	return "Nóż – przytrzymaj LPM: mysz w bok ustawia ostrze, w dół tnie"


func set_held(value: bool) -> void:
	held = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if value:
		_lift = max_lift
		_peak = _lift
		_tween.tween_property(self, "global_transform", _pose(), 0.2).set_trans(Tween.TRANS_SINE)
	else:
		_tween.tween_property(self, "global_transform", _home, 0.3).set_trans(Tween.TRANS_SINE)


func tool_motion(relative: Vector2) -> void:
	if _tween and _tween.is_running():
		return
	var before: float = _lift
	_lift = clampf(_lift - relative.y * sensitivity, 0.0, max_lift)
	if _lift < 0.001:  # dociśnięty (bez resztek błędu zaokrągleń)
		_lift = 0.0
	if _lift > 0.0:  # przesuwać można tylko uniesione ostrze
		_slide = clampf(_slide + relative.x * slide_sensitivity, -slide_range, slide_range)
	_peak = maxf(_peak, _lift)
	if before > 0.0 and _lift <= 0.0:
		if _peak >= min_drop * max_lift:
			cut_made.emit(board.cut_at(global_position))
		_peak = 0.0
	global_transform = _pose()


func _pose() -> Transform3D:
	var local: Transform3D = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(_slide, board.surface_height + _lift, 0.0))
	return board.global_transform * local
