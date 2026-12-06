extends Node
## Ekwipunek gracza (autoload Inventory): uwarzone mikstury z jakością. Zapis w user://inventory.cfg.

signal changed
signal potion_added(display_name: String, quality: float)

const SAVE_PATH: String = "user://inventory.cfg"

## Każda mikstura: {"id": StringName, "name": String, "quality": float}.
var potions: Array[Dictionary] = []
## Wyłącza zapis/odczyt pliku (testy).
var persistent: bool = true


func _ready() -> void:
	if persistent:
		_load()


func add_potion(recipe: PotionRecipe, quality: float) -> void:
	potions.append({"id": recipe.id, "name": recipe.display_name, "quality": quality})
	potion_added.emit(recipe.display_name, quality)
	changed.emit()
	_save()


## Linie do wyświetlenia, np. "Wywar orzeźwiający – Wyborna (98%)".
func describe() -> PackedStringArray:
	var lines: PackedStringArray = []
	for p in potions:
		lines.append("%s – %s" % [p.name, PotionGrade.describe(p.quality)])
	return lines


func _save() -> void:
	if not persistent:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("inventory", "potions", potions)
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	potions.clear()
	for p in cfg.get_value("inventory", "potions", []):
		potions.append(p)
