class_name BrewKnob
extends StationItem
## Pokrętło ognia (narzędzie): ruch myszy w bok (lub w górę) obraca je i zmienia poziom 0..1.

signal level_changed(level: float)

@export var dial: Node3D
## Położenie wskaźnika przy zgaszonym ogniu (0 = góra, ujemne = w lewo).
@export var start_angle_deg: float = -90.0
## Kąt obrotu (zgodnie z zegarem) od zgaszonego do pełnego ognia.
@export var max_angle_deg: float = 180.0
## Zmiana poziomu na piksel ruchu myszy.
@export var sensitivity: float = 0.004

var level: float = 0.0


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_apply()


func is_tool() -> bool:
	return true


func hover_text() -> String:
	return "Pokrętło ognia (%d%%) – przytrzymaj LPM i ruszaj myszą w prawo/lewo" % roundi(level * 100.0)


func set_held(value: bool) -> void:
	held = value
	var t: Tween = create_tween()
	t.tween_property(dial, "scale", Vector3.ONE * (1.12 if value else 1.0), 0.1)


func tool_motion(relative: Vector2) -> void:
	set_level(level + (relative.x - relative.y) * sensitivity)


func set_level(value: float) -> void:
	var v: float = clampf(value, 0.0, 1.0)
	if is_equal_approx(v, level):
		return
	level = v
	_apply()
	level_changed.emit(level)


func _apply() -> void:
	if dial:
		dial.rotation.z = -deg_to_rad(start_angle_deg + max_angle_deg * level)
