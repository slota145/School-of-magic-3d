class_name PlayerSfx
extends AudioStreamPlayer3D
## Kroki (co określony dystans po ziemi), skok i lądowanie gracza.

@export var body: CharacterBody3D
@export var footstep_sounds: Array[AudioStream] = [preload("res://assets/audio/sfx/footstep_stone.wav")]
@export var jump_sound: AudioStream = preload("res://assets/audio/sfx/jump.wav")
@export var land_sound: AudioStream = preload("res://assets/audio/sfx/land.wav")
@export var hurt_sound: AudioStream = preload("res://assets/audio/sfx/player_hurt.wav")
## Metry poziomego ruchu między krokami.
@export var step_distance: float = 0.75
## Minimalna prędkość opadania (m/s), od której słychać lądowanie.
@export var land_min_speed: float = 2.0
@export_range(0.0, 0.5) var pitch_variation: float = 0.1

var _walked: float = 0.0
var _was_on_floor: bool = true
var _fall_speed: float = 0.0


func _physics_process(delta: float) -> void:
	if body == null:
		return
	var on_floor: bool = body.is_on_floor()
	if on_floor:
		if not _was_on_floor and _fall_speed >= land_min_speed:
			_play(land_sound)
			_walked = 0.0
		var horizontal: Vector2 = Vector2(body.velocity.x, body.velocity.z)
		_walked += horizontal.length() * delta
		if _walked >= step_distance:
			_walked = 0.0
			_play(footstep_sounds.pick_random() if not footstep_sounds.is_empty() else null)
	else:
		_fall_speed = maxf(-body.velocity.y, 0.0)
	_was_on_floor = on_floor


func on_jumped() -> void:
	_play(jump_sound)


func on_damaged(_amount: float, _direction: Vector3) -> void:
	_play(hurt_sound)


func _play(sound: AudioStream) -> void:
	if sound == null:
		return
	stream = sound
	pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	play()
