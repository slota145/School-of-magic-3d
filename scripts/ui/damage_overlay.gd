class_name DamageOverlay
extends ColorRect
## Czerwony błysk brzegów ekranu przy trafieniu i szarość przy ogłuszeniu (shaders/damage_overlay.gdshader).

@export var flash_time: float = 0.45
@export var low_health_hurt: float = 0.25  # stała czerwień poniżej low_health_ratio
@export var low_health_ratio: float = 0.3
@export var stun_fade: float = 0.3

var _flash: float = 0.0
var _base: float = 0.0
var _stun: float = 0.0
var _stun_target: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func on_damaged(amount: float, _direction: Vector3) -> void:
	_flash = clampf(0.5 + amount / 30.0, 0.5, 1.0)


func on_health_changed(hp: float, max_hp: float) -> void:
	_base = low_health_hurt if hp / max_hp < low_health_ratio and hp > 0.0 else 0.0


func on_stun_changed(stunned: bool) -> void:
	_stun_target = 1.0 if stunned else 0.0


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / flash_time, 0.0)
	_stun = move_toward(_stun, _stun_target, delta / stun_fade)
	var hurt: float = maxf(_flash, _base)
	visible = hurt > 0.001 or _stun > 0.001
	if visible:
		material.set_shader_parameter(&"hurt", hurt)
		material.set_shader_parameter(&"stun", _stun)
