class_name BrewingSfx
extends AudioStreamPlayer
## Dźwięki stanowiska warzenia: słoje, krojenie, tłuczek, mieszanie, kociołek, wynik mikstury.

@export var jar_sound: AudioStream = preload("res://assets/audio/sfx/jar_take.wav")
@export var drop_sound: AudioStream = preload("res://assets/audio/sfx/ingredient_drop.wav")
@export var chop_sound: AudioStream = preload("res://assets/audio/sfx/chop_board.wav")
@export var pound_sound: AudioStream = preload("res://assets/audio/sfx/mortar_pestle.wav")
@export var grind_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/mortar_grind_a.wav"),
	preload("res://assets/audio/sfx/mortar_grind_b.wav"),
]
## Odstęp (s) między dźwiękami rozcierania i ich głośność (dB).
@export var grind_interval: float = 0.35
@export var grind_db: float = -6.0
@export var stir_sound: AudioStream = preload("res://assets/audio/sfx/ladle_stir.wav")
@export var success_sound: AudioStream = preload("res://assets/audio/sfx/potion_success.wav")
## Nalewanie gotowej mikstury do fiolki (chwilę po fanfarze).
@export var pour_sound: AudioStream = preload("res://assets/audio/sfx/potion_pour.wav")
@export var pour_delay: float = 0.9
@export var fail_sound: AudioStream = preload("res://assets/audio/sfx/potion_fail.wav")
@export_range(0.0, 0.5) var pitch_variation: float = 0.08
## Najcichsze uderzenie tłuczkiem (dB względem pełnego).
@export var pound_min_db: float = -10.0

var _last_grind: float = -10.0


func on_jar_taken(_count: int) -> void:
	_play(jar_sound)


func on_ingredient_added(_portion: IngredientPortion) -> void:
	_play(drop_sound)


## Początek nalewania z fiolki / butelki / menzurki.
func on_pouring_changed(pouring: bool) -> void:
	if pouring:
		_play(pour_sound, -4.0)


func on_cut_made(_success: bool) -> void:
	_play(chop_sound)


func on_pounded(strength: float) -> void:
	_play(pound_sound, lerpf(pound_min_db, 0.0, strength))


func on_rubbed() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last_grind < grind_interval:
		return
	_last_grind = now
	_play(grind_sounds.pick_random(), grind_db)


func on_stirred(_move: String) -> void:
	_play(stir_sound)


func on_brew_finished(_recipe: PotionRecipe, _quality: float) -> void:
	_play(success_sound)
	get_tree().create_timer(pour_delay).timeout.connect(_play.bind(pour_sound))


func on_brew_ruined(_reason: String) -> void:
	_play(fail_sound)


func _play(sound: AudioStream, gain_db: float = 0.0) -> void:
	if sound == null:
		return
	# osobny "głos" na dźwięk – nakładające się czynności nie ucinają się nawzajem
	var playback: AudioStreamPlaybackPolyphonic = _polyphonic()
	if playback:
		playback.play_stream(sound, 0.0, gain_db, 1.0 + randf_range(-pitch_variation, pitch_variation), \
				AudioServer.PLAYBACK_TYPE_DEFAULT, bus)


func _polyphonic() -> AudioStreamPlaybackPolyphonic:
	if not stream is AudioStreamPolyphonic:
		var poly: AudioStreamPolyphonic = AudioStreamPolyphonic.new()
		poly.polyphony = 8
		stream = poly
	if not playing:
		play()
	return get_stream_playback() as AudioStreamPlaybackPolyphonic
