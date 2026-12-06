class_name IngredientData
extends Resource
## Składnik mikstury: nazwa, kolor i kształt pokazywany na stanowisku.

@export var id: StringName
@export var display_name: String
@export var color: Color = Color(0.6, 0.5, 0.3)
@export var mesh: Mesh
@export var mesh_scale: float = 1.0
## Płyn (fiolka / butelka): odmierzany w `unit` (np. "ml", "kropli"); `ml_per_unit` – objętość jednostki.
@export var liquid: bool = false
@export var unit: String = "ml"
@export var ml_per_unit: float = 1.0
