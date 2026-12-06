class_name SpellList
extends VBoxContainer
## Lista znanych zaklęć (KnownSpells) z sekwencją kresek pokazaną strzałkami.

@export_dir var spells_dir: String = "res://data/spells"
@export var arrow_size: float = 36.0
@export var description_color: Color = Color(0.8, 0.8, 0.85)


func _ready() -> void:
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	if known:
		known.learned.connect(func(_id: StringName) -> void: _rebuild())
	_rebuild()


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	var spells: Array[SpellData] = []
	spells.assign(SpellBook.from_dir(spells_dir).all().filter(
		func(s: SpellData) -> bool: return known == null or known.knows(s.id)))
	spells.sort_custom(func(a: SpellData, b: SpellData) -> bool:
		if a.sequence.size() != b.sequence.size():
			return a.sequence.size() < b.sequence.size()
		return a.display_name < b.display_name)
	for spell in spells:
		add_child(_make_row(spell))


func _make_row(spell: SpellData) -> Control:
	var row: VBoxContainer = VBoxContainer.new()
	var header: HBoxContainer = HBoxContainer.new()
	var name_label: Label = Label.new()
	name_label.text = spell.display_name
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", spell.color.lightened(0.3))
	name_label.custom_minimum_size.x = 160
	header.add_child(name_label)
	for d in spell.sequence:
		var arrow: DirectionArrow = DirectionArrow.new()
		arrow.direction = d
		arrow.color = spell.color.lightened(0.2)
		arrow.custom_minimum_size = Vector2(arrow_size, arrow_size)
		arrow.tooltip_text = d
		header.add_child(arrow)
	row.add_child(header)
	if not spell.description.is_empty():
		var desc: Label = Label.new()
		desc.text = spell.description
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_color_override("font_color", description_color)
		row.add_child(desc)
	row.add_child(HSeparator.new())
	return row
