class_name CharacterScreen
extends CanvasLayer
## Ekran postaci (Tab): z lewej podgląd i statystyki (CharacterSidebar), z prawej zakładki
## Plan · Oceny · Zaklęcia (CharacterTexts) · Ekwipunek (InventoryGrid, też klawisz I). Gra stoi na pauzie, kursor widoczny.
## Otwierają go też tablice planu (grupa "character_screen", open_tab).

signal opened
signal closed

enum Tab { PLAN, GRADES, SPELLS, INVENTORY }

const TAB_NAMES: PackedStringArray = ["Plan lekcji", "Oceny", "Zaklęcia", "Ekwipunek"]

@export var toggle_action: StringName = &"character_screen"
## Otwiera od razu ekwipunek (ponownie – zamyka).
@export var inventory_action: StringName = &"inventory"
@export var panel_size: Vector2 = Vector2(1000, 600)
@export var bg_color: Color = Color(0.09, 0.07, 0.06, 0.95)
@export var border_color: Color = Color(0.78, 0.62, 0.36)
@export var spells_dir: String = "res://data/spells"

var tabs: TabContainer
var sidebar: CharacterSidebar
var inventory_grid: InventoryGrid

var _pages: Array[RichTextLabel] = []
var _mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _opened_paused: bool = false


func _ready() -> void:
	add_to_group(&"character_screen")
	process_mode = Node.PROCESS_MODE_ALWAYS
	CharacterScreenLayout.build(self)
	visible = false


func is_open() -> bool:
	return visible


func open_tab(tab: int = Tab.PLAN) -> void:
	if visible:
		tabs.current_tab = tab
		return
	if get_tree().paused:  # inna nakładka (warzenie, podsumowanie dnia) ma pierwszeństwo
		return
	refresh()
	tabs.current_tab = tab
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	visible = true
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open_tab(tabs.current_tab)


func refresh() -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null:
		return
	sidebar.refresh(state)
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	var inv: Node = get_node_or_null(^"/root/Inventory")
	var potions: Array[Dictionary] = []
	if inv:
		potions.assign(inv.potions)
	_pages[Tab.PLAN].text = CharacterTexts.timetable(state.rules.timetable, state.cycle)
	_pages[Tab.GRADES].text = CharacterTexts.grades(state.grades, state.rules)
	_pages[Tab.SPELLS].text = CharacterTexts.spells(SpellBook.from_dir(spells_dir),
		func(id: StringName) -> bool: return known == null or known.knows(id))
	inventory_grid.refresh(potions)


func add_page(page: RichTextLabel) -> void:
	_pages.append(page)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(toggle_action):
		toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(inventory_action):
		if visible and tabs.current_tab == Tab.INVENTORY:
			close()
		else:
			open_tab(Tab.INVENTORY)
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
