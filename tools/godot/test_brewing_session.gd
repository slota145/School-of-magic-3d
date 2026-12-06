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

	var chop: BrewStep = _step(root_, 1)
	chop.form = BrewStep.Form.CHOPPED
	chop.pieces = 4
	_check("równe kawałki = 0 błędu", is_zero_approx(chop.form_error(IngredientPortion.new(root_, 0.0, 4, 1.0))))
	_check("niepokrojone = pełny błąd", is_equal_approx(chop.form_error(IngredientPortion.new(root_, 0.0, 1, 1.0)), 0.7))
	_check("o jeden kawałek za mało = mały błąd", chop.form_error(IngredientPortion.new(root_, 0.0, 3, 1.0)) < 0.3)
	_check("równość kawałków", is_equal_approx(IngredientPortion.evenness_of([0.25, 0.25, 0.25, 0.25]), 1.0) \
		and is_equal_approx(IngredientPortion.evenness_of([0.2, 0.3, 0.25, 0.25]), 0.8))
	_check("pokrojone do WHOLE = kara", chop.form_error(IngredientPortion.new(root_, 0.0, 4, 1.0)) == 0.0 \
		and _step(root_, 1).form_error(IngredientPortion.new(root_, 0.0, 2, 1.0)) > 0.0)

	var heat: BrewStep = BrewStep.new()
	heat.kind = BrewStep.Kind.HEAT
	heat.temp_min = 0.5
	heat.temp_max = 0.8
	heat.duration = 2.0
	var r5: PotionRecipe = PotionRecipe.new()
	r5.steps = [heat, _step(moss, 1)]
	var s5: BrewingSession = BrewingSession.new(r5)
	s5.start()
	s5.update_heat(0.3, 5.0)
	_check("za zimno nie liczy czasu", s5.step_index == 0 and is_zero_approx(s5.heat_time()))
	s5.update_heat(0.6, 1.5)
	_check("w zakresie liczy czas", is_equal_approx(s5.heat_time(), 1.5) and is_equal_approx(s5.progress(), 0.375))
	s5.update_heat(0.6, 0.6)
	_check("po czasie następny krok", s5.step_index == 1)
	s5.update_heat(0.99, 2.0)
	_check("przypalanie obniża jakość", s5.is_burning() and is_equal_approx(s5.quality, 1.0 - s5.burn_rate * 2.0))

	var stir: BrewStep = BrewStep.new()
	stir.kind = BrewStep.Kind.STIR
	stir.stir_pattern = ["CW", "CW", "E"]
	var r6: PotionRecipe = PotionRecipe.new()
	r6.steps = [stir]
	var s6: BrewingSession = BrewingSession.new(r6)
	s6.start()
	_check("opis mieszania", stir.describe().contains("2× zgodnie z zegarem, w prawo"))
	_check("dobry obrót", s6.add_stir("CW") == BrewingSession.AddResult.ACCEPTED and s6.step_done() == 1)
	_check("zły ruch = kara", s6.add_stir("CCW") == BrewingSession.AddResult.PENALIZED \
		and is_equal_approx(s6.quality, 1.0 - s6.stir_penalty))
	s6.add_stir("CW")
	s6.add_stir("E")
	_check("mieszanie kończy przepis", s6.is_finished)
	_check("mieszanie poza krokiem ignorowane", s5.add_stir("CW") == BrewingSession.AddResult.IGNORED)
	var tr: StirTracker = StirTracker.new()
	tr.reset(Vector2(0.8, 0))
	var moves: PackedStringArray = []
	for i in range(1, 2 * 36 + 1):
		moves.append_array(tr.feed(Vector2(cos(TAU * i / 36.0), sin(TAU * i / 36.0)) * 0.8))
	_check("2 obroty zgodnie z zegarem", moves == PackedStringArray(["CW", "CW"]))
	tr.reset(Vector2(-0.9, 0))
	moves = []
	for x in [0.0, 0.9, 0.0, -0.9]:
		moves.append_array(tr.feed(Vector2(x, 0.0)))
	moves.append_array(tr.finish())
	_check("pociągnięcia tam i z powrotem", moves == PackedStringArray(["E", "W"]))

	_check("ocena jakości", PotionGrade.name_of(0.95) == "Wyborna" and PotionGrade.name_of(0.7) == "Dobra" \
		and PotionGrade.name_of(0.5) == "Przeciętna" and PotionGrade.name_of(0.1) == "Słaba")
	var inv: Node = load("res://scripts/autoload/inventory.gd").new()
	inv.persistent = false
	var named: PotionRecipe = PotionRecipe.new()
	named.display_name = "Test"
	inv.add_potion(named, 0.98)
	_check("ekwipunek dodaje miksturę", inv.potions.size() == 1 and inv.describe()[0] == "Test – Wyborna (98%)")
	inv.free()

	_test_pour()
	_test_measuring_glass()

	var real: PotionRecipe = load("res://data/potions/refreshing_draught.tres")
	_check("przepis z data/ ma kroki", real != null and real.steps.size() > 0)
	for st in real.steps if real else []:
		_check("krok poprawny", st.kind != BrewStep.Kind.ADD or (st.ingredient != null and st.amount > 0))
	var tonic: PotionRecipe = load("res://data/potions/keen_eye_tonic.tres")
	_check("przepis z płynami wczytany", tonic != null and tonic.steps.size() == 7)
	for st in tonic.steps if tonic else []:
		_check("krok nalewania ma płyn", st.kind != BrewStep.Kind.POUR or (st.ingredient != null and st.ingredient.liquid))
	print("BREWING_TESTS ", "OK" if _fails == 0 else "FAILED %d" % _fails, " FAILS: ", _fails)
	quit(1 if _fails else 0)


## Krok POUR: ilość w tolerancji bez kary, poza nią kara proporcjonalna; zawsze jeden wlew na krok.
func _test_pour() -> void:
	var water: IngredientData = _ing(&"water")
	water.liquid = true
	var pour: BrewStep = BrewStep.new()
	pour.kind = BrewStep.Kind.POUR
	pour.ingredient = water
	pour.amount = 40
	pour.tolerance = 0.1
	var r: PotionRecipe = PotionRecipe.new()
	r.steps = [pour]
	var s: BrewingSession = BrewingSession.new(r)
	s.start()
	var p: IngredientPortion = IngredientPortion.new(water)
	p.quantity = 43.0
	_check("wlew w tolerancji przyjęty", s.add_portion(p) == BrewingSession.AddResult.ACCEPTED)
	_check("wlew kończy krok bez kary", s.is_finished and is_equal_approx(s.quality, 1.0))
	var s2: BrewingSession = BrewingSession.new(r)
	s2.start()
	p.quantity = 60.0  # +50% = 0.4 ponad tolerancję -> błąd 0.8
	_check("za dużo płynu = kara", s2.add_portion(p) == BrewingSession.AddResult.PENALIZED)
	_check("kara skalowana błędem", is_equal_approx(s2.quality, 1.0 - s2.pour_penalty * 0.8))
	_check("opis kroku w ml", pour.describe().contains("40 ml"))


## Menzurka: zbiera płyn do pojemności, wylewa proporcjonalnie.
func _test_measuring_glass() -> void:
	var a: IngredientData = _ing(&"a")
	var b: IngredientData = _ing(&"b")
	var m: MeasuringGlass = MeasuringGlass.new()
	m.capacity_ml = 50.0
	m.receive_liquid(a, 30.0)
	m.receive_liquid(b, 30.0)
	_check("menzurka nie przelewa ponad pojemność", is_equal_approx(m.total_ml(), 50.0))
	m.pour_rate = 10.0
	var out: Dictionary = m._draw_out(1.0)
	_check("wylew proporcjonalny", is_equal_approx(out[a], 6.0) and is_equal_approx(out[b], 4.0))
	_check("ubyło z menzurki", is_equal_approx(m.total_ml(), 40.0))
	m.free()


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
