class_name SpellSfx
extends AudioStreamPlayer3D
## Dźwięki zaklęć. Dźwięk z SpellData ma pierwszeństwo, inaczej domyślny.

@export var default_cast_sound: AudioStream = preload("res://assets/audio/sfx/spell_cast.wav")
@export var default_hit_sound: AudioStream = preload("res://assets/audio/sfx/spell_hit.wav")
@export var fail_sound: AudioStream = preload("res://assets/audio/sfx/spell_fizzle.wav")
## Losowe odchylenie wysokości tonu, żeby powtórki nie brzmiały identycznie.
@export_range(0.0, 0.5) var pitch_variation: float = 0.08


func on_spell_cast(spell: SpellData) -> void:
	_play(spell.cast_sound if spell.cast_sound else default_cast_sound, spell.cast_volume_db)


func on_spell_failed(_directions: PackedStringArray) -> void:
	_play(fail_sound)


## Trafienie zaklęciem bez własnego efektu (SpellTargeting.target_hit).
func on_target_hit(_target: Node3D, spell: SpellData) -> void:
	on_spell_hit(spell)


func on_spell_hit(spell: SpellData) -> void:
	_play(spell.hit_sound if spell.hit_sound else default_hit_sound)


func _play(sound: AudioStream, gain_db: float = 0.0) -> void:
	if sound == null:
		return
	stream = sound
	volume_db = gain_db
	pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	play()
