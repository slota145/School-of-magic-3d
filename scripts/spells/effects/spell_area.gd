class_name SpellArea
extends RefCounted
## Trafienie obszarowe zaklęcia: cele zaklęć (receive_spell), ciała (take_hit), odpychanie
## brył (RigidBody3D – impuls) i węzłów z metodą push_back(dir, siła) (kukły, NPC).


## Zwraca liczbę trafionych. `push_dir` = ZERO → od środka; `damage` < 0 → spell.base_power.
static func affect(spell: SpellData, caster: Node, world: Node3D, center: Vector3, radius: float,
		push_force: float = 0.0, push_dir: Vector3 = Vector3.ZERO, damage: float = -1.0) -> int:
	var done: Array[Node] = []
	var dmg: float = spell.base_power if damage < 0.0 else damage
	for t in world.get_tree().get_nodes_in_group(&"spell_target"):
		var p: Vector3 = t.get_aim_point() if t.has_method(&"get_aim_point") else (t as Node3D).global_position
		if t == caster or p.distance_to(center) > radius:
			continue
		if t.has_method(&"receive_spell"):
			t.receive_spell(spell)
		if push_force > 0.0 and t.has_method(&"push_back"):
			t.push_back(_dir(center, p, push_dir), push_force)
		done.append(t)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = radius
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), center)
	if caster is CollisionObject3D:
		q.exclude = [(caster as CollisionObject3D).get_rid()]
	for hit in world.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var body: Node3D = hit.collider as Node3D
		if body == null or _owner_in(body, done):
			continue
		var dir: Vector3 = _dir(center, body.global_position, push_dir)
		if body is RigidBody3D and push_force > 0.0:
			var rb: RigidBody3D = body
			rb.apply_central_impulse((dir + Vector3.UP * 0.35).normalized() * push_force * rb.mass * 0.6)
		if body.has_method(&"take_hit"):
			body.take_hit(dmg, dir)
		var pusher: Node = _with_method(body, &"push_back")
		if pusher and push_force > 0.0 and not pusher in done:
			pusher.push_back(dir, push_force)
			done.append(pusher)
		done.append(body)
	return done.size()


static func _dir(center: Vector3, p: Vector3, push_dir: Vector3) -> Vector3:
	if push_dir != Vector3.ZERO:
		return push_dir.normalized()
	var d: Vector3 = p - center
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


static func _with_method(node: Node, method: StringName) -> Node:
	while node:
		if node.has_method(method):
			return node
		node = node.get_parent()
	return null


static func _owner_in(node: Node, nodes: Array[Node]) -> bool:
	while node:
		if node in nodes:
			return true
		node = node.get_parent()
	return false
