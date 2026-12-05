# Test logiki warzenia (BrewingSession) na sztucznym przepisie.
# Użycie: godot --headless -s tools/godot/test_brewing_session.gd
extends SceneTree

var _fails: int = 0


func _init() -> void:
	var moss: IngredientData = _ing(&"moss")
	var root_: IngredientData = _ing(&"root")
	var alien: IngredientData = _ing(&"alien")
	var recipe: PotionRecipe = PotionRecipe.new()
	recipe.steps = [_step(moss, 2), _step(root_, 1)]

	var s: BrewingSession = BrewingSession.new(recipe)
	var started: Array = []
	var finished: Array = []
	s.step_started.connect(func(i: int, _st: BrewStep) -> void: started.append(i))
	s.finished.connect(func(q: float) -> void: finished.append(q))
	s.start()
	_check("start emituje krok 0", started == [0])
	_check("mech przyjęty", s.add_ingredient(moss) == BrewingSession.AddResult.ACCEPTED)
	_check("postęp w połowie kroku", is_equal_approx(s.progress(), 0.25))
	_check("korzeń za wcześnie = kara", s.add_ingredient(root_) == BrewingSession.AddResult.PENALIZED)
	_check("jakość obniżona", is_equal_approx(s.quality, 1.0 - s.wrong_step_penalty))
	s.add_ingredient(moss)
	_check("przejście do kroku 1", s.step_index == 1 and started == [0, 1])
	_check("korzeń kończy przepis", s.add_ingredient(root_) == BrewingSession.AddResult.ACCEPTED)
	_check("finished z jakością", s.is_finished and finished.size() == 1 and finished[0] < 1.0)
	_check("po końcu ignoruje", s.add_ingredient(moss) == BrewingSession.AddResult.IGNORED)

	var s2: BrewingSession = BrewingSession.new(recipe)
	var ruined: Array = []
	s2.ruined.connect(func(r: String) -> void: ruined.append(r))
	s2.start()
	_check("obcy składnik psuje", s2.add_ingredient(alien) == BrewingSession.AddResult.RUINED and s2.is_ruined)
	_check("sygnał ruined", ruined.size() == 1)
	_check("zepsuta ignoruje", s2.add_ingredient(moss) == BrewingSession.AddResult.IGNORED)

	var ground: BrewStep = _step(root_, 1)
	ground.form = BrewStep.Form.GROUND
	var r3: PotionRecipe = PotionRecipe.new()
	r3.steps = [ground, _step(moss, 1)]
	var s3: BrewingSession = BrewingSession.new(r3)
	s3.start()
	_check("utłuczony korzeń bez kary", s3.add_ingredient(root_, 0.9) == BrewingSession.AddResult.ACCEPTED \
		and is_equal_approx(s3.quality, 1.0))
	_check("cały mech do WHOLE bez kary", s3.add_ingredient(moss, 0.0) == BrewingSession.AddResult.ACCEPTED \
		and is_equal_approx(s3.quality, 1.0))
	var s4: BrewingSession = BrewingSession.new(r3)
	s4.start()
	s4.add_ingredient(root_, 0.0)
	_check("nieutłuczony = pełna kara formy", is_equal_approx(s4.quality, 1.0 - s4.form_penalty))
	s4.add_ingredient(moss, 0.5)
	_check("utłuczony mech = połowa kary", is_equal_approx(s4.quality, 1.0 - s4.form_penalty * 1.5))
	_check("opis kroku GROUND", ground.describe().begins_with("Utłucz"))

	var real: PotionRecipe = load("res://data/potions/refreshing_draught.tres")
	_check("przepis z data/ ma kroki", real != null and real.steps.size() > 0)
	for st in real.steps if real else []:
		_check("krok ma składnik", st.ingredient != null and st.amount > 0)
	print("BREWING_TESTS ", "OK" if _fails == 0 else "FAILED %d" % _fails, " FAILS: ", _fails)
	quit(1 if _fails else 0)


func _ing(id: StringName) -> IngredientData:
	var i: IngredientData = IngredientData.new()
	i.id = id
	i.display_name = String(id)
	return i


func _step(ing: IngredientData, amount: int) -> BrewStep:
	var st: BrewStep = BrewStep.new()
	st.ingredient = ing
	st.amount = amount
	return st


func _check(label: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print("OK  " if ok else "FAIL", "  ", label)
