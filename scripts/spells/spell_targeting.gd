class_name SpellTargeting
extends Node
## Po rzuceniu zaklęcia wybiera cel z grupy "spell_target" najbliżej osi celowania
## (kamera) i wywołuje na nim receive_spell(spell). Zaklęcia z effect_scene trafiają
## same (SpellEffectSpawner) – tu są pomijane.

signal target_hit(target: Node3D, spell: SpellData)
signal target_missed(spell: SpellData)

@export var aim: Node3D
## Ciało rzucającego – pomijane w teście widoczności.
@export var caster_body: CollisionObject3D
@export var max_distance: float = 25.0
@export_range(1.0, 60.0) var max_angle_deg: float = 14.0


func on_spell_cast(spell: SpellData) -> void:
	if spell.effect_scene:
		return
	var target: Node3D = find_target()
	if target:
		target.receive_spell(spell)
		target_hit.emit(target, spell)
	else:
		target_missed.emit(spell)


func find_target() -> Node3D:
	var origin: Vector3 = aim.global_position
	var forward: Vector3 = -aim.global_basis.z
	var best: Node3D = null
	var best_angle: float = deg_to_rad(max_angle_deg)
	for node in get_tree().get_nodes_in_group(&"spell_target"):
		var t: Node3D = node as Node3D
		if t == null or not t.has_method(&"receive_spell"):
			continue
		var to: Vector3 = _aim_point(t) - origin
		if to.length() > max_distance:
			continue
		var angle: float = forward.angle_to(to)
		if angle < best_angle and _visible(origin, t):
			best_angle = angle
			best = t
	return best


func _visible(origin: Vector3, t: Node3D) -> bool:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, _aim_point(t))
	if caster_body:
		q.exclude = [caster_body.get_rid()]
	var hit: Dictionary = aim.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	var col: Node = hit.collider
	return col == t or t.is_ancestor_of(col)


func _aim_point(t: Node3D) -> Vector3:
	return t.get_aim_point() if t.has_method(&"get_aim_point") else t.global_position
