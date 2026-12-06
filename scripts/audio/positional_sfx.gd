class_name PositionalSfx
extends AudioStreamPlayer3D
## Jednorazowy dźwięk w miejscu zdarzenia (trafienie, blok). Odpina się od efektu,
## żeby nie zgasł razem z nim, i usuwa się po odegraniu.

@export var sound: AudioStream
@export_range(0.0, 0.5) var pitch_variation: float = 0.08


func play_at(world_position: Vector3, _other: Node3D = null) -> void:
	if sound == null or not is_inside_tree():
		return
	var host: Node = owner.get_parent() if owner and owner.get_parent() else get_parent()
	if host != get_parent():
		reparent(host)
	global_position = world_position
	stream = sound
	pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	if not finished.is_connected(queue_free):
		finished.connect(queue_free)
	play()
