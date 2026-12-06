class_name PauseMenu
extends CanvasLayer
## Menu pauzy (Esc): wznów, zaklęcia, ustawienia, wyjście z gry. Działa przy zatrzymanym drzewie.

signal pause_toggled(paused: bool)

@export var pause_action: StringName = &"pause"

@onready var _main_panel: Control = %MainPanel
@onready var _settings: SettingsMenu = %SettingsMenu
@onready var _spells: Control = %SpellsPanel
@onready var _resume_button: Button = %ResumeButton
@onready var _potions_label: Label = %PotionsLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume_button.pressed.connect(resume)
	%SettingsButton.pressed.connect(_open_settings)
	%SpellsButton.pressed.connect(_open_spells)
	%SpellsBackButton.pressed.connect(_close_settings)
	%QuitButton.pressed.connect(func() -> void: get_tree().quit())
	_settings.closed.connect(_close_settings)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(pause_action):
		return
	get_viewport().set_input_as_handled()
	if not visible:
		pause()
	elif _settings.visible or _spells.visible:
		_close_settings()
	else:
		resume()


func pause() -> void:
	get_tree().paused = true
	visible = true
	_update_potions()
	_close_settings()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_toggled.emit(true)


func resume() -> void:
	get_tree().paused = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pause_toggled.emit(false)


func _open_settings() -> void:
	_main_panel.visible = false
	_settings.visible = true


func _open_spells() -> void:
	_main_panel.visible = false
	_spells.visible = true
	%SpellsBackButton.grab_focus()


## Zamyka podpanele (ustawienia, zaklęcia) i wraca do głównego.
func _close_settings() -> void:
	_settings.visible = false
	_spells.visible = false
	_main_panel.visible = true
	_resume_button.grab_focus()


## Mikstury z ekwipunku (autoload Inventory, jeśli jest).
func _update_potions() -> void:
	var inventory: Node = get_node_or_null(^"/root/Inventory")
	var lines: PackedStringArray = inventory.describe() if inventory else PackedStringArray()
	_potions_label.text = "Mikstury:\n" + "\n".join(lines) if lines.size() > 0 else "Mikstury: brak"
	_potions_label.visible = inventory != null
