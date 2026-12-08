class_name HouseOutfit
extends Node
## Ubiera model ucznia w strój domu gracza i zmienia go po wyborze domu: postać domu z AI
## (HouseData.body_boy / body_girl, StudentModel.set_body), a bez niej tekstura HouseData.robe_texture.
## `follow_player` = false: strój tylko przez `show_house()` (np. podgląd na ekranie wyboru).

@export var target: Node
@export var follow_player: bool = true
## Fragment ścieżki tekstury stroju ucznia (oryginał i warianty).
@export var texture_match: String = "/student/"


func _ready() -> void:
	if not follow_player:
		return
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null:
		return
	state.house_chosen.connect(show_house)
	if state.house():
		show_house.call_deferred(state.house())  # po ToonMaterialApplier


## `body`: &"boy" / &"girl"; puste = postać gracza z GameState.
func show_house(house: HouseData, body: StringName = &"") -> void:
	if house == null:
		return
	var model: Node = target if target else get_parent()
	if body == &"":
		var state: Node = get_node_or_null(^"/root/GameState")
		body = state.body_type if state else &"boy"
	if model is StudentModel and house.body(body):
		(model as StudentModel).set_body(house.body(body))
	elif house.robe_texture:
		Outfit.apply(model, house.robe_texture, texture_match)
