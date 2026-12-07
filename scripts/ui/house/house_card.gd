class_name HouseCard
extends PanelContainer
## Karta domu na ekranie wyboru: herb, nazwa, cecha, opis. Klik = wybór, najechanie = podgląd.

signal picked(house: HouseData)
signal hovered(house: HouseData)

@export var bg_color: Color = Color(0.13, 0.1, 0.08, 0.95)
@export var emblem_size: float = 150.0

var house: HouseData
var selected: bool = false:
	set(v):
		selected = v
		_restyle()

var _hover: bool = false


func setup(h: HouseData) -> void:
	house = h
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(300, 200)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var emblem: TextureRect = TextureRect.new()
	emblem.texture = h.emblem
	emblem.custom_minimum_size = Vector2.ONE * emblem_size
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(emblem)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var c: Color = h.robe_color
	col.add_child(_label(h.display_name, 26, Color.from_hsv(c.h, minf(c.s, 0.6), maxf(c.v, 0.85))))
	col.add_child(_label(h.trait_text, 15, Color(1.0, 0.86, 0.55)))
	var desc: Label = _label(h.description, 15, Color(0.85, 0.8, 0.72))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(170, 0)
	col.add_child(desc)
	mouse_entered.connect(func() -> void:
		_hover = true
		_restyle()
		hovered.emit(house))
	mouse_exited.connect(func() -> void:
		_hover = false
		_restyle())
	_restyle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(house)
		accept_event()


func _restyle() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	var c: Color = house.robe_color if house else Color.GRAY
	sb.bg_color = bg_color.lerp(c, 0.18 if selected else (0.1 if _hover else 0.0))
	sb.border_color = c.lightened(0.2) if selected else (c.darkened(0.1) if _hover else Color(0.45, 0.36, 0.25))
	sb.set_border_width_all(4 if selected else 2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	add_theme_stylebox_override(&"panel", sb)


func _label(text: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l
