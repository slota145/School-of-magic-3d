class_name SpellEffectSpawner
extends Node
## Tworzy scenę efektu zaklęcia (SpellData.effect_scene) u końca różdżki i wywołuje
## na niej setup(spell, caster, aim, origin, target).

signal effect_spawned(effect: Node3D, spell: SpellData)

@export var targeting: SpellTargeting
@export var caster_body: CollisionObject3D
## Oś celowania (kamera).
@export var aim: Node3D
## Grupa znacznika końca różdżki (szukany wśród potomków rzucającego).
@export var origin_group: StringName = &"wand_tip"
@export var fallback_height: float = 1.3


func on_spell_cast(spell: SpellData) -> void:
	if spell.effect_scene == null:
		return
	var effect: Node3D = spell.effect_scene.instantiate() as Node3D
	var tree: SceneTree = get_tree()
	(tree.current_scene if tree.current_scene else tree.root).add_child(effect)
	var target: Node3D = targeting.find_target() if targeting else null
	effect.setup(spell, caster_body, aim, get_origin(), target)
	effect_spawned.emit(effect, spell)


func get_origin() -> Vector3:
	for node in get_tree().get_nodes_in_group(origin_group):
		if caster_body.is_ancestor_of(node):
			return (node as Node3D).global_position
	return caster_body.global_position + Vector3.UP * fallback_height
