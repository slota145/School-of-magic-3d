class_name IngredientJar
extends StationItem
## Słoik ze składnikiem: kliknięcie wyjmuje jedną sztukę (PickableIngredient) do przeniesienia.

signal count_changed(count: int)

@export var ingredient: IngredientData
@export var count: int = 5
@export var jar_radius: float = 0.06
@export var jar_height: float = 0.14

var _label: Label3D
var _contents: JarContents


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = jar_radius
	cyl.height = jar_height
	shape.shape = cyl
	shape.position.y = jar_height / 2.0
	add_child(shape)
	_add_mesh(jar_radius, jar_height, Color(0.75, 0.85, 0.9, 0.2), true)
	if ingredient:
		_contents = JarContents.new()
		add_child(_contents)
		_contents.setup(ingredient, count, jar_radius)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.pixel_size = 0.0012
	_label.outline_size = 8
	_label.position.y = jar_height + 0.045
	add_child(_label)
	_update_label()


## Wyjmuje sztukę i kładzie ją nad słoikiem.
func grab(item_parent: Node3D) -> StationItem:
	var item: PickableIngredient = take()
	if item:
		item_parent.add_child(item)
		item.global_position = global_position + Vector3.UP * jar_height
	return item


func hover_text() -> String:
	return "%s (zostało: %d)" % [ingredient.display_name, count] if ingredient else ""


## Zwraca nową sztukę składnika albo null, gdy słoik pusty.
func take() -> PickableIngredient:
	if count <= 0 or ingredient == null:
		return null
	count -= 1
	_update_label()
	count_changed.emit(count)
	var item: PickableIngredient = PickableIngredient.new()
	item.setup(ingredient)
	return item


func _update_label() -> void:
	if _label and ingredient:
		_label.text = "×%d" % count
		_label.modulate = Color.WHITE if count > 0 else Color(1, 1, 1, 0.4)
	if _contents:
		_contents.show_count(count)


func _add_mesh(r: float, h: float, color: Color, glass: bool) -> void:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.position.y = h / 2.0 + (0.0 if glass else 0.005)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	if glass:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.1
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	add_child(mi)
