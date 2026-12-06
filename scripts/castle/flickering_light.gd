class_name FlickeringLight
extends OmniLight3D
## Migotanie światła ognia (energia i lekko zasięg).

@export var base_energy: float = 1.5
@export_range(0.0, 1.0) var flicker_amount: float = 0.18
@export var flicker_speed: float = 7.0

var _noise: FastNoiseLite = FastNoiseLite.new()
var _t: float = 0.0


func _ready() -> void:
	_noise.seed = randi()
	_noise.frequency = 1.0
	_t = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta * flicker_speed
	light_energy = base_energy * (1.0 + _noise.get_noise_1d(_t) * flicker_amount * 2.0)
