class_name BrewingSession
extends RefCounted
## Logika warzenia jednego przepisu (bez 3D/UI). Błędy obniżają jakość;
## składnik spoza przepisu psuje miksturę.

signal step_started(index: int, step: BrewStep)
signal step_progressed(index: int, done: int, needed: int)
signal quality_changed(quality: float)
signal finished(quality: float)
signal ruined(reason: String)

enum AddResult { ACCEPTED, PENALIZED, RUINED, IGNORED }

## Kara za składnik z przepisu, ale nie w tym kroku (zła kolejność / za dużo).
var wrong_step_penalty: float = 0.15
## Kara za sztukę w złej formie (np. nieutłuczona, źle pokrojona), skalowana błędem formy.
var form_penalty: float = 0.2
var recipe: PotionRecipe
var step_index: int = 0
var quality: float = 1.0
var is_finished: bool = false
var is_ruined: bool = false

var _done: int = 0


func _init(p_recipe: PotionRecipe) -> void:
	recipe = p_recipe


func start() -> void:
	step_index = 0
	_done = 0
	if recipe.steps.is_empty():
		_finish()
	else:
		step_started.emit(0, recipe.steps[0])


func current_step() -> BrewStep:
	return recipe.steps[step_index] if step_index < recipe.steps.size() else null


## Ile sztuk bieżącego kroku już dodano.
func step_done() -> int:
	return _done


## Postęp 0..1 (kroki + częściowy postęp bieżącego).
func progress() -> float:
	var n: int = recipe.steps.size()
	if n == 0 or is_finished:
		return 1.0
	var step: BrewStep = current_step()
	var part: float = float(_done) / maxf(step.amount, 1) if step else 0.0
	return (step_index + part) / n


## Skrót: porcja o danym rozdrobnieniu 0 (całe) .. 1 (proszek).
func add_ingredient(ingredient: IngredientData, fineness: float = 0.0) -> AddResult:
	return add_portion(IngredientPortion.new(ingredient, fineness))


func add_portion(portion: IngredientPortion) -> AddResult:
	var ingredient: IngredientData = portion.ingredient
	if is_finished or is_ruined or ingredient == null:
		return AddResult.IGNORED
	var step: BrewStep = current_step()
	if step and step.kind == BrewStep.Kind.ADD and step.ingredient and step.ingredient.id == ingredient.id:
		var err: float = step.form_error(portion)
		if err > 0.0:
			quality = maxf(quality - form_penalty * err, 0.0)
			quality_changed.emit(quality)
		_done += 1
		step_progressed.emit(step_index, _done, step.amount)
		if _done >= step.amount:
			_advance()
		return AddResult.ACCEPTED
	if recipe.uses(ingredient):
		quality = maxf(quality - wrong_step_penalty, 0.0)
		quality_changed.emit(quality)
		return AddResult.PENALIZED
	is_ruined = true
	ruined.emit("%s nie pasuje do tego przepisu" % ingredient.display_name)
	return AddResult.RUINED


func _advance() -> void:
	step_index += 1
	_done = 0
	if step_index >= recipe.steps.size():
		_finish()
	else:
		step_started.emit(step_index, recipe.steps[step_index])


func _finish() -> void:
	is_finished = true
	finished.emit(quality)
