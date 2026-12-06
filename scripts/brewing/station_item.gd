class_name StationItem
extends Area3D
## Przedmiot na stanowisku warzenia, który można chwycić myszą (BrewDragController).
## Tryb przenoszenia: przedmiot podąża za kursorem nad blatem, puszczenie = `release`.
## Tryb narzędzia (`is_tool`): przedmiot zostaje w miejscu i dostaje ruch myszy (`tool_motion`).

var held: bool = false


## Co trafia do ręki po kliknięciu (słoik zwraca nową sztukę); null = nic.
func grab(_item_parent: Node3D) -> StationItem:
	return self


func is_tool() -> bool:
	return false


func set_held(value: bool) -> void:
	held = value


## Puszczenie po przenoszeniu. `landing` = {"point": Vector3, "zone": DropZone lub null}.
func release(landing: Dictionary) -> void:
	if landing.zone:
		(landing.zone as DropZone).receive(self)


## Ruch myszy w trybie narzędzia (piksele, y w dół).
func tool_motion(_relative: Vector2) -> void:
	pass


## Ciała/obszary pomijane przy szukaniu miejsca lądowania (np. własna strefa moździerza).
func excluded_rids() -> Array[RID]:
	return [get_rid()]


func hover_text() -> String:
	return ""
