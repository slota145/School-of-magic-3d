class_name BrewLadle
extends StationItem
## Chochla (narzędzie): chwycona wskakuje do kociołka, ruch myszy wodzi nią po wywarze.
## Ruchy rozpoznaje StirTracker (obroty i pociągnięcia), każdy rozpoznany ruch → `stirred`.

signal stirred(move: String)

@export var cauldron: BrewCauldron
## Środek tafli wywaru (lokalnie w kociołku) i promień, po którym chodzi chochla.
@export var liquid_height: float = 0.205
@export var stir_radius: float = 0.1
## Ułamek promienia na piksel ruchu myszy.
@export var sensitivity: float = 0.006
## Wysokość i promień wylotu kociołka (lokalnie): trzonek zawsze przechodzi przez otwór.
@export var rim_height: float = 0.26
@export var rim_clear_radius: float = 0.07
## Pochylenie trzonka w stronę gracza (przesunięcie na wysokości wylotu).
@export var lean: Vector3 = Vector3(0.02, 0.0, 0.035)
## Zanurzenie czerpaka pod taflą.
@export var dip: float = 0.03

var tracker: StirTracker = StirTracker.new()
var _home: Transform3D
var _pos: Vector2 = Vector2.ZERO
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform


func is_tool() -> bool:
	return true


func hover_text() -> String:
	return "Chochla – przytrzymaj LPM i mieszaj ruchem myszy (kółka lub pociągnięcia)"


func set_held(value: bool) -> void:
	held = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if value:
		_pos = Vector2(0.0, 0.6)
		tracker.reset(_pos)
		_tween.tween_property(self, "global_transform", _pose(), 0.25).set_trans(Tween.TRANS_SINE)
	else:
		for move in tracker.finish():
			stirred.emit(move)
		_tween.tween_property(self, "global_transform", _home, 0.3).set_trans(Tween.TRANS_SINE)


func tool_motion(relative: Vector2) -> void:
	if _tween and _tween.is_running():
		return
	_pos = (_pos + relative * sensitivity).limit_length(1.0)
	for move in tracker.feed(_pos):
		stirred.emit(move)
	global_transform = _pose()


## Czerpak w punkcie `_pos` dysku; trzonek celuje w punkt wylotu leżący wewnątrz otworu.
func _pose() -> Transform3D:
	var c: Transform3D = cauldron.global_transform
	var flat: Vector3 = Vector3(_pos.x, 0.0, _pos.y) * stir_radius
	var tip: Vector3 = Vector3(flat.x, liquid_height - dip, flat.z)
	var rim: Vector3 = (flat * 0.6 + lean).limit_length(rim_clear_radius)
	rim.y = rim_height
	var up: Vector3 = c.basis * (rim - tip).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, up)), c * tip)
