class_name MagicMissile
extends Area3D
## Magiczny pocisk: leci od różdżki, lekko naprowadza się na cel, przy trafieniu
## wywołuje receive_spell i rozbłyskuje. Grupa "projectile" – może go zablokować zasłona.

signal impacted(position: Vector3, target: Node3D)

@export var speed: float = 16.0
## Szybkość skrętu w stronę celu (rad/s).
@export var turn_rate: float = 3.5
@export var hit_radius: float = 0.45
@export var lifetime: float = 3.0
@export var aim_distance: float = 40.0
@export var core: Node3D
@export var light: OmniLight3D
@export var trail: GPUParticles3D
@export var burst: GPUParticles3D
@export_group("Błyski")
@export var cast_flash_energy: float = 4.0
@export var cast_flash_range: float = 4.0
@export var impact_flash_energy: float = 10.0
@export var impact_flash_range: float = 8.0
@export var flash_time: float = 0.5

var spell: SpellData
var caster: CollisionObject3D
var target: Node3D

var _velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _done: bool = false


func _ready() -> void:
	add_to_group(&"projectile")


func setup(p_spell: SpellData, p_caster: CollisionObject3D, aim: Node3D, origin: Vector3, p_target: Node3D) -> void:
	spell = p_spell
	caster = p_caster
	target = p_target
	global_position = origin
	var dest: Vector3 = _aim_point(target) if target else _aim_ray_point(aim)
	_velocity = (dest - origin).normalized() * speed
	SpellFlash.spawn(get_parent(), origin, light.light_color, cast_flash_energy, cast_flash_range, flash_time * 0.5)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if _age > lifetime:
		_impact(null)
		return
	if is_instance_valid(target):
		var to_target: Vector3 = _aim_point(target) - global_position
		if to_target.length() < hit_radius:
			_impact(target)
			return
		var dir: Vector3 = _velocity.normalized().slerp(to_target.normalized(), minf(1.0, turn_rate * delta))
		_velocity = dir * speed
	var next: Vector3 = global_position + _velocity * delta
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position, next)
	if caster:
		q.exclude = [caster.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		global_position = next
	else:
		global_position = hit.position
		if hit.collider.has_method(&"take_hit"):
			hit.collider.take_hit(spell.base_power, _velocity.normalized())
		_impact(_spell_target_of(hit.collider))


## Wywoływane przez zasłonę: pocisk rozbija się bez trafienia.
func block() -> void:
	_impact(null)


func _impact(hit_target: Node3D) -> void:
	_done = true
	set_deferred(&"monitorable", false)
	if hit_target and hit_target.has_method(&"receive_spell"):
		hit_target.receive_spell(spell)
	SpellFlash.spawn(get_parent(), global_position, light.light_color, impact_flash_energy, impact_flash_range, flash_time, true)
	core.visible = false
	light.visible = false
	trail.emitting = false
	burst.restart()
	impacted.emit(global_position, hit_target)
	get_tree().create_timer(maxf(trail.lifetime, burst.lifetime) + 0.1).timeout.connect(queue_free)


func _spell_target_of(node: Node) -> Node3D:
	while node:
		if node.is_in_group(&"spell_target"):
			return node as Node3D
		node = node.get_parent()
	return null


func _aim_point(t: Node3D) -> Vector3:
	return t.get_aim_point() if t.has_method(&"get_aim_point") else t.global_position


func _aim_ray_point(aim: Node3D) -> Vector3:
	var from: Vector3 = aim.global_position
	var to: Vector3 = from - aim.global_basis.z * aim_distance
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	if caster:
		q.exclude = [caster.get_rid()]
	var hit: Dictionary = aim.get_world_3d().direct_space_state.intersect_ray(q)
	return to if hit.is_empty() else hit.position
