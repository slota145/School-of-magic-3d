class_name LessonSeat
extends Marker3D
## Miejsce w ławce: [E] sadza gracza (PlayerSeating, grupa "player_seating").
## Znacznik stoi na podłodze, +Z = kierunek patrzenia siedzącego.

signal sat_down(seating: PlayerSeating)
signal stood_up

@export var zone: InteractionZone
@export var prompt: String = "[E] Usiądź"

var _seating: PlayerSeating


func _ready() -> void:
	zone.set_prompt(prompt)
	zone.interacted.connect(_on_interacted)


func is_taken() -> bool:
	return _seating != null


func _on_interacted() -> void:
	if _seating:
		return
	var seating: PlayerSeating = get_tree().get_first_node_in_group(&"player_seating") as PlayerSeating
	if seating == null or seating.is_seated():
		return
	_seating = seating
	seating.stood_up.connect(_on_stood_up, CONNECT_ONE_SHOT)
	seating.sit(self)
	zone.set_prompt("")
	sat_down.emit(seating)


func _on_stood_up() -> void:
	_seating = null
	zone.set_prompt(prompt)
	stood_up.emit()
