class_name BrewCauldron
extends Node3D
## Kociołek na stanowisku: przyjmuje składniki ze strefy zrzutu, rozbłyskuje i zmienia kolor wywaru
## (tafla `liquid` + bąbel modelu z materiałem `brew_material_name`).

signal ingredient_added(portion: IngredientPortion)

@export var zone: DropZone
@export var model: Node3D
## Tafla wywaru (model z kitu ma zamknięty wierzch; tafla leży tuż nad nim).
@export var liquid: MeshInstance3D
@export var brew_material_name: String = "Brew"
@export var base_color: Color = Color(0.25, 0.3, 0.35)
@export var color_time: float = 0.8
@export var splash_squash: float = 0.04
## Bąble na tafli (od temperatury `bubble_temp`) i para (od `steam_temp`).
@export var bubbles: CPUParticles3D
@export var steam: CPUParticles3D
@export var bubble_temp: float = 0.4
@export var steam_temp: float = 0.7

var _liquid_mat: StandardMaterial3D
var _model_scale: Vector3
var _color_tween: Tween
var _splash_tween: Tween


func _ready() -> void:
	if zone:
		zone.item_received.connect(_on_item_received)
	_liquid_mat = StandardMaterial3D.new()
	_liquid_mat.albedo_color = base_color
	_liquid_mat.emission_enabled = true
	_liquid_mat.emission = base_color
	_liquid_mat.emission_energy_multiplier = 0.4
	_liquid_mat.roughness = 0.2
	if liquid:
		liquid.material_override = _liquid_mat
	if model:
		_model_scale = model.scale
		_apply_brew_material.call_deferred()  # po ToonMaterialApplier


func _apply_brew_material() -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			if m and m.resource_name == brew_material_name:
				mi.set_surface_override_material(i, _liquid_mat)


## Wygląd wrzenia wg temperatury 0..1.
func set_temperature(t: float) -> void:
	if bubbles:
		bubbles.emitting = t > bubble_temp
		bubbles.speed_scale = clampf(remap(t, bubble_temp, 1.0, 0.5, 1.6), 0.5, 1.6)
	if steam:
		steam.emitting = t > steam_temp


## Krótki rozbłysk wywaru (np. udany ruch mieszania).
func pulse() -> void:
	create_tween().tween_property(_liquid_mat, "emission_energy_multiplier", 0.4, 0.4).from(1.6)


func set_liquid_color(color: Color) -> void:
	if _color_tween:
		_color_tween.kill()
	_color_tween = create_tween().set_parallel()
	_color_tween.tween_property(_liquid_mat, "albedo_color", color, color_time)
	_color_tween.tween_property(_liquid_mat, "emission", color, color_time)


## Składnik wsypany bez animacji spadania (np. z moździerza).
func add_portion(portion: IngredientPortion) -> void:
	_splash()
	ingredient_added.emit(portion)


func _on_item_received(item: StationItem) -> void:
	if item is BrewContainer:
		(item as BrewContainer).pour_into(self, zone.global_position + Vector3(-0.06, 0.1, 0.0))
		return
	var piece: PickableIngredient = item as PickableIngredient
	if piece == null:
		return
	piece.landed.connect(func() -> void: add_portion(piece.portion()), CONNECT_ONE_SHOT)
	piece.sink_into(zone.surface_point(piece.global_position))


func _splash() -> void:
	if model == null:
		return
	if _splash_tween:
		_splash_tween.kill()
	var squash: Vector3 = _model_scale * Vector3(1.0 + splash_squash, 1.0 - splash_squash, 1.0 + splash_squash)
	_splash_tween = create_tween()
	_splash_tween.tween_property(model, "scale", squash, 0.08)
	_splash_tween.tween_property(model, "scale", _model_scale, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_splash_tween.parallel().tween_property(_liquid_mat, "emission_energy_multiplier", 0.4, 0.5).from(2.0)
