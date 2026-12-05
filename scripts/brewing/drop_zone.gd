class_name DropZone
extends Area3D
## Miejsce, które przyjmuje upuszczony przedmiot (wlot kociołka, moździerz, deska).
## Znacznik lądowania pokazuje się na `surface_height` (lokalnie) zamiast na blacie.

signal item_received(item: PickableIngredient)

@export var surface_height: float = 0.0


func _ready() -> void:
	collision_layer = 1 << 5
	collision_mask = 0


func surface_point(at: Vector3) -> Vector3:
	return Vector3(at.x, (global_transform * Vector3(0, surface_height, 0)).y, at.z)


func receive(item: PickableIngredient) -> void:
	item_received.emit(item)
