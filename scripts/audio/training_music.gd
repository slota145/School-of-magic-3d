class_name TrainingMusic
extends AudioStreamPlayer
## Trening z miotaczem kul: na czas strzelania muzyka pojedynku zamiast spokojnej. Gdy gracz sam
## wyłączy strzelanie po dłuższej sesji bez powalenia – fanfara zwycięstwa.

@export var calm_music: AudioPlaylist
@export var combat_music: AudioPlaylist
@export var win_sound: AudioStream = preload("res://assets/audio/sfx/duel_win.wav")
## Najkrótsza sesja (s), po której wyłączenie strzelania liczy się jako wygrana.
@export var min_session: float = 20.0

var _active: int = 0
var _started_ms: int = 0
var _lost: bool = false


func on_shooting_changed(active: bool) -> void:
	var before: int = _active
	_active = maxi(_active + (1 if active else -1), 0)
	if before == 0 and _active > 0:
		_started_ms = Time.get_ticks_msec()
		_lost = false
		_set_combat(true)
	elif before > 0 and _active == 0:
		_set_combat(false)
		var lasted: float = (Time.get_ticks_msec() - _started_ms) / 1000.0
		if not _lost and lasted >= min_session:
			stream = win_sound
			play()


func on_player_knocked_out() -> void:
	_lost = true


func _set_combat(value: bool) -> void:
	if calm_music:
		calm_music.set_suspended(value)
	if combat_music:
		if value and not combat_music.playing:
			combat_music.play_next()
		combat_music.set_suspended(not value)
