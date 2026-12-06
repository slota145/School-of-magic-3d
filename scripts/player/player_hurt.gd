class_name PlayerHurt
extends Node
## Łączy trafienia gracza ze zdrowiem i reakcjami: odchylenie ciała, odrzut, wstrząs kamery,
## ogłuszenie (blokada ruchu i zaklęć).

signal stun_changed(stunned: bool)

@export var body: PlayerController
@export var health: Health
@export var model: Node3D
@export var camera_rig: ThirdPersonCamera
## Obrażenia, przy których reakcja ma pełną siłę.
@export var full_reaction_damage: float = 20.0
@export var knockback: float = 2.5
@export var shake_strength: float = 0.08
@export var shake_time: float = 0.25

var _reaction: HitReaction


func _ready() -> void:
	var found: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		_reaction = HitReaction.new()
		_reaction.name = "HitReaction"
		found[0].add_child(_reaction)
		found[0].move_child(_reaction, mini(1, found[0].get_child_count() - 1))  # po pozie różdżki
	body.hit_taken.connect(health.damage)
	health.damaged.connect(_on_damaged)
	health.knocked_out.connect(_set_stunned.bind(true))
	health.recovered.connect(_set_stunned.bind(false))


func _on_damaged(amount: float, direction: Vector3) -> void:
	var k: float = clampf(amount / full_reaction_damage, 0.2, 1.0)
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z).normalized()
	if _reaction:
		_reaction.hit(flat, k)
	body.apply_knockback(flat * knockback * k)
	if camera_rig:
		camera_rig.shake(shake_strength * k, shake_time)


func _set_stunned(value: bool) -> void:
	body.stunned = value
	if _reaction:
		_reaction.set_knocked(value)
	stun_changed.emit(value)
