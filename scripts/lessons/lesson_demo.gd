class_name LessonDemo
extends Node
## Pokaz nauczyciela: odwraca się do celu (np. świecy), wyciąga różdżkę (postawa do rzucania) albo macha ręką, rzuca zaklęcie
## (SpellData.effect_scene), potem wraca wzrokiem do ucznia.

signal demo_cast(spell: SpellData)

@export var teacher_spot: NpcSpot
## Cel pokazu; jeśli ma extinguish() (świeca), prepare() go gasi.
@export var target: Node3D
@export var sound: AudioStreamPlayer3D
@export var animation: StringName = &"gestures/dismissing_gesture"
## Wyciąga różdżkę na czas pokazu zamiast gestu `animation`.
@export var draw_wand: bool = true
@export var turn_time: float = 0.45
@export var cast_delay: float = 0.7
## Dłoń nauczyciela względem postaci (lokalnie, model patrzy w +Z).
@export var hand_offset: Vector3 = Vector3(-0.2, 1.4, 0.4)
@export var look_back_delay: float = 1.8


## Przygotowanie celu (gasi świecę, żeby pokaz mógł ją zapalić).
func prepare() -> void:
	if target and target.has_method(&"extinguish"):
		target.extinguish()


func play(spell: SpellData, look_back_at: Vector3) -> void:
	var npc: Npc = teacher_spot.npc
	npc.face(target.global_position)
	await get_tree().create_timer(turn_time).timeout
	if draw_wand:
		npc.set_wand_drawn(true)
		npc.aim_wand(target.global_position)
	else:
		npc.perform(animation)
	await get_tree().create_timer(cast_delay).timeout
	get_tree().create_timer(look_back_delay).timeout.connect(func() -> void:
		npc.face(look_back_at)
		if draw_wand:
			npc.aim_wand(Vector3.ZERO, 0.0)
			npc.set_wand_drawn(false))
	if spell.effect_scene == null or not is_inside_tree():
		return
	var origin: Vector3 = npc.to_global(hand_offset)
	var aim: Node3D = Node3D.new()
	add_child(aim)
	aim.global_position = origin
	aim.look_at(target.global_position)
	var effect: Node3D = spell.effect_scene.instantiate() as Node3D
	var tree: SceneTree = get_tree()
	(tree.current_scene if tree.current_scene else tree.root).add_child(effect)
	effect.setup(spell, null, aim, origin, null)
	aim.queue_free()
	if sound and spell.cast_sound:
		sound.global_position = origin
		sound.stream = spell.cast_sound
		sound.volume_db = spell.cast_volume_db
		sound.play()
	demo_cast.emit(spell)
