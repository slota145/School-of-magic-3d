extends Node
## Globalne ustawienia gry: odczyt/zapis w user://settings.cfg i zastosowanie. F11 = pełny ekran.

signal settings_changed

const SAVE_PATH: String = "user://settings.cfg"
const SECTION: String = "video"

var fullscreen: bool = false
var vsync: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		fullscreen = cfg.get_value(SECTION, "fullscreen", fullscreen)
		vsync = cfg.get_value(SECTION, "vsync", vsync)
	_apply()
	AudioSettings.load_and_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_commit()


func set_vsync(value: bool) -> void:
	vsync = value
	_commit()


func _commit() -> void:
	_apply()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(SAVE_PATH)  # zachowaj inne sekcje (np. audio)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	cfg.set_value(SECTION, "vsync", vsync)
	cfg.save(SAVE_PATH)
	settings_changed.emit()


func _apply() -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen \
		else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
