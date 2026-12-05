class_name PickableIngredient
extends StationItem
## Składnik leżący na stanowisku: można go podnieść, upuścić (animowany spadek z odbiciem), utłuc,
## pokroić i wrzucić do kociołka.

signal landed

@export var fall_gravity: float = 9.0
@export var bounce_height: float = 0.02
@export var pick_radius: float = 0.05
## Ile zostaje z bryłki po pełnym utłuczeniu (reszta to proszek w moździerzu).
@export var ground_scale: float = 0.15

var ingredient: IngredientData
## Rozdrobnienie 0 (całe) .. 1 (proszek).
var fineness: float = 0.0

var visual: IngredientVisual
var _tween: Tween


func setup(p_ingredient: IngredientData) -> void:
	ingredient = p_ingredient
	collision_layer = 1 << 4
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = pick_radius
	shape.shape = sphere
	add_child(shape)
	visual = IngredientVisual.new()
	add_child(visual)
	visual.setup(ingredient)
	visual.rotation_degrees = Vector3(randf_range(-20, 20), randf_range(0, 360), randf_range(-20, 20))


func set_held(value: bool) -> void:
	held = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(visual, "scale", Vector3.ONE * (1.15 if value else 1.0), 0.1)


func release(landing: Dictionary) -> void:
	if landing.zone:
		(landing.zone as DropZone).receive(self)
	else:
		drop_to(landing.point)


func hover_text() -> String:
	var text: String = ingredient.display_name
	if visual.cuts.size() > 0:
		text += " (kawałki: %d)" % (visual.cuts.size() + 1)
	if fineness > 0.0:
		text += " (utłuczone %d%%)" % roundi(fineness * 100.0)
	return text


func portion() -> IngredientPortion:
	var lengths: PackedFloat32Array = visual.piece_lengths()
	return IngredientPortion.new(ingredient, fineness, lengths.size(), IngredientPortion.evenness_of(lengths))


## Zmienia rozdrobnienie i zmniejsza bryłkę.
func set_fineness(value: float) -> void:
	fineness = clampf(value, 0.0, 1.0)
	visual.set_shrink(lerpf(1.0, ground_scale, fineness))


## Wyłącza podnoszenie (np. leży w moździerzu).
func set_pickable(value: bool) -> void:
	collision_layer = (1 << 4) if value else 0



## Spadek do punktu (globalnie) i małe odbicie.
func drop_to(point: Vector3) -> void:
	if _tween:
		_tween.kill()
	var h: float = maxf(global_position.y - point.y, 0.0)
	var t: float = sqrt(2.0 * h / fall_gravity) if h > 0.0 else 0.01
	var start: Vector3 = global_position
	_tween = create_tween()
	_tween.tween_property(self, "global_position", Vector3(point.x, point.y, point.z), t) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).from(start)
	_tween.tween_property(self, "global_position:y", point.y + bounce_height, 0.08).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "global_position:y", point.y, 0.08).set_ease(Tween.EASE_IN)
	_tween.tween_callback(landed.emit)


## Wpada w ciecz: spadek do punktu, potem zanurzenie i usunięcie.
func sink_into(point: Vector3) -> void:
	if _tween:
		_tween.kill()
	var h: float = maxf(global_position.y - point.y, 0.0)
	_tween = create_tween()
	_tween.tween_property(self, "global_position", point, sqrt(2.0 * h / fall_gravity) + 0.01) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(landed.emit)
	_tween.tween_property(self, "global_position:y", point.y - 0.06, 0.35)
	_tween.parallel().tween_property(visual, "scale", Vector3.ZERO, 0.35)
	_tween.tween_callback(queue_free)
