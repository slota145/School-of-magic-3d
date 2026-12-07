class_name TimetableBoard
extends Node3D
## Tablica ogłoszeń z planem lekcji: [E] otwiera panel planu (grupa "timetable_panel").

@export var zone: InteractionZone


func _ready() -> void:
	zone.interacted.connect(func() -> void: get_tree().call_group(&"timetable_panel", &"open"))
