class_name PlayerBed
extends Node3D
## Łóżko gracza: wieczorem [E] → podsumowanie dnia → sen (SleepTransition) → pobudka obok łóżka.
## Za wcześnie (przed lekcjami) – odmowa w podpowiedzi. `start_here` = gra zaczyna się przy łóżku.

signal slept(new_day: int)

@export var zone: InteractionZone
@export var wake_point: Marker3D
@export var summary_scene: PackedScene = preload("res://scenes/ui/day_summary_panel.tscn")
@export var transition_scene: PackedScene = preload("res://scenes/ui/sleep_transition.tscn")
@export var start_here: bool = false
@export var prompt: String = "[E] Idź spać"
## {phase} = nazwa pory dnia.
@export var refusal: String = "Jeszcze nie pora spać – najpierw zajęcia. ({phase})"
@export var refusal_time: float = 3.0

var _busy: bool = false


func _ready() -> void:
	zone.set_prompt(prompt)
	zone.interacted.connect(_on_interacted)
	if start_here:
		wake_player.call_deferred()


## Stawia gracza obok łóżka, przodem w stronę pokoju.
func wake_player() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	if player == null:
		return
	var yaw: float = wake_point.global_rotation.y
	player.global_position = wake_point.global_position + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	if player.visual:
		player.visual.global_rotation.y = yaw
	if player.camera_rig:
		player.camera_rig.global_rotation.y = yaw + PI  # kamera patrzy w -Z, model w +Z


func _on_interacted() -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if _busy or state == null:
		return
	if not state.cycle.can_sleep():
		_refuse(state.cycle.phase_name())
		return
	_busy = true
	var panel: DaySummaryPanel = summary_scene.instantiate()
	add_child(panel)
	panel.open(DaySummary.build(state), state.rules)
	panel.cancelled.connect(func() -> void: _busy = false)
	panel.sleep_confirmed.connect(_sleep.bind(state))


func _sleep(state: Node) -> void:
	var tr: SleepTransition = transition_scene.instantiate()
	add_child(tr)
	await tr.play(func() -> String:
		state.sleep()
		wake_player()
		return "Dzień %d" % state.cycle.day)
	_busy = false
	slept.emit(state.cycle.day)


func _refuse(phase: String) -> void:
	zone.set_prompt(refusal.format({"phase": phase}))
	await get_tree().create_timer(refusal_time).timeout
	if not _busy:
		zone.set_prompt(prompt)
