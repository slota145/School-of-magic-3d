class_name BrewingEntry
extends Node3D
## Wejście do warzenia w świecie gry: [E] w strefie otwiera stanowisko jako nakładkę (osobny świat 3D
## w SubViewport), gra stoi na pauzie. Esc zamyka; gotowa mikstura trafia do ekwipunku (Inventory).

## Tuż przed utworzeniem stanowiska (np. lekcja ustawia forced_recipe).
signal opening
signal brewing_opened
signal brewing_closed
signal brewed(recipe: PotionRecipe, quality: float)

@export var zone: InteractionZone
## Ścieżka sceny stanowiska; ładowana przy otwarciu (nie trzymamy jej w pamięci przez całą grę).
@export_file("*.tscn") var station_path: String = "res://scenes/brewing/brewing_station.tscn"
@export var overlay_layer: int = 20

## Jedyny przepis do wyboru przy następnym otwarciu (lekcja); null = przepisy stanowiska.
var forced_recipe: PotionRecipe

var _overlay: CanvasLayer


func _ready() -> void:
	zone.interacted.connect(open)


func is_open() -> bool:
	return _overlay != null


func open() -> void:
	if _overlay:
		return
	opening.emit()
	_overlay = CanvasLayer.new()
	_overlay.layer = overlay_layer
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	var container: SubViewportContainer = SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport: SubViewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.handle_input_locally = true
	var station: BrewingStation = (load(station_path) as PackedScene).instantiate()
	if forced_recipe:
		var only: Array[PotionRecipe] = [forced_recipe]
		station.recipe = forced_recipe
		station.recipes = only
	station.exited.connect(close, CONNECT_DEFERRED)
	station.brew_finished.connect(_on_brew_finished)
	viewport.add_child(station)
	container.add_child(viewport)
	_overlay.add_child(container)
	add_child(_overlay)
	get_tree().paused = true
	brewing_opened.emit()


func close() -> void:
	if _overlay == null:
		return
	_overlay.queue_free()
	_overlay = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	brewing_closed.emit()


func _input(event: InputEvent) -> void:
	if _overlay and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close.call_deferred()


func _on_brew_finished(recipe: PotionRecipe, quality: float) -> void:
	var inventory: Node = get_node_or_null(^"/root/Inventory")
	if inventory:
		inventory.add_potion(recipe, quality)
	brewed.emit(recipe, quality)
