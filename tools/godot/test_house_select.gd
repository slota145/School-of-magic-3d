extends SceneTree
## Test ekranu wyboru domu (HouseSelect) i stroju domu (HouseOutfit).

var _fails: int = 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	var state: Node = root.get_node(^"GameState")
	state.persistent = false
	root.get_node(^"KnownSpells").persistent = false
	state.new_game()
	_check(state.house() == null, "nowa gra bez domu")
	var sel: HouseSelect = load("res://scenes/ui/house_select.tscn").instantiate()
	root.add_child(sel)
	for i in 5:
		await process_frame
	_check(sel.visible and paused, "otwiera się sam i pauzuje")
	_check(sel.cards.size() == 4, "4 karty domów")
	for c in sel.cards:
		_check(c.house.emblem != null and c.house.robe_texture != null and c.house.trait_text != "", "dom %s ma herb, strój i cechę" % c.house.id)
	var now_card: HouseCard = null
	for c in sel.cards:
		if c.house.id == &"now":
			now_card = c
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	now_card._gui_input(click)
	_check(sel.choice == now_card.house and now_card.selected, "klik zaznacza dom")
	_check("Nów" in sel.confirm_button.text, "przycisk z nazwą domu")
	_check(state.house() == null, "zaznaczenie nie zapisuje")
	sel.confirm_button.pressed.emit()
	_check(state.house_id == &"now" and not sel.visible and not paused, "zatwierdzenie: dom, zamknięcie, wznowienie")
	for i in 5:
		await process_frame
	_check(sel.preview.model.body() == now_card.house.body_boy, "podgląd: ciało ucznia domu")
	# Strój gracza: HouseOutfit nadąża za zmianą domu
	var model: Node = load("res://scenes/player/student_model.tscn").instantiate()
	var outfit: HouseOutfit = HouseOutfit.new()
	outfit.target = model
	model.add_child(outfit)
	root.add_child(model)
	for i in 5:
		await process_frame
	_check(model.body() == now_card.house.body_boy, "ciało ucznia domu gracza na starcie")
	state.choose_house(&"jutrzenka", &"girl")
	_check(model.body() == state.house().body_girl and state.body_type == &"girl", "ciało zmienia się z domem i płcią")
	_check(not model.find_children("*", "MeshInstance3D", true, false).is_empty(), "ciało ma siatki")
	var sel2: HouseSelect = load("res://scenes/ui/house_select.tscn").instantiate()
	root.add_child(sel2)
	for i in 3:
		await process_frame
	_check(not sel2.visible and not paused, "z wybranym domem się nie otwiera")
	print("HOUSE_SELECT_TESTS ", "OK" if _fails == 0 else "FAILED", " FAILS: ", _fails)
	quit()

