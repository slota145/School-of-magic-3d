class_name TimetableDay
extends Resource
## Jeden dzień tygodnia w planie: nazwa i lekcje w kolejności (slot 0 = pierwsza lekcja).

@export var name: String = ""
@export var lessons: Array[ScheduledLesson] = []
