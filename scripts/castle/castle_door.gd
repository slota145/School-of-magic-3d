class_name CastleDoor
extends Node3D
## Drzwi w przejściu (wall_doorway): [E] otwiera/zamyka; skrzydło odchyla się od gracza.
## Zamknięte blokują przejście (AnimatableBody3D na skrzydle). Zamknięte na klucz tylko skrzypią.

signal opened_changed(open: bool)

@export var pivot: Node3D
## Kolizja skrzydła – osobno od pivot (AnimatableBody3D nie śledzi ruchu rodzica), obracana razem z nim.
@export var body: Node3D
@export var zone: InteractionZone
@export var sound: AudioStreamPlayer3D
@export var open_angle_deg: float = 100.0
@export var open_time: float = 1.1
@export var close_time: float = 0.8
@export var locked: bool = false
@export var prompt_open: String = "[E] Otwórz"
@export var prompt_close: String = "[E] Zamknij"
@export var prompt_locked: String = "Zamknięte"

var is_open: bool = false

var _tween: Tween


func _ready() -> void:
	if zone:
		zone.interacted.connect(toggle)
	_update_prompt()


func toggle() -> void:
	if locked:
		_rattle()
		return
	set_open(not is_open)


func set_open(value: bool) -> void:
	if value == is_open:
		return
	is_open = value
	var target: float = 0.0
	if value:
		target = deg_to_rad(open_angle_deg) * _away_sign()
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if value else Tween.EASE_IN)
	_tween.tween_property(pivot, "rotation:y", target, open_time if value else close_time)
	if body:
		_tween.parallel().tween_property(body, "rotation:y", target, open_time if value else close_time)
	if sound:
		sound.pitch_scale = randf_range(0.95, 1.05)
		sound.play()
	_update_prompt()
	opened_changed.emit(is_open)


## +1: skrzydło idzie w -Z (od strony +Z), -1: w +Z – zawsze od gracza.
func _away_sign() -> float:
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return 1.0
	var local: Vector3 = pivot.global_transform.affine_inverse() * player.global_position
	return 1.0 if local.z > 0.0 else -1.0


func _rattle() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	for a in [0.03, -0.02, 0.0]:
		_tween.tween_property(pivot, "rotation:y", a, 0.07)
		if body:
			_tween.parallel().tween_property(body, "rotation:y", a, 0.07)
	if sound:
		sound.pitch_scale = 1.3
		sound.play()


func _update_prompt() -> void:
	if zone:
		zone.set_prompt(prompt_locked if locked else (prompt_close if is_open else prompt_open))
