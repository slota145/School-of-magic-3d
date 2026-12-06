class_name HealthBar
extends ProgressBar
## Pasek zdrowia: widoczny po trafieniu, chowa się po chwili przy pełnym zdrowiu.

@export var hide_delay: float = 1.5
@export var fade_time: float = 0.4

var _full_for: float = 0.0


func _ready() -> void:
	modulate.a = 0.0


func on_health_changed(hp: float, max_hp: float) -> void:
	max_value = max_hp
	value = hp
	if hp < max_hp:
		_full_for = 0.0
		modulate.a = 1.0


func _process(delta: float) -> void:
	if value < max_value:
		return
	_full_for += delta
	if _full_for > hide_delay:
		modulate.a = move_toward(modulate.a, 0.0, delta / fade_time)
