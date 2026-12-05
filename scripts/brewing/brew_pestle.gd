class_name BrewPestle
extends StationItem
## Tłuczek (narzędzie): chwycony wskakuje do moździerza i chodzi góra-dół za ruchem myszy.
## Uderzenie liczy się, gdy opadnie na dno; siła zależy od tego, jak wysoko był uniesiony.

signal pounded(strength: float)

@export var mortar: BrewMortar
## Wysokość dna misy nad początkiem moździerza (tam ląduje koniec tłuczka).
@export var bottom_height: float = 0.04
@export var max_lift: float = 0.09
## Metry na piksel ruchu myszy.
@export var sensitivity: float = 0.0006
## Najsłabsze uderzenie, które jeszcze się liczy (ułamek max_lift).
@export var min_strength: float = 0.2
@export var tilt_deg: float = 12.0

var _home: Transform3D
var _lift: float = 0.0
var _fall_from: float = 0.0
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform


func is_tool() -> bool:
	return true


func hover_text() -> String:
	return "Tłuczek – przytrzymaj LPM i ruszaj myszą w górę i w dół"


func set_held(value: bool) -> void:
	held = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if value:
		_lift = max_lift * 0.5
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
	_fall_from = maxf(_fall_from, _lift)  # najwyższy punkt od ostatniego uderzenia
	if before > 0.0 and _lift <= 0.0:
		var strength: float = clampf(_fall_from / max_lift, 0.0, 1.0)
		if strength >= min_strength:
			mortar.pound(strength)
			pounded.emit(strength)
		_fall_from = 0.0
	global_transform = _pose()


func _pose() -> Transform3D:
	var base: Transform3D = mortar.global_transform
	var basis: Basis = Basis(Vector3.BACK, deg_to_rad(tilt_deg))
	return Transform3D(basis, base.origin + Vector3.UP * (bottom_height + _lift))
