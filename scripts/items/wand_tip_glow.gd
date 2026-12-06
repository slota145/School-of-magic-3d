class_name WandTipGlow
extends Node3D
## Delikatna poświata na końcu różdżki (światło + świecąca kulka), płynnie włączana.

@export var color: Color = Color(0.75, 0.85, 1.0)
@export var light_energy: float = 0.6
@export var light_range: float = 0.8
@export var orb_radius: float = 0.012
@export var fade_time: float = 0.15
@export_range(0.0, 1.0, 0.01) var flicker: float = 0.15

var _light: OmniLight3D
var _orb: MeshInstance3D
var _material: StandardMaterial3D
var _level: float = 0.0
var _tween: Tween
var _time: float = 0.0


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = light_range
	_light.shadow_enabled = false
	add_child(_light)
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = orb_radius
	mesh.height = orb_radius * 2.0
	mesh.material = _material
	_orb = MeshInstance3D.new()
	_orb.mesh = mesh
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orb)
	_set_level(0.0)


func set_glowing(value: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_level, _level, 1.0 if value else 0.0, fade_time)


func _process(delta: float) -> void:
	if _level <= 0.0:
		return
	_time += delta
	var pulse: float = 1.0 + flicker * sin(_time * 9.0) * sin(_time * 5.3)
	_light.light_energy = light_energy * _level * pulse


func _set_level(value: float) -> void:
	_level = value
	visible = value > 0.0
	_light.light_energy = light_energy * value
	_material.albedo_color = Color(color, value)
	_orb.scale = Vector3.ONE * lerpf(0.4, 1.0, value)
