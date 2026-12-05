class_name PauseMenu
extends CanvasLayer
## Menu pauzy (Esc): wznów, ustawienia, wyjście z gry. Działa przy zatrzymanym drzewie.

signal pause_toggled(paused: bool)

@export var pause_action: StringName = &"pause"

@onready var _main_panel: Control = %MainPanel
@onready var _settings: SettingsMenu = %SettingsMenu
@onready var _resume_button: Button = %ResumeButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume_button.pressed.connect(resume)
	%SettingsButton.pressed.connect(_open_settings)
	%QuitButton.pressed.connect(func() -> void: get_tree().quit())
	_settings.closed.connect(_close_settings)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(pause_action):
		return
	get_viewport().set_input_as_handled()
	if not visible:
		pause()
	elif _settings.visible:
		_close_settings()
	else:
		resume()


func pause() -> void:
	get_tree().paused = true
	visible = true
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


func _close_settings() -> void:
	_settings.visible = false
	_main_panel.visible = true
	_resume_button.grab_focus()
