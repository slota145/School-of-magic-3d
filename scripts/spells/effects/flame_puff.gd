class_name FlamePuff
extends Node3D
## Płomień: krótki podmuch ognia z różdżki (stożek ok. 2,5 m, nie kula ognia).
## Po chwili sprawdza stożek: cele zaklęć dostają receive_spell (np. świeca się zapala), ciała – take_hit.

signal burned(target: Node3D)

@export var reach: float = 2.5
@export_range(5.0, 60.0) var cone_angle_deg: float = 25.0
## Opóźnienie trafienia (ogień musi dolecieć).
@export var hit_delay: float = 0.15
@export var lifetime: float = 1.4
@export var aim_distance: float = 30.0
@export var flames: GPUParticles3D
@export var embers: GPUParticles3D
@export var light: OmniLight3D
@export var light_energy: float = 1.8
@export var light_fade_time: float = 0.6

var spell: SpellData
var caster: CollisionObject3D
var direction: Vector3 = Vector3.FORWARD


func setup(p_spell: SpellData, p_caster: CollisionObject3D, aim: Node3D, origin: Vector3, _target: Node3D) -> void:
	spell = p_spell
	caster = p_caster
	global_position = origin
	var to: Vector3 = _aim_ray_point(aim) - origin
	direction = to.normalized() if to.length() > 0.3 else -aim.global_basis.z
	var up: Vector3 = Vector3.UP if absf(direction.y) < 0.98 else Vector3.RIGHT
	look_at(origin + direction, up)
	flames.restart()
	embers.restart()
	light.light_energy = light_energy
	var tw: Tween = create_tween()
	tw.tween_property(light, "light_energy", 0.0, light_fade_time).set_ease(Tween.EASE_IN)
	get_tree().create_timer(hit_delay).timeout.connect(_burn)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


## Czy punkt leży w stożku ognia.
func in_cone(point: Vector3) -> bool:
	var d: Vector3 = point - global_position
	if d.length() > reach:
		return false
	return d.length() < 0.2 or rad_to_deg(direction.angle_to(d)) <= cone_angle_deg


func _burn() -> void:
	if not is_inside_tree():
		return
	var done: Array[Node] = []
	for t in get_tree().get_nodes_in_group(&"spell_target"):
		var p: Vector3 = t.get_aim_point() if t.has_method(&"get_aim_point") else (t as Node3D).global_position
		if t != caster and in_cone(p) and t.has_method(&"receive_spell"):
			t.receive_spell(spell)
			done.append(t)
			burned.emit(t)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = reach * 0.5
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), global_position + direction * reach * 0.5)
	if caster:
		q.exclude = [caster.get_rid()]
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var body: Node = hit.collider
		if _has_ancestor_in(body, done) or not body.has_method(&"take_hit"):
			continue
		if in_cone((body as Node3D).global_position + Vector3.UP * 0.9):
			body.take_hit(spell.base_power, direction)
			burned.emit(body)


func _has_ancestor_in(node: Node, nodes: Array[Node]) -> bool:
	while node:
		if node in nodes:
			return true
		node = node.get_parent()
	return false


func _aim_ray_point(aim: Node3D) -> Vector3:
	var from: Vector3 = aim.global_position
	var to: Vector3 = from - aim.global_basis.z * aim_distance
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	if caster:
		q.exclude = [caster.get_rid()]
	var hit: Dictionary = aim.get_world_3d().direct_space_state.intersect_ray(q)
	return to if hit.is_empty() else hit.position
