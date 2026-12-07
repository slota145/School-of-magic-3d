class_name CharacterTexts
extends RefCounted
## Treści zakładek ekranu postaci (BBCode) – czyste funkcje, bez UI.

const ARROWS: Dictionary = {"N": "↑", "NE": "↗", "E": "→", "SE": "↘", "S": "↓", "SW": "↙", "W": "←", "NW": "↖"}
const GRADE_COLORS: PackedStringArray = ["#ffd770", "#9fe08a", "#e8d9b0", "#ef8a78"]
const TODAY: String = "#ffd770"
const DIM: String = "#a89a86"


static func timetable(tt: Timetable, cycle: DayCycle) -> String:
	if tt == null:
		return ""
	var today: int = tt.day_index(cycle.day)
	var out: String = ""
	for i in tt.days.size():
		var d: TimetableDay = tt.days[i]
		var head: String = "[b]%s[/b]" % d.name
		if i == today:
			head = "[color=%s]%s · dziś (dzień %d)[/color]" % [TODAY, head, cycle.day]
		out += head + "\n"
		for slot in d.lessons.size():
			var l: ScheduledLesson = d.lessons[slot]
			out += "    %d. %s [color=%s]· %s[/color]%s\n" % [slot + 1, l.label(), DIM, l.room, _mark(i == today, slot, cycle)]
		out += "\n"
	return out


static func grades(records: Array[Dictionary], rules: GameRules) -> String:
	if records.is_empty():
		return "[color=%s]Jeszcze brak ocen – zaliczaj lekcje z planu.[/color]" % DIM
	var sum: float = 0.0
	for r in records:
		sum += r.score
	var avg: float = sum / records.size()
	var out: String = "Średnia: %s · ocen: %d\n\n" % [_grade(avg, rules), records.size()]
	var day: int = -1
	for k in records.size():
		var r: Dictionary = records[records.size() - 1 - k]  # najnowsze na górze
		if r.day != day:
			day = r.day
			out += "[b]Dzień %d[/b]\n" % day
		var l: ScheduledLesson = rules.timetable.find(StringName(r.lesson)) if rules.timetable else null
		out += "    %s: %s\n" % [l.label() if l else String(r.lesson), _grade(r.score, rules)]
	return out


static func spells(book: SpellBook, known: Callable) -> String:
	var out: String = ""
	var hidden: int = 0
	for s in book.all():
		if not known.call(s.id):
			hidden += 1
			continue
		var gesture: PackedStringArray = []
		for d in s.sequence:
			gesture.append(ARROWS.get(d, d))
		var power: String = "   [color=%s]moc %d[/color]" % [DIM, roundi(s.base_power)] if s.base_power > 0.0 else ""
		out += "[b]%s[/b]   [color=%s][font_size=24]%s[/font_size][/color]%s\n" % [s.display_name, TODAY, " ".join(gesture), power]
		if s.description != "":
			out += "[i][color=%s]%s[/color][/i]\n" % [DIM, s.description]
		out += "\n"
	if hidden > 0:
		out += "[color=%s]Do odkrycia: %d %s – lekcje i księgi.[/color]" % [DIM, hidden, _spells_word(hidden)]
	return out


static func potions(items: Array[Dictionary]) -> String:
	if items.is_empty():
		return "[color=%s]Pusto – uwarz coś w sali eliksirów.[/color]" % DIM
	var groups: Dictionary = {}  # name -> [count, best]
	for p in items:
		var g: Array = groups.get(p.name, [0, 0.0])
		groups[p.name] = [g[0] + 1, maxf(g[1], p.quality)]
	var out: String = ""
	for n in groups:
		out += "[b]%s[/b] ×%d   [color=%s]najlepsza: %s[/color]\n" % [n, groups[n][0], DIM, PotionGrade.describe(groups[n][1])]
	return out


static func _spells_word(n: int) -> String:
	if n == 1:
		return "zaklęcie"
	return "zaklęcia" if n % 10 in [2, 3, 4] and not n % 100 in [12, 13, 14] else "zaklęć"


static func _grade(score: float, rules: GameRules) -> String:
	var i: int = rules.grade_index(score)
	return "[color=%s]%s[/color] (%d%%)" % [GRADE_COLORS[clampi(i, 0, GRADE_COLORS.size() - 1)], rules.grade_name(score), roundi(score * 100.0)]


static func _mark(is_today: bool, slot: int, cycle: DayCycle) -> String:
	if not is_today:
		return ""
	var cur: int = cycle.current_slot()
	if cur < 0 or slot < cur:
		return "  [color=#9fe08a]✓[/color]"
	if slot == cur and cycle.is_in_lesson():
		return "  [color=%s]◀ teraz[/color]" % TODAY
	return "  [color=%s]← następna[/color]" % TODAY if slot == cur else ""
