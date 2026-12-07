class_name GameRules
extends Resource
## Reguły stanu gry do strojenia: domy, popularność, plan lekcji.

@export var houses: Array[HouseData] = []
@export var timetable: Timetable
@export var start_popularity: int = 0
@export var popularity_min: int = -100
@export var popularity_max: int = 100
@export_group("Oceny")
## Nazwy ocen od najwyższej; próg = minimalny wynik (0..1) dla oceny o tym samym indeksie.
@export var grade_names: PackedStringArray = ["Wybitny", "Dobry", "Zadowalający", "Słaby"]
@export var grade_thresholds: PackedFloat32Array = [0.9, 0.7, 0.5, 0.0]


func find_house(id: StringName) -> HouseData:
	for h in houses:
		if h.id == id:
			return h
	return null


func grade_name(score: float) -> String:
	for i in mini(grade_names.size(), grade_thresholds.size()):
		if score >= grade_thresholds[i]:
			return grade_names[i]
	return grade_names[grade_names.size() - 1] if not grade_names.is_empty() else ""
