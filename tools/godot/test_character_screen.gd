extends SceneTree
## Test ekranu postaci: otwarcie z pauzą, zakładki z treścią (plan, oceny, zaklęcia, mikstury),
## pasek boczny (dom, popularność), podgląd 3D. Użycie: godot --headless -s tools/godot/test_character_screen.gd

var _fails: int = 0


func _init() -> void:
	await process_frame
	var state: Node = root.get_node(^"GameState")
	var known: Node = root.get_node(^"KnownSpells")
	var inv: Node = root.get_node(^"Inventory")
	state.persistent = false
	known.persistent = false
	inv.persistent = false
	state.new_game()
	known.reset()
	inv.potions.clear()
	var scene: Node = load("res://scenes/dev/spell_classroom_test.tscn").instantiate()
	scene.get_node("Dormitory/Bedroom/PlayerBed").start_here = false
	scene.get_node("HouseSelect").open_on_start = false
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	var screen: CharacterScreen = scene.get_node("CharacterScreen")
	_check(not screen.visible, "na starcie zamknięty")

	state.choose_house(&"now")
	state.start_lesson()
	state.record_grade(&"plomien_lesson", 0.92)
	state.finish_lesson()
	known.learn(&"plomien")
	inv.add_potion(load("res://data/potions/refreshing_draught.tres"), 0.8)
	inv.add_potion(load("res://data/potions/refreshing_draught.tres"), 0.6)

	var ev: InputEventAction = InputEventAction.new()
	ev.action = &"character_screen"
	ev.pressed = true
	screen._unhandled_input(ev)
	_check(screen.visible and paused, "Tab otwiera, gra na pauzie")
	var pages: Array = screen._pages
	_check("Poniedziałek" in pages[0].text and "✓" in pages[0].text, "plan z dziś i ✓")
	_check("Zaklęcia – Płomień" in pages[1].text and "Wybitny" in pages[1].text, "oceny")
	_check("Płomień" in pages[2].text and "↗" in pages[2].text and "Do odkrycia" in pages[2].text, "zaklęcia ze strzałkami (%s)" % pages[2].text.left(80))
	var grid: InventoryGrid = screen.inventory_grid
	var slot: InventorySlot = grid.slot(0)
	_check(slot.item_name == "Wywar orzeźwiający" and slot._count.text == "2" and slot._icon.texture != null, "ekwipunek: stos z ikonką i liczbą")
	_check("Jakości:" in slot.tooltip_text and slot.tooltip_text.find("80%") < slot.tooltip_text.find("60%"), "dymek: jakości od najlepszej")
	_check(grid.slot(1).item_name == "" and grid.slot(1).tooltip_text == "", "puste pole bez dymka")
	var inv_ev: InputEventAction = InputEventAction.new()
	inv_ev.action = &"inventory"
	inv_ev.pressed = true
	screen._unhandled_input(inv_ev)
	_check(screen.visible and screen.tabs.current_tab == CharacterScreen.Tab.INVENTORY, "I przełącza na ekwipunek")
	var sb: CharacterSidebar = screen.sidebar
	_check("Nów" in sb._house.text and "Punkty domu: 10" in sb._points.text, "dom i punkty (%s / %s)" % [sb._house.text, sb._points.text])
	_check("Nieznany" in sb._popularity.text, "popularność z opisem (%s)" % sb._popularity.text)
	var preview: CharacterPreview = sb.get_child(0)
	_check(preview.model != null and preview.model.is_inside_tree(), "model w podglądzie")
	var rot: float = preview.model.rotation.y
	for i in 5:
		await process_frame
	_check(not is_equal_approx(rot, preview.model.rotation.y), "podgląd obraca się mimo pauzy")
	screen._unhandled_input(inv_ev)
	_check(not screen.visible and not paused, "I na ekwipunku zamyka, gra wznowiona")
	screen._unhandled_input(inv_ev)
	_check(screen.visible and screen.tabs.current_tab == CharacterScreen.Tab.INVENTORY, "I otwiera od razu ekwipunek")
	screen._unhandled_input(ev)
	_check(not screen.visible and not paused, "Tab zamyka")
	print("CHARACTER_TESTS %s FAILS: %d" % ["OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
