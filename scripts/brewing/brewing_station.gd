class_name BrewingStation
extends Node3D
## Ekran warzenia: łączy przepis (BrewingSession) z kociołkiem i podglądem kroków. Esc = wyjście.

signal exited
signal brew_finished(recipe: PotionRecipe, quality: float)
signal step_text_changed(text: String)
signal hint_text_changed(text: String)

const DEFAULT_HINT: String = "LPM – przenoś składniki, moździerz i deskę (nad kociołkiem wsypują) · tłuczek, nóż, pokrętło, chochla: LPM + ruch myszy · Esc – wyjście"

@export var recipe: PotionRecipe
@export var cauldron: BrewCauldron
## Deska: dostaje linie pomocnicze z najbliższego kroku krojenia.
@export var board: BrewBoard
@export var fire: BrewFire
@export var ruined_color: Color = Color(0.3, 0.25, 0.15)

var session: BrewingSession
var _shown_temp: int = -1


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	session = BrewingSession.new(recipe)
	session.step_started.connect(func(_i: int, _s: BrewStep) -> void:
		_update_board_guides()
		_refresh())
	session.step_progressed.connect(func(_i: int, _d: int, _n: int) -> void: _refresh())
	session.quality_changed.connect(func(_q: float) -> void: _refresh())
	session.finished.connect(_on_finished)
	session.ruined.connect(_on_ruined)
	cauldron.ingredient_added.connect(_on_ingredient_added)
	session.start()
	hint_text_changed.emit(DEFAULT_HINT)


## Nazwa przedmiotu pod kursorem (z BrewDragController) albo domyślna podpowiedź.
func on_hover_changed(text: String) -> void:
	hint_text_changed.emit(text if text != "" else DEFAULT_HINT)


## Ruch mieszania z chochli.
func on_stirred(move: String) -> void:
	if session.add_stir(move) == BrewingSession.AddResult.ACCEPTED:
		cauldron.pulse()


func _process(delta: float) -> void:
	if fire == null:
		return
	session.update_heat(fire.temperature, delta)
	cauldron.set_temperature(fire.temperature)
	if roundi(fire.temperature * 100.0) != _shown_temp:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		exited.emit()


func _on_ingredient_added(portion: IngredientPortion) -> void:
	session.add_portion(portion)
	if not session.is_ruined:
		cauldron.set_liquid_color(cauldron.base_color.lerp(recipe.color, session.progress()))


func _update_board_guides() -> void:
	if board == null:
		return
	var pieces: int = 0
	for i in range(session.step_index, recipe.steps.size()):
		if recipe.steps[i].form == BrewStep.Form.CHOPPED:
			pieces = recipe.steps[i].pieces
			break
	board.guide_pieces = pieces


func _on_finished(quality: float) -> void:
	_refresh()
	brew_finished.emit(recipe, quality)


func _on_ruined(_reason: String) -> void:
	cauldron.set_liquid_color(ruined_color)
	_refresh()


func _refresh() -> void:
	var lines: PackedStringArray = [recipe.display_name]
	if session.is_ruined:
		lines.append("Mikstura zepsuta!")
	elif session.is_finished:
		lines.append("Gotowe! Jakość: %d%%" % roundi(session.quality * 100.0))
	else:
		var step: BrewStep = session.current_step()
		var done: String = "%d/%d" % [session.step_done(), step.needed()]
		if step.kind == BrewStep.Kind.HEAT:
			done = "%.1f/%d s" % [session.heat_time(), roundi(step.duration)]
		lines.append("Krok %d/%d: %s  (%s)" % [session.step_index + 1, recipe.steps.size(), step.describe(), done])
		lines.append("Jakość: %d%%" % roundi(session.quality * 100.0))
	if fire:
		_shown_temp = roundi(fire.temperature * 100.0)
		lines.append("Wywar: %s (%d%%)%s" % [BrewStep.temp_name(fire.temperature), _shown_temp,
			"  – przypala się!" if session.is_burning() else ""])
	step_text_changed.emit("\n".join(lines))
