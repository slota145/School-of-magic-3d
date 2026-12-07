class_name GameRules
extends Resource
## Reguły stanu gry do strojenia: domy, popularność, plan lekcji.

@export var houses: Array[HouseData] = []
@export var timetable: Timetable
@export var start_popularity: int = 0
@export var popularity_min: int = -100
@export var popularity_max: int = 100
## Opisy poziomów popularności od najniższego; próg = minimalna wartość dla opisu o tym indeksie.
@export var popularity_names: PackedStringArray = ["Wyrzutek", "Nielubiany", "Nieznany", "Znany", "Lubiany", "Gwiazda szkoły"]
@export var popularity_thresholds: PackedInt32Array = [-100, -50, -10, 10, 40, 75]
@export_group("Oceny")
## Nazwy ocen od najwyższej; próg = minimalny wynik (0..1) dla oceny o tym samym indeksie.
@export var grade_names: PackedStringArray = ["Wybitny", "Dobry", "Zadowalający", "Słaby"]
@export var grade_thresholds: PackedFloat32Array = [0.9, 0.7, 0.5, 0.0]
## Nagrody za ocenę (indeks jak grade_names): punkty domu gracza i popularność.
@export var grade_house_points: PackedInt32Array = [10, 5, 2, 0]
@export var grade_popularity: PackedInt32Array = [2, 1, 0, -1]
@export_group("Ocena lekcji zaklęć")
## Wagi składowych (suma 1): poprawność (pomyłki), płynność (prostota kresek), przygotowanie.
@export var weight_accuracy: float = 0.6
@export var weight_fluency: float = 0.25
@export var weight_preparation: float = 0.15
## Prostota kresek mapowana liniowo: poniżej min = 0, od max = pełna płynność.
@export var fluency_min: float = 0.55
@export var fluency_max: float = 0.9


func find_house(id: StringName) -> HouseData:
	for h in houses:
		if h.id == id:
			return h
	return null


func popularity_name(value: int) -> String:
	var out: String = ""
	for i in mini(popularity_names.size(), popularity_thresholds.size()):
		if value >= popularity_thresholds[i]:
			out = popularity_names[i]
	return out


func grade_index(score: float) -> int:
	for i in mini(grade_names.size(), grade_thresholds.size()):
		if score >= grade_thresholds[i]:
			return i
	return grade_names.size() - 1


func grade_name(score: float) -> String:
	var i: int = grade_index(score)
	return grade_names[i] if i >= 0 else ""
