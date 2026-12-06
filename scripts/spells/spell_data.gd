class_name SpellData
extends Resource
## Definicja zaklęcia. Sekwencja kresek: kierunki z StrokeRecognizer.DIRECTIONS (np. "N", "SE").

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var sequence: PackedStringArray
@export var base_power: float = 10.0
@export var cooldown: float = 1.0
@export var color: Color = Color(0.7, 0.5, 1.0)
## Scena efektu (np. pocisk, zasłona) z metodą setup(); bez niej – trafienie natychmiastowe.
@export var effect_scene: PackedScene
## Czas działania efektu w sekundach (0 = domyślny efektu).
@export var duration: float = 0.0
## Opcjonalne dźwięki; puste = domyślne z SpellSfx.
@export var cast_sound: AudioStream
## Głośność dźwięku rzucenia (dB) – strojenie per zaklęcie.
@export var cast_volume_db: float = 0.0
@export var hit_sound: AudioStream
## Znane od początku gry (reszta odblokowywana na lekcjach – KnownSpells).
@export var known_at_start: bool = false


func sequence_key() -> String:
	return ",".join(sequence)


func is_valid() -> bool:
	if sequence.is_empty():
		return false
	for d in sequence:
		if not StrokeRecognizer.DIRECTIONS.has(d):
			return false
	return true
