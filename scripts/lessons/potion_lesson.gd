class_name PotionLesson
extends Node
## Lekcja eliksirów: o porze z planu [E] przy stanowisku (BrewingEntry) zaczyna lekcję – stanowisko
## dostaje tylko przepis lekcji. Uwarzona mikstura kończy lekcję (jakość = ocena), wyjście bez
## mikstury ją przerywa. Poza porą lekcji stanowisko służy do swobodnego warzenia.

signal lesson_started(recipe: PotionRecipe)
signal lesson_completed(recipe: PotionRecipe)
signal lesson_aborted(recipe: PotionRecipe)

@export var entry: BrewingEntry
@export var recipe: PotionRecipe
@export var hud: LessonHud
@export var day_link: LessonDayLink
@export var lesson_prompt: String = "[E] Lekcja eliksirów"
@export var intro_line: String = "Dziś warzymy {potion}. Postępujcie według księgi."
@export var done_line: String = "{potion} gotowy – ocena: {grade}. Możesz wyjść (Esc)."

## Jakość mikstury z ukończonej lekcji (LessonDayLink zapisuje ją jako ocenę).
var last_score: float = 0.0

var _active: bool = false
var _done: bool = false
var _free_prompt: String


func _ready() -> void:
	_free_prompt = entry.zone.prompt_text
	entry.opening.connect(_on_opening)
	entry.brewing_opened.connect(_on_opened)
	entry.brewing_closed.connect(_on_closed)
	entry.brewed.connect(_on_brewed)
	var state: Node = get_node_or_null(^"/root/GameState")
	if state:
		state.phase_changed.connect(func(_p: DayCycle.Phase) -> void: _refresh_prompt())
		state.day_started.connect(func(_d: int) -> void: _refresh_prompt())
	_refresh_prompt()


func is_active() -> bool:
	return _active


func _refresh_prompt() -> void:
	entry.zone.set_prompt(lesson_prompt if day_link.can_start() else _free_prompt)


func _on_opening() -> void:
	_active = day_link.can_start()
	_done = false
	entry.forced_recipe = recipe if _active else null


func _on_opened() -> void:
	if not _active:
		return
	hud.open("Lekcja: Eliksiry – %s" % recipe.display_name)
	hud.set_info("Uwarz miksturę według księgi • Esc – wyjdź (przerywa lekcję)")
	hud.say(intro_line.format({"potion": recipe.display_name}))
	lesson_started.emit(recipe)


func _on_brewed(brewed: PotionRecipe, quality: float) -> void:
	if not _active or _done or brewed != recipe:
		return
	_done = true
	last_score = quality
	var grade: String = ""
	var state: Node = get_node_or_null(^"/root/GameState")
	if state:
		grade = state.rules.grade_name(quality)
	hud.say(done_line.format({"potion": recipe.display_name, "grade": grade}))
	hud.set_info("Lekcja zaliczona • Esc – wyjdź")
	lesson_completed.emit(recipe)


func _on_closed() -> void:
	if not _active:
		return
	_active = false
	hud.close()
	if not _done:
		lesson_aborted.emit(recipe)
	entry.forced_recipe = null
	_refresh_prompt()
