class_name BrewStep
extends Resource
## Jeden krok przepisu. Na razie: dodanie składnika do kociołka (kolejne rodzaje w następnych etapach).

enum Kind { ADD }

@export var kind: Kind = Kind.ADD
@export var ingredient: IngredientData
@export var amount: int = 1
## Krótki opis kroku (księga); pusty = generowany.
@export var hint: String


func describe() -> String:
	if hint != "":
		return hint
	var ing_name: String = ingredient.display_name if ingredient else "?"
	return "Wrzuć do kociołka: %s ×%d" % [ing_name, amount]
