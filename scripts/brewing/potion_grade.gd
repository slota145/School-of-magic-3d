class_name PotionGrade
extends RefCounted
## Słowna ocena jakości mikstury 0..1.

const THRESHOLDS: Array[float] = [0.9, 0.7, 0.4]
const NAMES: PackedStringArray = ["Wyborna", "Dobra", "Przeciętna", "Słaba"]


static func name_of(quality: float) -> String:
	for i in THRESHOLDS.size():
		if quality >= THRESHOLDS[i]:
			return NAMES[i]
	return NAMES[-1]


## Np. "Wyborna (98%)".
static func describe(quality: float) -> String:
	return "%s (%d%%)" % [name_of(quality), roundi(quality * 100.0)]
