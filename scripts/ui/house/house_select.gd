class_name HouseSelect
extends CanvasLayer
## Ekran wyboru domu na start nowej gry (gdy dom nie jest wybrany): 4 karty domów
## i podgląd postaci w szacie domu. Pauzuje grę do wyboru. (Kiedyś: ceremonia w wielkiej sali.)

signal house_confirmed(house: HouseData)

## Otwórz automatycznie, gdy GameState nie ma domu (testy wyłączają).
@export var open_on_start: bool = true
@export var accent: Color = Color(1.0, 0.86, 0.55)

var cards: Array[HouseCard] = []
var preview: CharacterPreview
var confirm_button: Button
var choice: HouseData
## Postać: &"boy" / &"girl" (przyciski pod podglądem).
var body: StringName = &"boy"
var body_buttons: Dictionary = {}  # StringName -> Button

var _mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	HouseSelectLayout.build(self)
	visible = false
	var state: Node = get_node_or_null(^"/root/GameState")
	if open_on_start and state and state.house() == null:
		open.call_deferred()


func open() -> void:
	if visible:
		return
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	visible = true
	pick(cards[0].house if choice == null else choice)


## Zaznacza dom (podgląd + przycisk), jeszcze bez zatwierdzenia.
func pick(house: HouseData) -> void:
	choice = house
	for c in cards:
		c.selected = c.house == house
	_show(house)
	confirm_button.text = "Dołącz do domu %s" % house.display_name


func confirm() -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if choice == null or state == null or not state.choose_house(choice.id, body):
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode
	house_confirmed.emit(choice)


## Wybór postaci (chłopak / dziewczyna) – od razu w podglądzie.
func pick_body(value: StringName) -> void:
	body = value
	for b in body_buttons:
		(body_buttons[b] as Button).button_pressed = b == value
	if choice:
		_show(choice)


func _show(house: HouseData) -> void:
	if preview and preview.outfit:
		preview.outfit.show_house.call_deferred(house, body)


func _on_hovered(house: HouseData) -> void:
	_show(house)


func _on_card_exited() -> void:
	if choice:
		_show(choice)
