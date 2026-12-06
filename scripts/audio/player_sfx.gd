class_name PlayerSfx
extends AudioStreamPlayer3D
## Kroki zgrane z animacją (stopa opada do podłogi), skok, lądowanie i obrażenia gracza.

@export var body: CharacterBody3D
@export var skeleton: Skeleton3D
@export var foot_bones: PackedStringArray = ["LeftFoot", "RightFoot"]
@export var footstep_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/footstep_stone_a.wav"),
	preload("res://assets/audio/sfx/footstep_stone_b.wav"),
]
@export var jump_sound: AudioStream = preload("res://assets/audio/sfx/jump.wav")
@export var land_sound: AudioStream = preload("res://assets/audio/sfx/land.wav")
@export var hurt_sound: AudioStream = preload("res://assets/audio/sfx/player_hurt.wav")
## Szelest szaty przy wyjmowaniu/chowaniu różdżki i dźwięk powalenia.
@export var robe_sound: AudioStream = preload("res://assets/audio/sfx/robe_rustle.wav")
@export var robe_volume_db: float = -6.0
@export var knocked_out_sound: AudioStream = preload("res://assets/audio/sfx/duel_lose.wav")
@export_group("Kroki")
## Wysokość kości stopy nad ciałem (m), poniżej której stopa „stoi” – wtedy krok.
@export var contact_height: float = 0.145
## Stopa musi się unieść ponad tę wysokość, zanim policzy się kolejny krok.
@export var lift_height: float = 0.17
## Minimalna prędkość pozioma (m/s), od której są kroki.
@export var min_speed: float = 0.3
@export var footstep_volume_db: float = -12.0
@export var run_volume_boost_db: float = 3.0
@export var run_speed: float = 2.6
@export_group("")
## Minimalna prędkość opadania (m/s), od której słychać lądowanie.
@export var land_min_speed: float = 2.0
@export_range(0.0, 0.5) var pitch_variation: float = 0.06

var _was_on_floor: bool = true
var _fall_speed: float = 0.0
var _bone_ids: PackedInt32Array = []
var _armed: Array[bool] = []


func _ready() -> void:
	if skeleton:
		for b in foot_bones:
			_bone_ids.append(skeleton.find_bone(b))
			_armed.append(false)


func _physics_process(_delta: float) -> void:
	if body == null:
		return
	var on_floor: bool = body.is_on_floor()
	if on_floor:
		if not _was_on_floor and _fall_speed >= land_min_speed:
			_play(land_sound)
			_armed.fill(false)  # bez kroku tuż po lądowaniu
		_update_feet()
	else:
		_fall_speed = maxf(-body.velocity.y, 0.0)
	_was_on_floor = on_floor


func _update_feet() -> void:
	var speed: float = Vector2(body.velocity.x, body.velocity.z).length()
	for i in _bone_ids.size():
		if _bone_ids[i] < 0:
			continue
		var foot: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(_bone_ids[i]).origin
		var height: float = foot.y - body.global_position.y
		if height > lift_height:
			_armed[i] = true
		elif _armed[i] and height < contact_height:
			_armed[i] = false
			if speed >= min_speed and not footstep_sounds.is_empty():
				var boost: float = run_volume_boost_db if speed >= run_speed else 0.0
				_play(footstep_sounds.pick_random(), footstep_volume_db + boost)


func on_jumped() -> void:
	_play(jump_sound)


func on_wand_drawn_changed(_drawn: bool) -> void:
	_play(robe_sound, robe_volume_db)


func on_knocked_out() -> void:
	_play(knocked_out_sound)


func on_damaged(_amount: float, _direction: Vector3) -> void:
	_play(hurt_sound)


func _play(sound: AudioStream, gain_db: float = 0.0) -> void:
	if sound == null:
		return
	stream = sound
	volume_db = gain_db
	pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	play()
