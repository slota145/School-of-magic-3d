# Test nalewania na stanowisku warzenia (brewing_station.tscn): butelka -> menzurka -> kociołek
# oraz krople z fiolki, przy przepisie z płynami. PPM symulowany przez Input.parse_input_event.
# Użycie: godot --headless -s tools/godot/test_brewing_pour.gd
extends SceneTree

var _fails: int = 0


func _init() -> void:
	await process_frame
	var station: BrewingStation = (load("res://scenes/brewing/brewing_station.tscn") as PackedScene).instantiate()
	root.add_child(station)
	await _frames(5)
	station.select_recipe(1)
	_check("przepis z płynami wybrany", station.recipe.id == &"keen_eye_tonic")
	var water: LiquidSource = station.get_node("Liquids/SpringWater")
	var glass: MeasuringGlass = station.get_node("Liquids/MeasuringGlass")
	var cauldron: BrewCauldron = station.cauldron
	# 1. woda z butelki do menzurki (strumień spod dzióbka – naczynie przesunięte o wychylenie dzióbka)
	await _pour(water, glass.global_position + Vector3(0, 0.5, 0), 5.0)
	var ml: float = glass.total_ml()
	_check("menzurka napełniona (%.1f ml)" % ml, ml > 20.0 and ml < 45.0)
	glass.contents[water.ingredient] = 40.0  # dokładnie 40 ml – odmierzanie testuje gracz
	glass.receive_liquid(water.ingredient, 0.0)
	# 2. menzurka do kociołka – całość naraz
	await _pour(glass, cauldron.zone.global_position + Vector3(0, 0.4, 0), 3.0)
	_check("menzurka pusta", glass.total_ml() < 0.1)
	_check("krok wody zaliczony bez kary", station.session.step_index == 1 and is_equal_approx(station.session.quality, 1.0))
	# 3. krople z fiolki prosto do kociołka (poza krokiem -> kara za złą kolejność, ale bez zepsucia)
	var dew: LiquidSource = station.get_node("Liquids/DawnDew")
	await _pour(dew, cauldron.zone.global_position + Vector3(0, 0.4, 0), 1.5)
	_check("krople spoza kolejności = kara", station.session.quality < 1.0 and not station.session.is_ruined)
	print("POUR_TESTS ", "OK" if _fails == 0 else "FAILED %d" % _fails, " FAILS: ", _fails)
	quit(1 if _fails else 0)


## Trzyma naczynie tak, by dzióbek przechylonego naczynia był nad `spout_at`, i leje przez `seconds` s.
func _pour(vessel: LiquidVessel, spout_at: Vector3, seconds: float) -> void:
	vessel.set_held(true)
	vessel.global_position = spout_at
	_mouse(true)
	await _frames(25)  # przechył
	var off: Vector3 = vessel.spout.global_position - vessel.global_position
	vessel.global_position = spout_at - Vector3(off.x, 0.0, off.z)
	await create_timer(seconds).timeout
	_mouse(false)
	await _frames(25)
	vessel.release({})
	vessel.set_held(false)
	await create_timer(0.5).timeout


func _mouse(pressed: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = pressed
	Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(label: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print("OK  " if ok else "FAIL", "  ", label)
