class_name LessonGrader
extends RefCounted
## Ocena lekcji zaklęć (bez wejścia i UI): poprawność = needed / (needed + pomyłki),
## płynność = średnia prostota kresek udanych prób (mapowana fluency_min..max),
## przygotowanie = zaklęcie znane przed lekcją. Wagi i progi: GameRules.

var rules: GameRules
var prepared: bool = false

var _samples: PackedFloat32Array = []


func _init(p_rules: GameRules, p_prepared: bool = false) -> void:
	rules = p_rules if p_rules else GameRules.new()
	prepared = p_prepared


## Prostota kresek jednej udanej próby (0..1).
func add_sample(straightness: float) -> void:
	_samples.append(clampf(straightness, 0.0, 1.0))


func accuracy(mistakes: int, needed: int) -> float:
	return float(needed) / float(maxi(1, needed + maxi(0, mistakes)))


func fluency() -> float:
	if _samples.is_empty():
		return 0.0
	var avg: float = 0.0
	for s in _samples:
		avg += s
	avg /= _samples.size()
	return clampf(inverse_lerp(rules.fluency_min, rules.fluency_max, avg), 0.0, 1.0)


func score(mistakes: int, needed: int) -> float:
	var total: float = rules.weight_accuracy * accuracy(mistakes, needed) + rules.weight_fluency * fluency()
	if prepared:
		total += rules.weight_preparation
	return clampf(total, 0.0, 1.0)


## „Ocena: Dobry · pomyłki: 1 · płynność: 82% · przygotowanie: brak”.
func summary(mistakes: int, needed: int) -> String:
	return "Ocena: %s · pomyłki: %d · płynność: %d%% · przygotowanie: %s" % [
		rules.grade_name(score(mistakes, needed)), mistakes, roundi(fluency() * 100.0),
		"tak" if prepared else "brak"]
