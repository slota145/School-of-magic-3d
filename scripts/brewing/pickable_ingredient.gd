class_name PickableIngredient
extends Area3D
## Składnik leżący na stanowisku: można go podnieść, upuścić (animowany spadek z odbiciem) i zniknąć w kociołku.

signal landed

@export var fall_gravity: float = 9.0
@export var bounce_height: float = 0.02
@export var pick_radius: float = 0.05

var ingredient: IngredientData
var held: bool = false

var _visual: MeshInstance3D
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
	_visual = MeshInstance3D.new()
	_visual.mesh = ingredient.mesh
	_visual.scale = Vector3.ONE * ingredient.mesh_scale
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = ingredient.color
	mat.roughness = 0.8
	_visual.material_override = mat
	_visual.rotation_degrees = Vector3(randf_range(-20, 20), randf_range(0, 360), randf_range(-20, 20))
	add_child(_visual)


func set_held(value: bool) -> void:
	held = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_visual, "scale", Vector3.ONE * ingredient.mesh_scale * (1.15 if value else 1.0), 0.1)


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
	_tween.parallel().tween_property(_visual, "scale", Vector3.ZERO, 0.35)
	_tween.tween_callback(queue_free)
