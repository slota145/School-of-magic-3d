class_name LiquidSource
extends LiquidVessel
## Fiolka albo butelka z płynnym składnikiem (zapas bez końca). Płyny w kroplach (`unit` ≠ "ml")
## kapią po kropli, w ml – lecą strumieniem `rate` jednostek/s.

@export var ingredient: IngredientData
## Szybkość nalewania (jednostek składnika na sekundę).
@export var rate: float = 8.0
## Płyn w szkle (kolor składnika) i etykieta z nazwą.
@export var liquid: MeshInstance3D
@export var label: Label3D
## Korek – zdejmowany, gdy naczynie jest w ręce.
@export var cork: Node3D

var _acc: float = 0.0


func _ready() -> void:
	super._ready()
	if liquid and ingredient:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = ingredient.color
		m.emission_enabled = true
		m.emission = ingredient.color
		m.emission_energy_multiplier = 0.25
		m.roughness = 0.2
		liquid.material_override = m
	if label:
		label.visible = false


func uses_drops() -> bool:
	return ingredient != null and ingredient.unit != "ml"


func liquid_color() -> Color:
	return ingredient.color if ingredient else Color.WHITE


func set_held(value: bool) -> void:
	super.set_held(value)
	if label:
		label.text = ingredient.display_name if ingredient else ""
		label.visible = value
	if cork:
		cork.visible = not value


func _draw_out(delta: float) -> Dictionary:
	_acc += rate * delta
	if uses_drops():
		if _acc < 1.0:
			return {}
		_acc -= 1.0
		return {ingredient: 1.0}
	var q: float = _acc
	_acc = 0.0
	return {ingredient: q}


func hover_text() -> String:
	if ingredient == null:
		return ""
	var what: String = "Fiolka" if uses_drops() else "Butelka"
	return "%s: %s – LPM: weź · przytrzymaj PPM: %s" % [what, ingredient.display_name,
		"kapie po kropli" if uses_drops() else "nalewaj (odmierz w menzurce)"]
