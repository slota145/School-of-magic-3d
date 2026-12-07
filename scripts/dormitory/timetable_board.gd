class_name TimetableBoard
extends Node3D
## Tablica ogłoszeń z planem lekcji: [E] otwiera ekran postaci na zakładce planu (grupa "character_screen").

@export var zone: InteractionZone


func _ready() -> void:
	zone.interacted.connect(func() -> void: get_tree().call_group(&"character_screen", &"open_tab", 0))
