class_name Lightable
extends Node3D
## Coś, co można zapalić i zgasić (pochodnia, świeca, kominek) – też zaklęciem.
## Dzieci-efekty (płomień, światło) są włączane razem z ogniem.

signal lit_changed(lit: bool)

@export var lit: bool = true:
	set(value):
		lit = value
		if is_inside_tree():
			_apply(true)
## Węzły pokazywane tylko, gdy pali się ogień.
@export var fire_nodes: Array[Node3D] = []
@export var ignite_spells: Array[StringName] = [&"plomien", &"piorun"]
@export var extinguish_spells: Array[StringName] = [&"odepchniecie"]
@export var anim_time: float = 0.35
## Punkt celowania zaklęć (lokalnie), np. płomień.
@export var aim_offset: Vector3 = Vector3.ZERO

var _tween: Tween


func _ready() -> void:
	add_to_group(&"spell_target")
	_apply(false)


func get_aim_point() -> Vector3:
	return to_global(aim_offset)


func ignite() -> void:
	lit = true


func extinguish() -> void:
	lit = false


func receive_spell(spell: SpellData) -> void:
	if spell.id in ignite_spells and not lit:
		ignite()
	elif spell.id in extinguish_spells and lit:
		extinguish()


func _apply(animate: bool) -> void:
	if _tween:
		_tween.kill()
	for n in fire_nodes:
		if lit:
			n.visible = true
		var target: Vector3 = Vector3.ONE if lit else Vector3.ONE * 0.01
		if animate:
			if lit:
				n.scale = Vector3.ONE * 0.01
			_tween = create_tween()
			_tween.tween_property(n, "scale", target, anim_time).set_trans(Tween.TRANS_BACK)
			if not lit:
				_tween.tween_callback(n.hide)
		else:
			n.scale = target
			n.visible = lit
	if animate:
		lit_changed.emit(lit)
