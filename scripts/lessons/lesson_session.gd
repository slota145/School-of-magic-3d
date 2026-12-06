class_name LessonSession
extends RefCounted
## Logika ćwiczeń na lekcji: liczy poprawne powtórzenia sekwencji zaklęcia (bez wejścia i UI).

signal progress_changed(count: int, needed: int)
signal attempt_failed(directions: PackedStringArray)
signal completed

var sequence: PackedStringArray
var needed: int
var count: int = 0
var mistakes: int = 0


func _init(p_sequence: PackedStringArray, p_needed: int) -> void:
	sequence = p_sequence
	needed = maxi(1, p_needed)


func is_done() -> bool:
	return count >= needed


## Próba gracza (sekwencja kierunków). Zwraca true, gdy poprawna.
func submit(directions: PackedStringArray) -> bool:
	if is_done():
		return false
	if directions != sequence:
		mistakes += 1
		attempt_failed.emit(directions)
		return false
	count += 1
	progress_changed.emit(count, needed)
	if is_done():
		completed.emit()
	return true


## Indeks pierwszej błędnej kreski (do podpowiedzi); -1 = brak błędu na wspólnej długości.
func first_wrong_stroke(directions: PackedStringArray) -> int:
	for i in mini(directions.size(), sequence.size()):
		if directions[i] != sequence[i]:
			return i
	return -1 if directions.size() == sequence.size() else mini(directions.size(), sequence.size())
