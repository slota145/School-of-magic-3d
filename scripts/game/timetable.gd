class_name Timetable
extends Resource
## Plan lekcji tygodnia; dni gry przechodzą cyklicznie przez `days` (dzień 1 = days[0]).

@export var days: Array[TimetableDay] = []


func day_index(day: int) -> int:
	return posmod(day - 1, days.size()) if not days.is_empty() else -1


func day_of(day: int) -> TimetableDay:
	var i: int = day_index(day)
	return days[i] if i >= 0 else null


func lesson_at(day: int, slot: int) -> ScheduledLesson:
	var d: TimetableDay = day_of(day)
	if d == null or slot < 0 or slot >= d.lessons.size():
		return null
	return d.lessons[slot]


## Pozycja planu o danym id (pierwsze wystąpienie); null = brak.
func find(id: StringName) -> ScheduledLesson:
	for d in days:
		for l in d.lessons:
			if l.id == id:
				return l
	return null
