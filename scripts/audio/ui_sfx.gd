class_name UiSfx
extends AudioStreamPlayer
## Dźwięki interfejsu: otwarcie/zamknięcie menu, klik, najechanie, zmiana zakładki.

@export var open_sound: AudioStream = preload("res://assets/audio/sfx/menu_open.wav")
@export var close_sound: AudioStream = preload("res://assets/audio/sfx/menu_close.wav")
@export var click_sound: AudioStream = preload("res://assets/audio/sfx/ui_click.wav")
@export var hover_sound: AudioStream = preload("res://assets/audio/sfx/ui_hover.wav")
@export var tab_sound: AudioStream = preload("res://assets/audio/sfx/page_turn.wav")


func on_menu_toggled(open: bool) -> void:
	_play(open_sound if open else close_sound)


func on_click() -> void:
	_play(click_sound)


func on_hover() -> void:
	_play(hover_sound)


func on_tab_changed(_tab: int) -> void:
	_play(tab_sound)


func _play(sound: AudioStream) -> void:
	if sound == null:
		return
	stream = sound
	play()
