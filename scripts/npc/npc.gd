class_name Npc
extends Node3D
## NPC (uczeń/nauczyciel): animacja bazowa, strój (podmiana tekstury), losowe gesty i rozmowa po [E].

signal talked

@export var model: StudentModel
@export var zone: InteractionZone
@export var speech: NpcSpeech
@export var lines: NpcLines
## Tekstura stroju zamiast oryginalnej (o ścieżce zawierającej `outfit_match`).
@export var outfit: Texture2D
@export var outfit_match: String = "basecolor"
@export var base_animation: StringName = &"basic/idle"
@export var gestures: Array[StringName] = []
@export var gesture_interval: Vector2 = Vector2(7.0, 16.0)
## Wyciągnięta różdżka: stanie w postawie do rzucania (`wand_idle_animation`), rękę ustawia WandHolder.
@export var wand_drawn: bool = false
@export var wand_idle_animation: StringName = &"wand/wand_ready"
## Obraca się do gracza przy rozmowie (stojący; siedzący nie).
@export var turn_to_player: bool = true

var _gesturing: bool = false


func _ready() -> void:
	if outfit:
		_apply_outfit.call_deferred()  # po ToonMaterialApplier modelu
	if wand_drawn:
		set_wand_drawn.call_deferred(true)  # po _ready WandHolder modelu
	model.play(base_animation, 0.0, randf() * 1.0)
	model.animation_finished.connect(_on_animation_finished)
	zone.interacted.connect(_talk)
	if not gestures.is_empty():
		_gesture_loop()


func set_base_animation(anim: StringName) -> void:
	base_animation = anim
	if not _gesturing:
		model.play(_current_base())


func set_wand_drawn(drawn: bool) -> void:
	wand_drawn = drawn
	var holder: WandHolder = model.get_node_or_null(^"WandHolder") as WandHolder
	if holder:
		holder.set_drawn(drawn)
	if not _gesturing:
		model.play(_current_base())


## Celuje różdżką w punkt (globalnie); weight 0 = zwykła poza ręki.
func aim_wand(point: Vector3, weight: float = 1.0) -> void:
	var holder: WandHolder = model.get_node_or_null(^"WandHolder") as WandHolder
	if holder:
		holder.set_aim(weight, point, Vector2.ZERO)


func _current_base() -> StringName:
	return wand_idle_animation if wand_drawn and base_animation == &"basic/idle" else base_animation


## Obraca się w stronę punktu (model patrzy w +Z).
func face(point: Vector3, time: float = 0.4) -> void:
	var d: Vector3 = point - global_position
	var yaw: float = atan2(d.x, d.z)
	create_tween().tween_property(self, "global_rotation:y", global_rotation.y + angle_difference(global_rotation.y, yaw), time)


## Jednorazowa animacja (np. pokaz zaklęcia), potem powrót do bazowej.
func perform(anim: StringName) -> void:
	_gesturing = true
	model.play(anim)


func _talk() -> void:
	speech.say(lines.pick() if lines else "")
	if turn_to_player:
		var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
		if player:
			face(player.global_position)
	talked.emit()


func _gesture_loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(gesture_interval.x, gesture_interval.y)).timeout
		if base_animation == &"basic/idle" and not wand_drawn and not _gesturing:
			_gesturing = true
			model.play(gestures.pick_random())


func _on_animation_finished(_anim: StringName) -> void:
	if _gesturing:
		_gesturing = false
		model.play(_current_base())


func _apply_outfit() -> void:
	Outfit.apply(model, outfit, outfit_match)



## Odepchnięcie: stojący NPC odsuwa się (do ściany), każdy chwieje się od pchnięcia.
func push_back(direction: Vector3, force: float) -> void:
	var dir: Vector3 = Vector3(direction.x, 0.0, direction.z).normalized()
	var tw: Tween = create_tween().set_parallel()
	if turn_to_player:  # siedzący zostają na miejscu
		var dist: float = minf(force * 0.08, 1.2)
		var from: Vector3 = global_position + Vector3.UP * 0.9
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + dir * (dist + 0.35))
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			dist = maxf(0.0, from.distance_to(hit.position) - 0.35)
		tw.tween_property(self, "global_position", global_position + dir * dist, 0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var local: Vector3 = model.global_basis.inverse() * dir
	var a: float = clampf(force * 0.03, 0.1, 0.35)
	model.rotation.x = local.z * a
	model.rotation.z = -local.x * a
	tw.tween_property(model, "rotation:x", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:z", 0.0, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
