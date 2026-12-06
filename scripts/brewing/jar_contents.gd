class_name JarContents
extends Node3D
## Sztuki składnika widoczne w słoiku: długie stoją pionowo dookoła środka, krótkie leżą warstwami.
## Pokazuje tyle sztuk, ile zostało w słoiku.

@export var ring_radius: float = 0.022
@export var per_layer: int = 3
@export var tilt_deg: float = 12.0

var _pieces: Array[MeshInstance3D] = []


func setup(ingredient: IngredientData, max_count: int, jar_radius: float) -> void:
	var mesh: Mesh = ingredient.mesh
	var aabb: AABB = mesh.get_aabb()
	var s: float = ingredient.mesh_scale
	var axis: int = aabb.get_longest_axis_index()
	var standing: bool = aabb.size[axis] * s > jar_radius * 1.6
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = ingredient.color
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(ingredient.id)
	var layer_h: float = aabb.size[(axis + 1) % 3] * s * 0.8
	for k in max_count:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		var yaw: float = k * 2.4 + rng.randf_range(-0.3, 0.3)
		var basis: Basis
		var pos: Vector3
		if standing:
			# najdłuższa oś pionowo, lekko pochylona na zewnątrz
			basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, deg_to_rad(90.0 + rng.randf_range(-tilt_deg, tilt_deg)))
			if axis != 0:
				basis = basis * _axis_to_x(axis)
			var r: float = ring_radius * (0.4 if k == 0 else 1.0)
			pos = Vector3(cos(yaw) * r, aabb.size[axis] * s * 0.5 + 0.004, sin(yaw) * r)
		else:
			var layer: int = k / per_layer
			var slot: float = float(k % per_layer) / per_layer * TAU + layer * 0.9
			basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
			pos = Vector3(cos(slot) * ring_radius, layer_h * (layer + 0.5) + 0.004, sin(slot) * ring_radius)
		mi.transform = Transform3D(basis.scaled(Vector3.ONE * s), pos)
		add_child(mi)
		_pieces.append(mi)


## Pokazuje `count` pierwszych sztuk (wyjmowane od góry: ostatnio dodane znikają pierwsze).
func show_count(count: int) -> void:
	for k in _pieces.size():
		_pieces[k].visible = k < count


func _axis_to_x(axis: int) -> Basis:
	return Basis(Vector3.BACK, -PI / 2.0) if axis == 1 else Basis(Vector3.UP, PI / 2.0)
