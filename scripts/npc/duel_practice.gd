class_name DuelPractice
extends Node3D
## Dwóch NPC ćwiczy pojedynek: stoją naprzeciw siebie z różdżkami wycelowanymi w przeciwnika,
## co jakiś czas jeden „rzuca” (błysk różdżki i trafienia), drugi chwieje się od trafienia.

@export var spot_a: NpcSpot
@export var spot_b: NpcSpot
@export var interval: Vector2 = Vector2(2.5, 5.0)
@export var bolt_color: Color = Color(1.0, 0.75, 0.35)
@export var hit_force: float = 4.0
## Wysokość celu (pierś) i końca różdżki względem postaci (model patrzy w +Z).
@export var aim_height: float = 1.25
@export var tip_offset: Vector3 = Vector3(-0.25, 1.25, 0.5)


func _ready() -> void:
	await get_tree().process_frame  # NpcSpot tworzy postacie w _ready
	if spot_a == null or spot_b == null or spot_a.npc == null or spot_b.npc == null:
		return
	var a: Npc = spot_a.npc
	var b: Npc = spot_b.npc
	for pair in [[a, b], [b, a]]:
		pair[0].turn_to_player = false
		pair[0].face(pair[1].global_position, 0.0)
		pair[0].set_wand_drawn(true)
	await get_tree().create_timer(0.3).timeout  # różdżka w dłoni
	_aim(a, b)
	_aim(b, a)
	_exchange_loop(a, b)


func _aim(from: Npc, to: Npc) -> void:
	from.aim_wand(to.global_position + Vector3.UP * aim_height)


func _exchange_loop(a: Npc, b: Npc) -> void:
	var caster: Npc = a if randf() < 0.5 else b
	while is_inside_tree() and is_instance_valid(a) and is_instance_valid(b):
		await get_tree().create_timer(randf_range(interval.x, interval.y)).timeout
		var target: Npc = b if caster == a else a
		_cast(caster, target)
		caster = target


func _cast(caster: Npc, target: Npc) -> void:
	SpellFlash.spawn(self, caster.to_global(tip_offset), bolt_color, 2.0, 2.5, 0.35)
	await get_tree().create_timer(0.15).timeout
	if not is_instance_valid(target):
		return
	var hit: Vector3 = target.global_position + Vector3.UP * aim_height
	SpellFlash.spawn(self, hit, bolt_color, 3.0, 3.0, 0.5)
	target.push_back(target.global_position - caster.global_position, hit_force)
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(target) and is_instance_valid(caster):
		_aim(target, caster)  # po zachwianiu znów celuje
