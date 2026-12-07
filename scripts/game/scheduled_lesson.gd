class_name ScheduledLesson
extends Resource
## Pozycja planu lekcji: przedmiot, temat i sala. id łączy ją ze sceną lekcji (LessonDayLink.lesson_id).

@export var id: StringName
@export var subject: String = ""
@export var title: String = ""
@export var room: String = ""


## „Zaklęcia – Płomień”.
func label() -> String:
	return "%s – %s" % [subject, title] if title != "" else subject
