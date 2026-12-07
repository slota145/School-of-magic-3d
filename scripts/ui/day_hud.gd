class_name DayHud
extends Label
## Napis w rogu ekranu: „Dzień 1 · Rano” (GameState).


func _ready() -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state == null:
		visible = false
		return
	state.phase_changed.connect(func(_p: DayCycle.Phase) -> void: _refresh())
	state.day_started.connect(func(_d: int) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	var cycle: DayCycle = get_node(^"/root/GameState").cycle
	text = "Dzień %d · %s" % [cycle.day, cycle.phase_name()]
