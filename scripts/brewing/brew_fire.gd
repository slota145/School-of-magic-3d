class_name BrewFire
extends Node3D
## Ogień pod kociołkiem: siła płomienia `level` 0..1 (pokrętło), temperatura wywaru dąży do niej
## z bezwładnością (nagrzewa się szybciej, niż stygnie). Płomienie i światło skalują się z `level`.

signal temperature_changed(temperature: float)

@export var flames: CPUParticles3D
@export var light: OmniLight3D
@export var light_energy_max: float = 1.6
## Szybkość dążenia temperatury do poziomu ognia (1/s).
@export var heat_rate: float = 0.22
@export var cool_rate: float = 0.12

var level: float = 0.0
var temperature: float = 0.0

var _flicker: float = 0.0


func _ready() -> void:
	set_level(level)


func set_level(value: float) -> void:
	level = clampf(value, 0.0, 1.0)
	if flames:
		flames.emitting = level > 0.02
		flames.scale = Vector3.ONE * lerpf(0.5, 1.2, level)


func _process(delta: float) -> void:
	var rate: float = heat_rate if level > temperature else cool_rate
	var t: float = move_toward(temperature, level, absf(level - temperature) * rate * delta + 0.0005 * delta)
	if not is_equal_approx(t, temperature):
		temperature = t
		temperature_changed.emit(temperature)
	if light:
		_flicker += delta * 9.0
		light.light_energy = light_energy_max * level * (0.85 + 0.15 * sin(_flicker) * sin(_flicker * 0.37))
