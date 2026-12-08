extends Node
## Stan rozgrywki (autoload GameState): dzień i pora (DayCycle), dom gracza, punkty domów,
## popularność, oceny z lekcji. Zapis po każdej zmianie w user://save_game.cfg.

signal phase_changed(phase: DayCycle.Phase)
signal day_started(day: int)
signal house_chosen(house: HouseData)
signal house_points_changed(house_id: StringName, total: int, delta: int)
signal popularity_changed(value: int, delta: int)
signal grade_recorded(record: Dictionary)

const DEFAULT_SAVE_PATH: String = "user://save_game.cfg"
const SAVE_VERSION: int = 1
const RULES_PATH: String = "res://data/game/game_rules.tres"

## Plik zapisu (testy mogą podmienić).
var save_path: String = DEFAULT_SAVE_PATH
## Wyłącza zapis/odczyt pliku (testy).
var persistent: bool = true
var rules: GameRules
var cycle: DayCycle
## Id domu gracza; puste = jeszcze nie wybrany.
var house_id: StringName = &""
## Postać gracza: &"boy" / &"girl" (HouseData.body).
var body_type: StringName = &"boy"
var house_points: Dictionary = {}  # StringName -> int
var popularity: int = 0
## Oceny: {"day": int, "lesson": StringName, "score": float 0..1}.
var grades: Array[Dictionary] = []
## Zrzut stanu z rana (DaySummary.snapshot) – do podsumowania dnia.
var day_start: Dictionary = {}


func _ready() -> void:
	rules = load(RULES_PATH) as GameRules
	_reset()
	if persistent:
		_load()


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Nowa gra: czysty stan, zaklęcia startowe; nadpisuje zapis.
func new_game() -> void:
	_reset()
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	if known:
		known.reset(true)
	day_start = DaySummary.snapshot(self)
	save()
	day_started.emit(cycle.day)


func house() -> HouseData:
	return rules.find_house(house_id)


func choose_house(id: StringName, body: StringName = &"") -> bool:
	var h: HouseData = rules.find_house(id)
	if h == null:
		return false
	house_id = id
	if body != &"":
		body_type = body
	house_chosen.emit(h)
	save()
	return true


func add_house_points(id: StringName, delta: int) -> void:
	if not house_points.has(id) or delta == 0:
		return
	house_points[id] += delta
	house_points_changed.emit(id, house_points[id], delta)
	save()


func add_popularity(delta: int) -> void:
	var value: int = clampi(popularity + delta, rules.popularity_min, rules.popularity_max)
	if value == popularity:
		return
	var real: int = value - popularity
	popularity = value
	popularity_changed.emit(popularity, real)
	save()


## Zapis oceny i nagrody za nią (GameRules.grade_house_points / grade_popularity).
func record_grade(lesson_id: StringName, score: float) -> Dictionary:
	var record: Dictionary = {"day": cycle.day, "lesson": lesson_id, "score": clampf(score, 0.0, 1.0)}
	grades.append(record)
	grade_recorded.emit(record)
	var i: int = rules.grade_index(record.score)
	if house_id != &"" and i >= 0 and i < rules.grade_house_points.size():
		add_house_points(house_id, rules.grade_house_points[i])
	if i >= 0 and i < rules.grade_popularity.size() and rules.grade_popularity[i] != 0:
		add_popularity(rules.grade_popularity[i])
	save()
	return record


func grades_of_day(day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(grades.filter(func(r: Dictionary) -> bool: return r.day == day))
	return out


## Lekcja z planu na obecną porę (czekająca albo trwająca); null = po lekcjach.
func scheduled_lesson() -> ScheduledLesson:
	return rules.timetable.lesson_at(cycle.day, cycle.current_slot()) if rules.timetable else null


## Przejścia dnia – zapisują stan (sen = koniec dnia, też zapis).
## lesson_id: lekcja musi być tą z planu (pusty = bez sprawdzania).
func start_lesson(lesson_id: StringName = &"") -> bool:
	if lesson_id != &"":
		var due: ScheduledLesson = scheduled_lesson()
		if due == null or due.id != lesson_id:
			return false
	return cycle.start_lesson()


func finish_lesson(completed: bool = true) -> void:
	cycle.finish_lesson(completed)


func sleep() -> bool:
	return cycle.sleep()


func save() -> void:
	if not persistent:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("meta", "version", SAVE_VERSION)
	cfg.set_value("time", "cycle", cycle.to_dict())
	cfg.set_value("time", "day_start", day_start)
	cfg.set_value("player", "house", String(house_id))
	cfg.set_value("player", "body", String(body_type))
	cfg.set_value("player", "popularity", popularity)
	cfg.set_value("school", "house_points", house_points)
	cfg.set_value("school", "grades", grades)
	cfg.save(save_path)


func _reset() -> void:
	cycle = DayCycle.new()
	cycle.phase_changed.connect(_on_phase_changed)
	cycle.day_started.connect(_on_day_started)
	house_id = &""
	body_type = &"boy"
	popularity = rules.start_popularity
	house_points.clear()
	for h in rules.houses:
		house_points[h.id] = 0
	grades.clear()
	day_start = DaySummary.snapshot(self)


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	cycle.from_dict(cfg.get_value("time", "cycle", {}))
	day_start = cfg.get_value("time", "day_start", day_start)
	var h: StringName = StringName(cfg.get_value("player", "house", ""))
	house_id = h if rules.find_house(h) else &""
	body_type = StringName(cfg.get_value("player", "body", "boy"))
	popularity = clampi(cfg.get_value("player", "popularity", popularity), rules.popularity_min, rules.popularity_max)
	var points: Dictionary = cfg.get_value("school", "house_points", {})
	for id in house_points:
		house_points[id] = int(points.get(id, 0))
	for r in cfg.get_value("school", "grades", []):
		grades.append(r)


func _on_day_started(day: int) -> void:
	day_start = DaySummary.snapshot(self)
	save()
	day_started.emit(day)


func _on_phase_changed(phase: DayCycle.Phase) -> void:
	save()
	phase_changed.emit(phase)
