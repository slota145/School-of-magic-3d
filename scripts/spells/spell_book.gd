class_name SpellBook
extends RefCounted
## Zbiór zaklęć: dopasowanie dokładnej sekwencji kresek do zaklęcia.

var _by_sequence: Dictionary = {}  # "N,S" -> SpellData


## Wczytuje wszystkie zasoby SpellData z folderu (działa też po eksporcie).
static func from_dir(path: String) -> SpellBook:
	var book: SpellBook = SpellBook.new()
	for file in ResourceLoader.list_directory(path):
		if file.ends_with("/"):
			continue
		var res: Resource = load(path.path_join(file))
		if res is SpellData:
			book.add(res)
	return book


func add(spell: SpellData) -> bool:
	if not spell.is_valid():
		push_warning("SpellBook: błędna sekwencja w '%s'" % spell.id)
		return false
	var key: String = spell.sequence_key()
	if _by_sequence.has(key):
		push_warning("SpellBook: '%s' ma tę samą sekwencję co '%s'" % [spell.id, _by_sequence[key].id])
		return false
	_by_sequence[key] = spell
	return true


func find(sequence: PackedStringArray) -> SpellData:
	return _by_sequence.get(",".join(sequence))


func all() -> Array[SpellData]:
	var out: Array[SpellData] = []
	out.assign(_by_sequence.values())
	return out


func size() -> int:
	return _by_sequence.size()
