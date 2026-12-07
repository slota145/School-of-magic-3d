class_name DayCycle
extends RefCounted
## Dzień szkolny: pory zmieniają się tylko przez zdarzenia (lekcja, sen), bez zegara.
## Rano → lekcja 1 → popołudnie → lekcja 2 → wieczór → (sen) następny dzień rano.

signal phase_changed(phase: Phase)
signal day_started(day: int)

enum Phase { MORNING, LESSON_1, AFTERNOON, LESSON_2, EVENING }

const PHASE_NAMES: Dictionary = {
	Phase.MORNING: "Rano", Phase.LESSON_1: "Pierwsza lekcja", Phase.AFTERNOON: "Popołudnie",
	Phase.LESSON_2: "Druga lekcja", Phase.EVENING: "Wieczór",
}

## Numer dnia od początku gry (1 = pierwszy).
var day: int = 1
var phase: Phase = Phase.MORNING


## Indeks lekcji do rozpoczęcia teraz (0 lub 1); -1 = to nie pora na lekcję.
func next_lesson_slot() -> int:
	match phase:
		Phase.MORNING:
			return 0
		Phase.AFTERNOON:
			return 1
	return -1


## Slot lekcji, której dotyczy pora: oczekiwana albo trwająca (0 lub 1); -1 = wieczór.
func current_slot() -> int:
	match phase:
		Phase.MORNING, Phase.LESSON_1:
			return 0
		Phase.AFTERNOON, Phase.LESSON_2:
			return 1
	return -1


func is_in_lesson() -> bool:
	return phase == Phase.LESSON_1 or phase == Phase.LESSON_2


func start_lesson() -> bool:
	if next_lesson_slot() < 0:
		return false
	_set_phase(Phase.LESSON_1 if phase == Phase.MORNING else Phase.LESSON_2)
	return true


## Lekcja skończona (lub przerwana – wtedy wracamy do pory przed nią).
func finish_lesson(completed: bool = true) -> void:
	if not is_in_lesson():
		return
	if completed:
		_set_phase(Phase.AFTERNOON if phase == Phase.LESSON_1 else Phase.EVENING)
	else:
		_set_phase(Phase.MORNING if phase == Phase.LESSON_1 else Phase.AFTERNOON)


## Spać można dopiero wieczorem (lekcje są obowiązkowe).
func can_sleep() -> bool:
	return phase == Phase.EVENING


func sleep() -> bool:
	if not can_sleep():
		return false
	day += 1
	_set_phase(Phase.MORNING)
	day_started.emit(day)
	return true


func phase_name() -> String:
	return PHASE_NAMES[phase]


func to_dict() -> Dictionary:
	return {"day": day, "phase": int(phase)}


## Odczyt zapisu; trwająca lekcja wraca do pory przed nią (lekcję zaczyna się od nowa).
func from_dict(data: Dictionary) -> void:
	day = maxi(1, int(data.get("day", 1)))
	phase = clampi(int(data.get("phase", 0)), 0, Phase.EVENING) as Phase
	if phase == Phase.LESSON_1:
		phase = Phase.MORNING
	elif phase == Phase.LESSON_2:
		phase = Phase.AFTERNOON


func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(phase)
