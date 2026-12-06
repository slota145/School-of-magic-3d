class_name BrewStep
extends Resource
## Jeden krok przepisu: dodanie składnika (całego, utłuczonego, pokrojonego) albo gotowanie w temperaturze.

## ADD = wrzucić składnik, HEAT = trzymać temperaturę w zakresie przez `duration` s,
## STIR = zamieszać chochlą wg `stir_pattern`, POUR = wlać `amount` jednostek płynu (ml, krople) za jednym razem.
enum Kind { ADD, HEAT, STIR, POUR }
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
## Ruchy mieszania po kolei: "CW"/"CCW" (obrót) lub kierunek pociągnięcia ("E", "W"…) (dla STIR).
@export var stir_pattern: PackedStringArray = []
## Dopuszczalne odchylenie ilości płynu (ułamek `amount`) bez kary (dla POUR).
@export_range(0.0, 1.0) var tolerance: float = 0.1
## Krótki opis kroku (księga); pusty = generowany.
@export var hint: String


func describe() -> String:
	if hint != "":
		return hint
	if kind == Kind.STIR:
		return "Zamieszaj chochlą: " + describe_stir(stir_pattern)
	if kind == Kind.HEAT:
		return "Gotuj na ogniu: %s przez %d s" % [temp_name((temp_min + temp_max) * 0.5), roundi(duration)]
	var ing_name: String = ingredient.display_name if ingredient else "?"
	if kind == Kind.POUR:
		var unit: String = ingredient.unit if ingredient else "ml"
		if unit == "ml":
			return "Odmierz w menzurce %d ml i wlej do kociołka: %s" % [amount, ing_name]
		return "Wkropl do kociołka (za jednym razem): %s – %d %s" % [ing_name, amount, unit]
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


## Błąd ilości płynu 0 (w tolerancji) .. 1 (o połowę i więcej poza nią).
func quantity_error(quantity: float) -> float:
	var rel: float = absf(quantity - amount) / maxf(amount, 0.01)
	return clampf((rel - tolerance) / 0.5, 0.0, 1.0)


## Ile „sztuk” ma krok (składniki albo ruchy mieszania).
func needed() -> int:
	return stir_pattern.size() if kind == Kind.STIR else amount


## Słowny opis ruchów mieszania; powtórzenia łączone ("3× zgodnie z zegarem").
static func describe_stir(pattern: PackedStringArray) -> String:
	const NAMES: Dictionary = {"CW": "zgodnie z zegarem", "CCW": "przeciwnie do zegara", "E": "w prawo",
		"W": "w lewo", "N": "od siebie", "S": "do siebie", "NE": "w prawo od siebie", "NW": "w lewo od siebie",
		"SE": "w prawo do siebie", "SW": "w lewo do siebie"}
	var parts: PackedStringArray = []
	var i: int = 0
	while i < pattern.size():
		var n: int = 1
		while i + n < pattern.size() and pattern[i + n] == pattern[i]:
			n += 1
		var name: String = NAMES.get(pattern[i], pattern[i])
		parts.append(("%d× %s" % [n, name]) if n > 1 else name)
		i += n
	return ", ".join(parts)
