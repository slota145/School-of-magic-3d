class_name CharacterScreenLayout
extends RefCounted
## Buduje drzewo kontrolek ekranu postaci (tło, ramka, nagłówek, kolumny, zakładki).


static func build(screen: CharacterScreen) -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _box(screen.bg_color, screen.border_color, 3, 26))
	panel.custom_minimum_size = screen.panel_size
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	screen.add_child(panel)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 12)
	panel.add_child(root)
	var title: Label = Label.new()
	title.text = "Karta ucznia"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 28)
	title.add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.55))
	title.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.02))
	title.add_theme_constant_override(&"outline_size", 6)
	root.add_child(title)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 22)
	root.add_child(cols)
	var left: PanelContainer = PanelContainer.new()
	left.add_theme_stylebox_override(&"panel", _box(Color(0.14, 0.11, 0.09), screen.border_color.darkened(0.35), 1, 12))
	left.custom_minimum_size = Vector2(300, 0)
	cols.add_child(left)
	screen.sidebar = CharacterSidebar.new()
	left.add_child(screen.sidebar)
	screen.tabs = TabContainer.new()
	screen.tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.tabs.add_theme_stylebox_override(&"panel", _box(Color(0.13, 0.1, 0.08), screen.border_color.darkened(0.35), 1, 16))
	screen.tabs.add_theme_font_size_override(&"font_size", 17)
	cols.add_child(screen.tabs)
	for i in CharacterScreen.TAB_NAMES.size():
		var n: String = CharacterScreen.TAB_NAMES[i]
		if i == CharacterScreen.Tab.INVENTORY:
			var box: CenterContainer = CenterContainer.new()
			box.name = n
			box.use_top_left = false
			screen.inventory_grid = InventoryGrid.new()
			box.add_child(screen.inventory_grid)
			screen.tabs.add_child(box)
			continue
		var page: RichTextLabel = RichTextLabel.new()
		page.name = n
		page.bbcode_enabled = true
		page.add_theme_font_size_override(&"normal_font_size", 18)
		page.add_theme_font_size_override(&"bold_font_size", 19)
		page.add_theme_font_size_override(&"italics_font_size", 16)
		page.add_theme_color_override(&"default_color", Color(0.93, 0.88, 0.8))
		screen.tabs.add_child(page)
		screen.add_page(page)
	var hint: Label = Label.new()
	hint.text = "Tab – karta · I – ekwipunek · Esc – zamknij   ·   przeciągnij postać, by ją obrócić"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override(&"font_size", 14)
	hint.add_theme_color_override(&"font_color", Color(0.66, 0.6, 0.52))
	root.add_child(hint)


static func _box(bg: Color, border: Color, width: int, margin: float) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(margin)
	return s
