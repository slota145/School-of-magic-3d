class_name AudioPlaylist
extends AudioStreamPlayer
## Odtwarza utwory po kolei w kółko (muzyka, tło). Jeden utwór = pętla.

@export var tracks: Array[AudioStream] = []
@export var shuffle: bool = false
@export var play_on_ready: bool = true

var _index: int = -1


func _ready() -> void:
	finished.connect(play_next)
	if play_on_ready:
		play_next()


func play_next() -> void:
	if tracks.is_empty():
		return
	if shuffle and tracks.size() > 1:
		var next: int = _index
		while next == _index:
			next = randi() % tracks.size()
		_index = next
	else:
		_index = (_index + 1) % tracks.size()
	stream = tracks[_index]
	play()


## Wstrzymanie/wznowienie (np. gdy inna scena ma własną muzykę).
func set_suspended(value: bool) -> void:
	stream_paused = value


func suspend() -> void:
	set_suspended(true)


func resume() -> void:
	set_suspended(false)
