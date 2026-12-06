class_name VolumeSettings
extends VBoxContainer
## Suwaki głośności dla szyn audio; zmiany zapisywane od razu.

signal volume_changed(bus: String, value: float)

const BUSES: Array[Array] = [["Master", "Ogólna"], ["Music", "Muzyka"], ["SFX", "Efekty"]]


func _ready() -> void:
	AudioSettings.load_and_apply()
	for entry in BUSES:
		add_child(_make_row(entry[0], entry[1]))


func _notification(what: int) -> void:
	# zapis także po zmianie klawiaturą, gdy zakładka/menu się chowa
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		AudioSettings.save()


func _make_row(bus: String, title: String) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = title
	label.custom_minimum_size.x = 120
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = AudioSettings.get_volume(bus)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var percent: Label = Label.new()
	percent.custom_minimum_size.x = 56
	percent.text = "%d%%" % roundi(slider.value * 100.0)
	slider.value_changed.connect(func(v: float) -> void:
		AudioSettings.set_volume(bus, v)
		percent.text = "%d%%" % roundi(v * 100.0)
		volume_changed.emit(bus, v))
	slider.drag_ended.connect(func(_changed: bool) -> void: AudioSettings.save())
	row.add_child(label)
	row.add_child(slider)
	row.add_child(percent)
	return row
