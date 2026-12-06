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
## Obraca się do gracza przy rozmowie (stojący; siedzący nie).
@export var turn_to_player: bool = true

var _gesturing: bool = false


func _ready() -> void:
	if outfit:
		_apply_outfit.call_deferred()  # po ToonMaterialApplier modelu
	model.play(base_animation, 0.0, randf() * 1.0)
	model.animation_finished.connect(_on_animation_finished)
	zone.interacted.connect(_talk)
	if not gestures.is_empty():
		_gesture_loop()


func set_base_animation(anim: StringName) -> void:
	base_animation = anim
	if not _gesturing:
		model.play(anim)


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
		if base_animation == &"basic/idle" and not _gesturing:
			_gesturing = true
			model.play(gestures.pick_random())


func _on_animation_finished(_anim: StringName) -> void:
	if _gesturing:
		_gesturing = false
		model.play(base_animation)


func _apply_outfit() -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var mat: Material = (mi as MeshInstance3D).get_active_material(i)
			if mat is ShaderMaterial:
				var tex: Texture2D = (mat as ShaderMaterial).get_shader_parameter("albedo_texture")
				if tex and outfit_match in tex.resource_path:
					mat = mat.duplicate()
					(mat as ShaderMaterial).set_shader_parameter("albedo_texture", outfit)
					(mi as MeshInstance3D).set_surface_override_material(i, mat)
