class_name CauldronBubbleSfx
extends AudioStreamPlayer
## Bulgotanie kociołka w pętli; głośność rośnie z temperaturą ognia.

@export var sound: AudioStream = preload("res://assets/audio/sfx/cauldron_bubble.wav")
## Temperatura (0..1), od której słychać bulgotanie.
@export var min_temperature: float = 0.3
@export var quiet_db: float = -24.0
@export var loud_db: float = -2.0


func _ready() -> void:
	stream = sound
	finished.connect(play)
	on_temperature_changed(0.0)


func on_temperature_changed(temperature: float) -> void:
	if temperature < min_temperature:
		if playing:
			stop()
		return
	var t: float = inverse_lerp(min_temperature, 1.0, temperature)
	volume_db = lerpf(quiet_db, loud_db, clampf(t, 0.0, 1.0))
	pitch_scale = lerpf(0.9, 1.1, clampf(t, 0.0, 1.0))
	if not playing:
		play()
