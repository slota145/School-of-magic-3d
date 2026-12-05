class_name BrewStep
extends Resource
## Jeden krok przepisu: dodanie składnika (całego, utłuczonego, pokrojonego) albo gotowanie w temperaturze.

## ADD = wrzucić składnik, HEAT = trzymać temperaturę w zakresie przez `duration` s.
enum Kind { ADD, HEAT }
## WHOLE = wrzucić w całości, GROUND = utłuc w moździerzu, CHOPPED = pokroić na `pieces` kawałków.
enum Form { WHOLE, GROUND, CHOPPED }

@export var kind: Kind = Kind.ADD
@export var ingredient: IngredientData
@export var amount: int = 1
@export var form: Form = Form.WHOLE
## Rozdrobnienie wystarczające do pełnej jakości (dla GROUND).
@export_range(0.0, 1.0) var fineness_min: float = 0.8
## Liczba kawałków (dla CHOPPED).
@export var pieces: int = 3
## Zakres temperatury 0..1 i czas gotowania (dla HEAT).
@export_range(0.0, 1.0) var temp_min: float = 0.5
@export_range(0.0, 1.0) var temp_max: float = 0.8
@export var duration: float = 4.0
## Krótki opis kroku (księga); pusty = generowany.
@export var hint: String


func describe() -> String:
	if hint != "":
		return hint
	if kind == Kind.HEAT:
		return "Gotuj na ogniu: %s przez %d s" % [temp_name((temp_min + temp_max) * 0.5), roundi(duration)]
	var ing_name: String = ingredient.display_name if ingredient else "?"
	if form == Form.GROUND:
		return "Utłucz w moździerzu i wsyp: %s ×%d" % [ing_name, amount]
	if form == Form.CHOPPED:
		return "Pokrój na %d równe kawałki i wsyp: %s ×%d" % [pieces, ing_name, amount]
	return "Wrzuć do kociołka: %s ×%d" % [ing_name, amount]


## Jak bardzo porcja odbiega od wymaganej formy: 0 (idealnie) .. 1.
func form_error(p: IngredientPortion) -> float:
	match form:
		Form.GROUND:
			return clampf((fineness_min - p.fineness) / maxf(fineness_min, 0.01), 0.0, 1.0)
		Form.CHOPPED:
			var piece_err: float = absf(p.pieces - pieces) / float(maxi(pieces - 1, 1))
			return clampf(minf(piece_err, 1.0) * 0.7 + (1.0 - p.evenness) * 0.6 + p.fineness, 0.0, 1.0)
	return clampf(p.fineness + (0.5 if p.pieces > 1 else 0.0), 0.0, 1.0)


## Słowny opis temperatury 0..1.
static func temp_name(t: float) -> String:
	if t < 0.25:
		return "zimny"
	if t < 0.5:
		return "ciepły"
	if t < 0.8:
		return "gorący"
	return "wrzący"
