class_name IngredientPortion
extends RefCounted
## Porcja wsypana do kociołka: składnik i jego obróbka (utłuczenie, pokrojenie).

var ingredient: IngredientData
## Rozdrobnienie 0 (całe) .. 1 (proszek).
var fineness: float = 0.0
## Liczba kawałków (1 = niepokrojone).
var pieces: int = 1
## Równość kawałków 0..1 (1 = idealnie równe).
var evenness: float = 1.0
## Ilość płynu w jednostkach składnika (ml, krople); dla stałych 1.
var quantity: float = 1.0


func _init(p_ingredient: IngredientData = null, p_fineness: float = 0.0, p_pieces: int = 1, p_evenness: float = 1.0) -> void:
	ingredient = p_ingredient
	fineness = p_fineness
	pieces = p_pieces
	evenness = p_evenness


## Równość kawałków o długościach (ułamki całości): 1 - największe względne odchylenie od średniej.
static func evenness_of(lengths: PackedFloat32Array) -> float:
	var n: int = lengths.size()
	if n <= 1:
		return 1.0
	var worst: float = 0.0
	for l in lengths:
		worst = maxf(worst, absf(l * n - 1.0))
	return clampf(1.0 - worst, 0.0, 1.0)
