class_name HouseSelectLayout
extends RefCounted
## Buduje kontrolki ekranu wyboru domu: tło, tytuł, podgląd postaci, siatka kart, przycisk.


static func build(screen: HouseSelect) -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.06, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	screen.add_child(margin)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 14)
	margin.add_child(root)
	root.add_child(_title("Wybierz swój dom", 34, screen.accent))
	var sub: Label = _title("Dom to Twoja drużyna na cały rok: oceny i czyny zdobywają dla niego punkty.", 16, Color(0.8, 0.75, 0.68))
	root.add_child(sub)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 24)
	root.add_child(cols)
	screen.preview = CharacterPreview.new()
	screen.preview.follow_player_house = false
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", _box(Color(0.14, 0.11, 0.09), Color(0.55, 0.42, 0.25), 2, 6))
	frame.custom_minimum_size = Vector2(300, 0)
	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 10)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(screen.preview)
	left.add_child(frame)
	left.add_child(_body_row(screen))
	cols.add_child(left)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 16)
	cols.add_child(grid)
	var state: Node = screen.get_node_or_null(^"/root/GameState")
	var houses: Array[HouseData] = state.rules.houses if state else []
	for h in houses:
		var card: HouseCard = HouseCard.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.setup(h)
		card.picked.connect(screen.pick)
		card.hovered.connect(screen._on_hovered)
		card.mouse_exited.connect(screen._on_card_exited)
		grid.add_child(card)
		screen.cards.append(card)
	screen.confirm_button = Button.new()
	screen.confirm_button.custom_minimum_size = Vector2(360, 52)
	screen.confirm_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	screen.confirm_button.add_theme_font_size_override(&"font_size", 22)
	screen.confirm_button.pressed.connect(screen.confirm)
	screen.confirm_button.add_theme_stylebox_override(&"normal", _box(Color(0.3, 0.2, 0.1), screen.accent.darkened(0.2), 2, 10))
	screen.confirm_button.add_theme_stylebox_override(&"hover", _box(Color(0.42, 0.29, 0.14), screen.accent, 2, 10))
	screen.confirm_button.add_theme_stylebox_override(&"pressed", _box(Color(0.22, 0.15, 0.08), screen.accent, 2, 10))
	screen.confirm_button.add_theme_color_override(&"font_color", screen.accent)
	screen.confirm_button.add_theme_color_override(&"font_hover_color", Color.WHITE)
	root.add_child(screen.confirm_button)


static func _body_row(screen: HouseSelect) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	for item in [[&"boy", "Chłopak"], [&"girl", "Dziewczyna"]]:
		var b: Button = Button.new()
		b.text = item[1]
		b.toggle_mode = true
		b.button_pressed = item[0] == screen.body
		b.custom_minimum_size = Vector2(140, 40)
		b.add_theme_font_size_override(&"font_size", 18)
		b.add_theme_stylebox_override(&"normal", _box(Color(0.14, 0.11, 0.09), Color(0.4, 0.3, 0.18), 2, 8))
		b.add_theme_stylebox_override(&"hover", _box(Color(0.24, 0.17, 0.1), screen.accent.darkened(0.2), 2, 8))
		b.add_theme_stylebox_override(&"pressed", _box(Color(0.32, 0.22, 0.11), screen.accent, 2, 8))
		b.add_theme_color_override(&"font_pressed_color", screen.accent)
		b.pressed.connect(screen.pick_body.bind(item[0]))
		row.add_child(b)
		screen.body_buttons[item[0]] = b
	return row


static func _title(text: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.02))
	l.add_theme_constant_override(&"outline_size", 6)
	return l


static func _box(bg: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(margin)
	return sb
