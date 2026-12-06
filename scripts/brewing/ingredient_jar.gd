class_name IngredientJar
extends StationItem
## Słoik ze składnikiem: kliknięcie wyjmuje jedną sztukę (PickableIngredient) do przeniesienia.

signal count_changed(count: int)

@export var ingredient: IngredientData
@export var count: int = 5
@export var jar_radius: float = 0.06
@export var jar_height: float = 0.14
@export_group("Wygląd")
@export var glass_mesh: Mesh = preload("res://assets/models/brewing/jar_glass.res")
@export var cork_mesh: Mesh = preload("res://assets/models/brewing/jar_cork.res")
@export var label_mesh: Mesh = preload("res://assets/models/brewing/jar_label.res")
@export var glass_texture: Texture2D = preload("res://assets/textures/brewing/jar_glass_dirt.png")
@export var label_texture: Texture2D = preload("res://assets/textures/brewing/jar_label.png")
@export var glass_tint: Color = Color(0.9, 1.0, 0.95, 1.0)
@export_group("")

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
	_build_model()
	if ingredient:
		_contents = JarContents.new()
		add_child(_contents)
		_contents.setup(ingredient, count, jar_radius, jar_height)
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


func _build_model() -> void:
	var sc: Vector3 = Vector3(jar_radius / 0.06, jar_height / 0.14, jar_radius / 0.06)  # modele: r 0.06, h 0.14
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_texture = glass_texture
	glass.albedo_color = glass_tint
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.15
	glass.metallic_specular = 0.8
	var cork: StandardMaterial3D = StandardMaterial3D.new()
	cork.vertex_color_use_as_albedo = true
	cork.roughness = 0.9
	var label: StandardMaterial3D = StandardMaterial3D.new()
	label.albedo_texture = label_texture
	label.roughness = 0.9
	_add_part(cork_mesh, cork, sc)
	_add_part(label_mesh, label, sc)
	_add_part(glass_mesh, glass, sc).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_part(mesh: Mesh, mat: Material, sc: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = sc
	add_child(mi)
	return mi
