class_name Health
extends Node
## Zdrowie: obrażenia, regeneracja po chwili spokoju, ogłuszenie przy zerze (potem pełne zdrowie).

signal health_changed(hp: float, max_hp: float)
signal damaged(amount: float, direction: Vector3)
signal knocked_out
signal recovered

@export var max_hp: float = 100.0
## Ile sekund bez trafienia, zanim zdrowie zacznie wracać.
@export var regen_delay: float = 4.0
@export var regen_rate: float = 12.0
@export var stun_time: float = 2.2

var hp: float
var knocked: bool = false

var _since_hit: float = 0.0
var _stun_left: float = 0.0


func _ready() -> void:
	hp = max_hp
	health_changed.emit(hp, max_hp)


func damage(amount: float, direction: Vector3 = Vector3.ZERO) -> void:
	if knocked or amount <= 0.0:
		return
	hp = maxf(hp - amount, 0.0)
	_since_hit = 0.0
	damaged.emit(amount, direction)
	health_changed.emit(hp, max_hp)
	if hp <= 0.0:
		knocked = true
		_stun_left = stun_time
		knocked_out.emit()


func _process(delta: float) -> void:
	if knocked:
		_stun_left -= delta
		if _stun_left <= 0.0:
			knocked = false
			hp = max_hp
			health_changed.emit(hp, max_hp)
			recovered.emit()
		return
	_since_hit += delta
	if _since_hit >= regen_delay and hp < max_hp:
		hp = minf(hp + regen_rate * delta, max_hp)
		health_changed.emit(hp, max_hp)
