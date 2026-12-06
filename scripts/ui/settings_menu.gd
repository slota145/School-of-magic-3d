class_name SettingsMenu
extends Control
## Ustawienia gry (pełny ekran / okno, VSync). Wartości trzyma i zapisuje autoload GameSettings.

signal closed

@onready var _fullscreen: CheckButton = %FullscreenCheck
@onready var _vsync: CheckButton = %VsyncCheck


func _ready() -> void:
	%BackButton.pressed.connect(func() -> void: closed.emit())
	_fullscreen.toggled.connect(GameSettings.set_fullscreen)
	_vsync.toggled.connect(GameSettings.set_vsync)
	GameSettings.settings_changed.connect(_sync)
	visibility_changed.connect(_on_visibility_changed)
	_sync()


func _on_visibility_changed() -> void:
	if visible:
		_sync()
		_fullscreen.grab_focus()


func _sync() -> void:
	_fullscreen.set_pressed_no_signal(GameSettings.fullscreen)
	_vsync.set_pressed_no_signal(GameSettings.vsync)
