class_name HouseOutfit
extends Node
## Ubiera model ucznia w strój domu gracza (HouseData.robe_texture) i zmienia go po wyborze domu.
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


func show_house(house: HouseData) -> void:
	if house and house.robe_texture:
		Outfit.apply(target if target else get_parent(), house.robe_texture, texture_match)
