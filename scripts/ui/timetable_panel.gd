class_name TimetablePanel
extends CanvasLayer
## Plan lekcji tygodnia (GameState.rules.timetable): Tab otwiera/zamyka, Esc zamyka.
## Dziś wyróżnione, zaliczone lekcje z ✓, trwająca z ◀. Otwierają go też tablice (grupa "timetable_panel").

@export var toggle_action: StringName = &"timetable"
@export var today_color: Color = Color(1.0, 0.85, 0.45)

var _text: RichTextLabel


func _ready() -> void:
	add_to_group(&"timetable_panel")
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.9)
	style.border_color = Color(0.75, 0.6, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override(&"panel", style)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.add_theme_font_size_override(&"normal_font_size", 19)
	_text.add_theme_font_size_override(&"bold_font_size", 21)
	panel.add_child(_text)
	add_child(panel)
	visible = false


func open() -> void:
	_text.text = build_text()
	visible = true


func close() -> void:
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(toggle_action):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


## Treść planu (BBCode); pusta bez GameState lub planu.
func build_text() -> String:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null or state.rules.timetable == null:
		return ""
	var tt: Timetable = state.rules.timetable
	var cycle: DayCycle = state.cycle
	var today: int = tt.day_index(cycle.day)
	var out: String = "[center][b]Plan lekcji[/b][/center]\n"
	for i in tt.days.size():
		var d: TimetableDay = tt.days[i]
		var head: String = "[b]%s[/b]" % d.name
		if i == today:
			head = "[color=#%s]%s · dziś (dzień %d)[/color]" % [today_color.to_html(false), head, cycle.day]
		out += "\n" + head + "\n"
		for slot in d.lessons.size():
			var l: ScheduledLesson = d.lessons[slot]
			out += "   %d. %s · %s%s\n" % [slot + 1, l.label(), l.room, _mark(i == today, slot, cycle)]
	return out + "\n[center][i]Tab – zamknij[/i][/center]"


func _mark(is_today: bool, slot: int, cycle: DayCycle) -> String:
	if not is_today:
		return ""
	var cur: int = cycle.current_slot()
	if cur < 0 or slot < cur:
		return "  ✓"
	if slot == cur and cycle.is_in_lesson():
		return "  ◀ teraz"
	return "  ← następna" if slot == cur else ""
