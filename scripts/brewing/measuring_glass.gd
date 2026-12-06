class_name MeasuringGlass
extends LiquidVessel
## Menzurka z podziałką: przyjmuje płyny (odbiornik `receive_liquid`), pokazuje poziom i ilość w ml;
## przechylona (PPM) wylewa zawartość – do kociołka albo na blat (strata). Mieszanina wylewa się
## proporcjonalnie.

signal contents_changed(total_ml: float)

@export var capacity_ml: float = 60.0
## Szybkość wylewania (ml/s).
@export var pour_rate: float = 25.0
## Wysokość dna i słupa przy pełnej menzurce (m) – do skalowania płynu `liquid` (cylinder wys. 1).
@export var bottom_y: float = 0.02
@export var full_height: float = 0.2
@export var liquid: MeshInstance3D
@export var readout: Label3D

## IngredientData -> ilość w jego jednostkach.
var contents: Dictionary = {}
var _mat: StandardMaterial3D


func _ready() -> void:
	super._ready()
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_mat.emission_energy_multiplier = 0.25
	_mat.roughness = 0.2
	if liquid:
		liquid.material_override = _mat
	_update()


func total_ml() -> float:
	var t: float = 0.0
	for ing in contents:
		t += contents[ing] * (ing as IngredientData).ml_per_unit
	return t


func receive_liquid(ingredient: IngredientData, qty: float) -> void:
	var room: float = (capacity_ml - total_ml()) / ingredient.ml_per_unit
	qty = minf(qty, maxf(room, 0.0))  # nadmiar przelewa się bokiem
	if qty <= 0.0:
		return
	contents[ingredient] = contents.get(ingredient, 0.0) + qty
	_update()


func end_pour() -> void:
	pass


func can_pour() -> bool:
	return total_ml() > 0.05


func liquid_color() -> Color:
	var c: Color = Color(0, 0, 0, 0)
	var t: float = maxf(total_ml(), 0.001)
	for ing in contents:
		var w: float = contents[ing] * (ing as IngredientData).ml_per_unit / t
		c += (ing as IngredientData).color * w
	return Color(c.r, c.g, c.b, 1.0)


func _draw_out(delta: float) -> Dictionary:
	var total: float = total_ml()
	var take: float = minf(pour_rate * delta, total)
	var out: Dictionary = {}
	if take <= 0.0:
		return out
	var k: float = take / total
	for ing in contents.keys():
		var q: float = contents[ing] * k
		out[ing] = q
		contents[ing] -= q
		if contents[ing] * (ing as IngredientData).ml_per_unit < 0.05:
			contents.erase(ing)
	_update()
	return out


func hover_text() -> String:
	return "Menzurka: %d ml – LPM: weź · przytrzymaj PPM: wylewaj (nad kociołkiem całość naraz)" % roundi(total_ml())


func _update() -> void:
	var t: float = total_ml()
	if liquid:
		liquid.visible = t > 0.05
		var h: float = maxf(full_height * t / capacity_ml, 0.001)
		liquid.scale.y = h
		liquid.position.y = bottom_y + h * 0.5
		var c: Color = liquid_color()
		_mat.albedo_color = c
		_mat.emission = c
	if readout:
		readout.text = "%d ml" % roundi(t)
		readout.visible = t > 0.05
	contents_changed.emit(t)
