class_name CharacterSidebar
extends VBoxContainer
## Lewa kolumna ekranu postaci: podgląd 3D, dom (herb), popularność z opisem, punkty domu, dzień.

@export var preview_height: float = 330.0
@export var accent: Color = Color(1.0, 0.86, 0.55)

var _house: Label
var _emblem: TextureRect
var _popularity: Label
var _bar: ProgressBar
var _points: Label
var _day: Label


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	var preview: CharacterPreview = CharacterPreview.new()
	preview.custom_minimum_size = Vector2(0, preview_height)
	add_child(preview)
	var row: HBoxContainer = HBoxContainer.new()
	_emblem = TextureRect.new()
	_emblem.custom_minimum_size = Vector2(40, 40)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_emblem)
	_house = _label(20, accent)
	row.add_child(_house)
	add_child(row)
	_points = _label(16)
	add_child(_points)
	_popularity = _label(16)
	add_child(_popularity)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 10)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.05, 0.04)
	bg.set_corner_radius_all(4)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = accent.darkened(0.15)
	fill.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override(&"background", bg)
	_bar.add_theme_stylebox_override(&"fill", fill)
	add_child(_bar)
	_day = _label(15, Color(0.75, 0.7, 0.62))
	add_child(_day)


func refresh(state: Node) -> void:
	var rules: GameRules = state.rules
	var house: HouseData = state.house()
	_emblem.texture = house.emblem if house else null
	_house.text = "Dom %s" % house.display_name if house else "Dom: jeszcze nie wybrany"
	_points.text = "Punkty domu: %d" % state.house_points.get(state.house_id, 0) if house else ""
	_popularity.text = "Popularność: %d · %s" % [state.popularity, rules.popularity_name(state.popularity)]
	_bar.min_value = rules.popularity_min
	_bar.max_value = rules.popularity_max
	_bar.value = state.popularity
	_day.text = "Dzień %d · %s" % [state.cycle.day, state.cycle.phase_name()]


func _label(size: int, color: Color = Color(0.93, 0.88, 0.8)) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l
