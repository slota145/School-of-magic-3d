class_name NpcSpeech
extends Label3D
## Dymek nad głową NPC: pokazuje tekst na kilka sekund.

@export var duration: float = 4.0

var _timer: SceneTreeTimer


func _ready() -> void:
	visible = false


func say(line: String) -> void:
	text = line
	visible = not line.is_empty()
	_timer = get_tree().create_timer(duration + line.length() * 0.03)
	var t: SceneTreeTimer = _timer
	await t.timeout
	if t == _timer:  # nowszy dymek przedłuża wyświetlanie
		visible = false
