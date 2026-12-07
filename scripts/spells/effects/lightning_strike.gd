class_name LightningStrike
extends Node3D
## Piorun: błyskawica z nieba (spod sufitu) w cel albo punkt celowania. Kilka migotań kanału,
## silny błysk z cieniami, iskry, dym, wypalony ślad, wstrząs kamery; trafia obszar wokół uderzenia.

signal struck(position: Vector3, count: int)

@export var sky_height: float = 22.0
@export var flickers: PackedFloat32Array = [0.0, 0.05, 0.11, 0.2]
@export var bolt_life: float = 0.38
@export var hit_radius: float = 1.6
@export var push_force: float = 4.0
@export var color: Color = Color(0.72, 0.82, 1.0)
@export var flash_energy: float = 16.0
@export var flash_range: float = 16.0
@export var shake_strength: float = 0.16
@export var scorch_size: float = 1.8

var spell: SpellData
var caster: CollisionObject3D
var point: Vector3

var _bolt: LightningBolt


func setup(p_spell: SpellData, p_caster: CollisionObject3D, aim: Node3D, origin: Vector3, target: Node3D) -> void:
	spell = p_spell
	caster = p_caster
	point = SpellFx.target_point(aim, caster, target)
	var ground: Vector3 = SpellFx.ground_below(self, point, 3.0, caster, target)
	global_position = ground
	SpellFlash.spawn(get_parent(), origin, color, 3.0, 3.0, 0.25)
	SpellFx.burst_at(get_parent(), origin, SpellFx.particles(
		PackedColorArray([Color(1, 1, 1, 1), Color(color, 0.8), Color(color, 0)]), 16, 0.3, 0.06, Vector2(1.0, 3.0)))
	_bolt = LightningBolt.new()
	_bolt.color = color
	add_child(_bolt)
	_bolt.from = SpellFx.sky_above(self, ground, sky_height, caster)
	_bolt.to = point
	for t in flickers:
		get_tree().create_timer(t).timeout.connect(_flicker)
	_impact()
	var tw: Tween = create_tween()
	tw.tween_interval(flickers[flickers.size() - 1])
	tw.tween_method(func(a: float) -> void: _bolt.regenerate(a), 1.0, 0.0, bolt_life)
	tw.tween_interval(2.5)
	tw.tween_callback(queue_free)


func _flicker() -> void:
	if is_instance_valid(_bolt):
		_bolt.regenerate()
		SpellFlash.spawn(get_parent(), global_position + Vector3.UP * 3.0, color, flash_energy * 0.5, flash_range, 0.12)


func _impact() -> void:
	var parent: Node = get_parent()
	var p: Vector3 = global_position
	SpellFlash.spawn(parent, point + Vector3.UP * 0.8, color, flash_energy, flash_range, 0.6, true)
	SpellFx.burst_at(parent, point + Vector3.UP * 0.1, SpellFx.particles(
		PackedColorArray([Color(1, 1, 1, 1), Color(color, 1), Color(0.3, 0.4, 1, 0)]), 60, 0.7, 0.07,
		Vector2(3.0, 8.0), 70.0, Vector3(0, -9, 0)))
	SpellFx.burst_at(parent, p + Vector3.UP * 0.2, SpellFx.particles(
		PackedColorArray([Color(0.25, 0.25, 0.3, 0.0), Color(0.22, 0.22, 0.26, 0.45), Color(0.2, 0.2, 0.22, 0.0)]), 14, 1.6, 0.9,
		Vector2(0.3, 1.0), 60.0, Vector3(0, 0.6, 0), true, false))
	SpellFx.scorch(parent, p, scorch_size)
	SpellFx.shake(get_tree(), p, shake_strength, 0.45)
	var n: int = SpellArea.affect(spell, caster, self, point, hit_radius, push_force)
	struck.emit(p, n)
