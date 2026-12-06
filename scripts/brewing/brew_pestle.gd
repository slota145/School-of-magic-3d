class_name BrewPestle
extends StationItem
## Tłuczek (narzędzie): chwycony wskakuje do moździerza i chodzi góra-dół oraz na boki za myszą.
## Uderzenie liczy się, gdy opadnie na dno; siła zależy od tego, jak wysoko był uniesiony.
## Przesuwanie dociśniętego tłuczka na boki rozciera składniki (słabiej niż uderzenia).

signal pounded(strength: float)
## Kawałek drogi rozcierania po dnie (do dźwięku).
signal rubbed

@export var mortar: BrewMortar
## Wysokość dna misy nad początkiem moździerza (tam ląduje koniec tłuczka).
@export var bottom_height: float = 0.04
@export var max_lift: float = 0.09
## Metry na piksel ruchu myszy.
@export var sensitivity: float = 0.0006
## Najsłabsze uderzenie, które jeszcze się liczy (ułamek max_lift).
@export var min_strength: float = 0.2
@export var tilt_deg: float = 12.0
@export_group("Na boki")
## Zasięg ruchu końca tłuczka od środka misy (m) i metry na piksel ruchu myszy.
@export var side_range: float = 0.035
@export var side_sensitivity: float = 0.0004
## Przechył przy skrajnym położeniu i uniesienie końca na ściance misy.
@export var side_tilt_deg: float = 14.0
@export var wall_rise: float = 0.012
## Droga rozcierania (m), która daje tyle co uderzenie o sile `rub_strength`.
@export var rub_distance: float = 0.05
@export var rub_strength: float = 0.25
@export_group("")

var _home: Transform3D
var _lift: float = 0.0
var _fall_from: float = 0.0
var _side: float = 0.0
var _rubbed: float = 0.0
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform


func is_tool() -> bool:
	return true


func hover_text() -> String:
	return "Tłuczek – przytrzymaj LPM: mysz w górę i w dół tłucze, dociśnięty na boki rozciera"


func set_held(value: bool) -> void:
	held = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if value:
		_lift = max_lift * 0.5
		_side = 0.0
		_fall_from = _lift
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
	var side_before: float = _side
	_side = clampf(_side + relative.x * side_sensitivity, -side_range, side_range)
	if _lift <= 0.0 and before <= 0.0:
		_rub(absf(_side - side_before))
	_fall_from = maxf(_fall_from, _lift)  # najwyższy punkt od ostatniego uderzenia
	if before > 0.0 and _lift <= 0.0:
		var strength: float = clampf(_fall_from / max_lift, 0.0, 1.0)
		if strength >= min_strength:
			mortar.pound(strength)
			pounded.emit(strength)
		_fall_from = 0.0
	global_transform = _pose()


func _rub(distance: float) -> void:
	if distance > 0.0:
		rubbed.emit()
	_rubbed += distance
	if _rubbed >= rub_distance:
		_rubbed -= rub_distance
		mortar.rub(rub_strength)


func _pose() -> Transform3D:
	var base: Transform3D = mortar.global_transform
	var k: float = _side / side_range if side_range > 0.0 else 0.0
	var basis: Basis = Basis(Vector3.BACK, deg_to_rad(tilt_deg + k * side_tilt_deg))
	var offset: Vector3 = Vector3(_side, bottom_height + _lift + k * k * wall_rise, 0.0)
	return Transform3D(basis, base.origin + offset)
