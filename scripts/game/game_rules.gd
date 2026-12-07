class_name GameRules
extends Resource
## Reguły stanu gry do strojenia: domy, popularność.

@export var houses: Array[HouseData] = []
@export var start_popularity: int = 0
@export var popularity_min: int = -100
@export var popularity_max: int = 100


func find_house(id: StringName) -> HouseData:
	for h in houses:
		if h.id == id:
			return h
	return null
