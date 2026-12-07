class_name PotionRecipe
extends Resource
## Przepis mikstury: lista kroków i kolor gotowego wywaru.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var color: Color = Color(0.4, 0.8, 0.6)
## Ikonka w ekwipunku (np. wycinek potion_icons_sheet.png).
@export var icon: Texture2D
@export var steps: Array[BrewStep] = []


func uses(ingredient: IngredientData) -> bool:
	for s in steps:
		if s.ingredient and s.ingredient.id == ingredient.id:
			return true
	return false
