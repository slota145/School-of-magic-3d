class_name PauseMenu
extends CanvasLayer
## Menu pauzy (Esc): zatrzymuje grę, uwalnia kursor. Zakładki: zaklęcia, dźwięk.

signal menu_toggled(open: bool)

@export var toggle_action: StringName = &"ui_cancel"
@export var tabs: TabContainer
@export var resume_button: Button
@export var tab_titles: PackedStringArray = ["Zaklęcia", "Dźwięk"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if tabs:
		for i in mini(tab_titles.size(), tabs.get_tab_count()):
			tabs.set_tab_title(i, tab_titles[i])
	if resume_button:
		resume_button.pressed.connect(close)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(toggle_action):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_toggled.emit(true)


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_toggled.emit(false)
