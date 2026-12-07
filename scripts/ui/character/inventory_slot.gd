class_name InventorySlot
extends PanelContainer
## Pole siatki ekwipunku: ikonka, liczba sztuk w rogu; po najechaniu dymek z nazwą
## (i listą jakości mikstur). Puste pole = tylko ramka.

@export var slot_size: float = 84.0

var item_name: String = ""
var qualities: PackedFloat32Array = []

var _icon: TextureRect
var _count: Label
var _normal: StyleBoxFlat
var _hover: StyleBoxFlat


func _init() -> void:
	custom_minimum_size = Vector2(slot_size, slot_size)
	_normal = _box(Color(0.1, 0.08, 0.07), Color(0.45, 0.36, 0.24))
	_hover = _box(Color(0.18, 0.14, 0.1), Color(1.0, 0.82, 0.5))
	add_theme_stylebox_override(&"panel", _normal)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_count = Label.new()
	_count.size_flags_horizontal = Control.SIZE_SHRINK_END
	_count.size_flags_vertical = Control.SIZE_SHRINK_END
	_count.add_theme_font_size_override(&"font_size", 17)
	_count.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.85))
	_count.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.02))
	_count.add_theme_constant_override(&"outline_size", 6)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	mouse_entered.connect(func() -> void: add_theme_stylebox_override(&"panel", _hover if item_name != "" else _normal))
	mouse_exited.connect(func() -> void: add_theme_stylebox_override(&"panel", _normal))


## Ustawia zawartość; pusta nazwa = puste pole.
func set_item(p_name: String, icon: Texture2D, count: int, p_qualities: PackedFloat32Array = []) -> void:
	item_name = p_name
	qualities = p_qualities
	_icon.texture = icon
	_count.text = str(count) if count > 1 else ""
	tooltip_text = tooltip() if p_name != "" else ""


## Tekst dymka: nazwa i (dla mikstur) jakości od najlepszej.
func tooltip() -> String:
	var lines: PackedStringArray = [item_name]
	if not qualities.is_empty():
		lines.append("Jakości:")
		for q in qualities:
			lines.append("  • " + PotionGrade.describe(q))
	return "\n".join(lines)


func _make_custom_tooltip(for_text: String) -> Object:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _box(Color(0.08, 0.06, 0.05, 0.97), Color(0.78, 0.62, 0.36), 10))
	var label: Label = Label.new()
	label.text = for_text
	label.add_theme_font_size_override(&"font_size", 16)
	label.add_theme_color_override(&"font_color", Color(0.95, 0.9, 0.82))
	panel.add_child(label)
	return panel


static func _box(bg: Color, border: Color, margin: float = 6.0) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(margin)
	return s
