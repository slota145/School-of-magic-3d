extends Node
## Zaklęcia znane graczowi (autoload KnownSpells). Na start: SpellData.known_at_start,
## resztę odblokowują lekcje. Zapis w user://known_spells.cfg.

signal learned(spell_id: StringName)

const SAVE_PATH: String = "user://known_spells.cfg"
const SPELLS_DIR: String = "res://data/spells"

## Wyłącza zapis/odczyt pliku (testy).
var persistent: bool = true

var _known: Dictionary = {}  # StringName -> true


func _ready() -> void:
	reset()
	if persistent:
		_load()


## Przywraca zestaw startowy (save = nadpisz zapis, np. nowa gra).
func reset(save: bool = false) -> void:
	_known.clear()
	for spell in SpellBook.from_dir(SPELLS_DIR).all():
		if spell.known_at_start:
			_known[spell.id] = true
	if save:
		_save()


func knows(spell_id: StringName) -> bool:
	return _known.has(spell_id)


func learn(spell_id: StringName) -> void:
	if _known.has(spell_id):
		return
	_known[spell_id] = true
	learned.emit(spell_id)
	_save()


func all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_known.keys())
	return out


func _save() -> void:
	if not persistent:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("spells", "known", PackedStringArray(_known.keys()))
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for id in cfg.get_value("spells", "known", PackedStringArray()):
		_known[StringName(id)] = true
