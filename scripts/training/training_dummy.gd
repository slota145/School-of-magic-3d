class_name TrainingDummy
extends Node3D
## Kukła treningowa: przyjmuje zaklęcia (chwianie + napis z mocą), liczy trafienia.

signal spell_received(spell: SpellData)

@export var model: Node3D
@export var launcher: BallLauncher
@export var zone: InteractionZone
@export var prompt_off: String = "[E] Włącz strzelanie"
@export var prompt_on: String = "[E] Wyłącz strzelanie"
@export var wobble_angle: float = 0.35
@export var popup_height: float = 2.2
@export var aim_height: float = 1.15
@export var popup_time: float = 1.1

var hits: int = 0

var _wobble: Tween


func _ready() -> void:
	add_to_group(&"spell_target")
	if launcher and zone:
		zone.interacted.connect(launcher.toggle)
		launcher.shooting_changed.connect(_on_shooting_changed)
		_on_shooting_changed(launcher.active)


func get_aim_point() -> Vector3:
	return global_position + Vector3.UP * aim_height


func receive_spell(spell: SpellData) -> void:
	hits += 1
	_play_wobble()
	_show_popup("%s  %d" % [spell.display_name, roundi(spell.base_power)], spell.color)
	spell_received.emit(spell)


## Odepchnięcie: mocne przechylenie od kierunku pchnięcia, potem sprężyste wyprostowanie.
func push_back(direction: Vector3, force: float) -> void:
	if _wobble:
		_wobble.kill()
	var local: Vector3 = global_basis.inverse() * direction
	var a: float = clampf(force * 0.08, 0.3, 1.0)
	model.rotation = Vector3(local.z * a, model.rotation.y, -local.x * a)
	_wobble = create_tween().set_parallel()
	_wobble.tween_property(model, "rotation:x", 0.0, 1.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_wobble.tween_property(model, "rotation:z", 0.0, 1.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _play_wobble() -> void:
	if _wobble:
		_wobble.kill()
	model.rotation.x = -wobble_angle
	_wobble = create_tween()
	_wobble.tween_property(model, "rotation:x", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show_popup(text: String, color: Color) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.modulate = color
	label.outline_modulate = Color(0.05, 0.03, 0.08)
	label.font_size = 48
	label.outline_size = 12
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	label.position = Vector3(randf_range(-0.3, 0.3), popup_height, 0)
	var tw: Tween = label.create_tween().set_parallel()
	tw.tween_property(label, "position:y", popup_height + 0.8, popup_time)
	tw.tween_property(label, "modulate:a", 0.0, popup_time).set_delay(popup_time * 0.4)
	tw.chain().tween_callback(label.queue_free)


func _on_shooting_changed(active: bool) -> void:
	zone.set_prompt(prompt_on if active else prompt_off)
