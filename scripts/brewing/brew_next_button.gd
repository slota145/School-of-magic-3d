class_name BrewNextButton
extends Button
## Przycisk po skończonym warzeniu: zaczyna kolejne bez wychodzenia ze stanowiska.

signal next_requested

@export var finished_text: String = "Warz kolejną"
@export var ruined_text: String = "Warz od nowa"


func _ready() -> void:
	hide()
	pressed.connect(func() -> void:
		hide()
		next_requested.emit())


func on_brew_finished(_recipe: PotionRecipe, _quality: float) -> void:
	text = finished_text
	show()


func on_brew_ruined(_reason: String) -> void:
	text = ruined_text
	show()
