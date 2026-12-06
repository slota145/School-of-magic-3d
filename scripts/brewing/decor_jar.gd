class_name DecorJar
extends Node3D
## Ozdobny słój ze składnikiem (półki w sali eliksirów): ten sam wygląd co IngredientJar,
## bez interakcji i kolizji. Model budowany po _ready (deferred) – ToonMaterialApplier sali go nie przerabia.

@export var ingredient: IngredientData
@export var radius: float = 0.07
@export var height: float = 0.18
@export var glass_tint: Color = Color(0.9, 1.0, 0.95, 1.0)
@export_range(0.0, 1.0) var fill: float = 1.0


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	var sc: Vector3 = Vector3(radius / 0.06, height / 0.14, radius / 0.06)  # modele: r 0.06, h 0.14
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_texture = preload("res://assets/textures/brewing/jar_glass_dirt.png")
	glass.albedo_color = glass_tint
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.15
	glass.metallic_specular = 0.8
	var cork: StandardMaterial3D = StandardMaterial3D.new()
	cork.vertex_color_use_as_albedo = true
	cork.roughness = 0.9
	var label: StandardMaterial3D = StandardMaterial3D.new()
	label.albedo_texture = preload("res://assets/textures/brewing/jar_label.png")
	_part(preload("res://assets/models/brewing/jar_cork.res"), cork, sc)
	_part(preload("res://assets/models/brewing/jar_label.res"), label, sc)
	_part(preload("res://assets/models/brewing/jar_glass.res"), glass, sc).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ingredient:
		var contents: JarContents = JarContents.new()
		add_child(contents)
		contents.setup(ingredient, 10, radius, height)
		contents.show_count(roundi(10 * fill))


func _part(mesh: Mesh, mat: Material, sc: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = sc
	add_child(mi)
	return mi
