class_name DaySummary
extends RefCounted
## Podsumowanie dnia: zmiany od porannego zrzutu stanu (GameState.day_start) – oceny,
## punkty domu gracza, popularność, nowe zaklęcia.

var day: int = 1
var grades: Array[Dictionary] = []
var house_points: int = 0
var house_points_delta: int = 0
var popularity: int = 0
var popularity_delta: int = 0
var new_spells: Array[StringName] = []


## Zrzut stanu na początek dnia (zapisywany razem z grą).
static func snapshot(state: Node) -> Dictionary:
	var known: Node = state.get_node_or_null(^"/root/KnownSpells")
	return {
		"popularity": state.popularity,
		"house_points": state.house_points.get(state.house_id, 0),
		"spells": PackedStringArray(known.all_ids()) if known else PackedStringArray(),
	}


static func build(state: Node) -> DaySummary:
	var s: DaySummary = DaySummary.new()
	var start: Dictionary = state.day_start
	s.day = state.cycle.day
	s.grades = state.grades_of_day(s.day)
	s.house_points = state.house_points.get(state.house_id, 0)
	s.house_points_delta = s.house_points - int(start.get("house_points", s.house_points))
	s.popularity = state.popularity
	s.popularity_delta = s.popularity - int(start.get("popularity", s.popularity))
	var before: PackedStringArray = start.get("spells", PackedStringArray())
	var known: Node = state.get_node_or_null(^"/root/KnownSpells")
	if known:
		for id in known.all_ids():
			if not String(id) in before:
				s.new_spells.append(id)
	return s
