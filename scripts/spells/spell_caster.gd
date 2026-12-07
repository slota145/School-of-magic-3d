class_name SpellCaster
extends Node
## Zamienia zakończony gest na zaklęcie. Błąd = iskry (sygnał) i krótka blokada.
## Nieznane zaklęcia (autoload KnownSpells) też są błędem – chyba że dozwolone chwilowo (lekcja).

signal spell_cast(spell: SpellData)
signal spell_failed(directions: PackedStringArray)
signal lock_changed(locked: bool)

@export_dir var spells_dir: String = "res://data/spells"
@export var fizzle_lock_time: float = 1.0
## false = wszystkie zaklęcia dostępne (np. kukły, testy).
@export var require_known: bool = true

var spell_book: SpellBook
var last_straightness: float = 1.0

var _lock_timer: Timer
var _temporary: Dictionary = {}  # StringName -> true


func _ready() -> void:
	spell_book = SpellBook.from_dir(spells_dir)
	_lock_timer = Timer.new()
	_lock_timer.one_shot = true
	_lock_timer.ignore_time_scale = true
	_lock_timer.timeout.connect(func() -> void: lock_changed.emit(false))
	add_child(_lock_timer)


## Prostota kresek ostatniego gestu (GestureInput.gesture_measured) – ocena płynności na lekcji.
func on_gesture_measured(straightness: float) -> void:
	last_straightness = straightness


func on_gesture_finished(directions: PackedStringArray) -> void:
	if directions.is_empty() or not _lock_timer.is_stopped():
		return
	var spell: SpellData = spell_book.find(directions)
	if spell and can_cast(spell):
		spell_cast.emit(spell)
	else:
		spell_failed.emit(directions)
		_lock_timer.start(fizzle_lock_time)
		lock_changed.emit(true)


func can_cast(spell: SpellData) -> bool:
	if not require_known or _temporary.has(spell.id):
		return true
	var known: Node = get_node_or_null(^"/root/KnownSpells")
	return known == null or known.knows(spell.id)


## Lekcja: pozwala rzucać jeszcze nieznane zaklęcie.
func allow_temporarily(spell_id: StringName) -> void:
	_temporary[spell_id] = true


func clear_temporary() -> void:
	_temporary.clear()
