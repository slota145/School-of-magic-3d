class_name SpellCaster
extends Node
## Zamienia zakończony gest na zaklęcie. Błąd = iskry (sygnał) i krótka blokada.

signal spell_cast(spell: SpellData)
signal spell_failed(directions: PackedStringArray)
signal lock_changed(locked: bool)

@export_dir var spells_dir: String = "res://data/spells"
@export var fizzle_lock_time: float = 1.0

var spell_book: SpellBook

var _lock_timer: Timer


func _ready() -> void:
	spell_book = SpellBook.from_dir(spells_dir)
	_lock_timer = Timer.new()
	_lock_timer.one_shot = true
	_lock_timer.ignore_time_scale = true
	_lock_timer.timeout.connect(func() -> void: lock_changed.emit(false))
	add_child(_lock_timer)


func on_gesture_finished(directions: PackedStringArray) -> void:
	if directions.is_empty() or not _lock_timer.is_stopped():
		return
	var spell: SpellData = spell_book.find(directions)
	if spell:
		spell_cast.emit(spell)
	else:
		spell_failed.emit(directions)
		_lock_timer.start(fizzle_lock_time)
		lock_changed.emit(true)
