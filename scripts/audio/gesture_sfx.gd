class_name GestureSfx
extends AudioStreamPlayer
## Dźwięki rysowania gestu: świst na start, "ding" po zamknięciu każdej kreski.

@export var start_sound: AudioStream = preload("res://assets/audio/sfx/stroke_whoosh.wav")
@export var split_sound: AudioStream = preload("res://assets/audio/sfx/stroke_ding.wav")
@export_range(0.0, 0.5) var pitch_variation: float = 0.06
## Każda kolejna kreska w geście lekko podnosi ton "ding".
@export var split_pitch_step: float = 0.06

var _splits: int = 0


func on_gesture_started() -> void:
	_splits = 0
	_play(start_sound, 1.0)


func on_gesture_split() -> void:
	_splits += 1
	_play(split_sound, 1.0 + split_pitch_step * _splits)


func _play(sound: AudioStream, base_pitch: float) -> void:
	if sound == null:
		return
	stream = sound
	pitch_scale = base_pitch + randf_range(-pitch_variation, pitch_variation)
	play()
