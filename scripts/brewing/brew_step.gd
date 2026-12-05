class_name BrewStep
extends Resource
## Jeden krok przepisu. Na razie: dodanie składnika do kociołka (całego lub utłuczonego).

enum Kind { ADD }
## WHOLE = wrzucić w całości, GROUND = utłuc w moździerzu.
enum Form { WHOLE, GROUND }

@export var kind: Kind = Kind.ADD
@export var ingredient: IngredientData
@export var amount: int = 1
@export var form: Form = Form.WHOLE
## Rozdrobnienie wystarczające do pełnej jakości (dla GROUND).
@export_range(0.0, 1.0) var fineness_min: float = 0.8
## Krótki opis kroku (księga); pusty = generowany.
@export var hint: String


func describe() -> String:
	if hint != "":
		return hint
	var ing_name: String = ingredient.display_name if ingredient else "?"
	if form == Form.GROUND:
		return "Utłucz w moździerzu i wsyp: %s ×%d" % [ing_name, amount]
	return "Wrzuć do kociołka: %s ×%d" % [ing_name, amount]


## Jak bardzo porcja odbiega od wymaganej formy: 0 (idealnie) .. 1.
func form_error(fineness: float) -> float:
	if form == Form.GROUND:
		return clampf((fineness_min - fineness) / maxf(fineness_min, 0.01), 0.0, 1.0)
	return clampf(fineness, 0.0, 1.0)
