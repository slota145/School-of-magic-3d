class_name JarContents
extends Node3D
## Sztuki składnika widoczne w słoiku. Słoik z pełnym zapasem wygląda na pełny: liczba widocznych
## sztuk to pojemność (z rozmiaru składnika) × zostało / zapas początkowy.
## Długie sztuki stoją pionowo w pierścieniach, krótkie leżą warstwami.

## Wysokość, do której sięga wsad (ułamek wysokości słoja) i promień wnętrza (ułamek promienia).
@export var fill_height: float = 0.68
@export var inner_radius: float = 0.8
@export var tilt_deg: float = 12.0
@export var max_pieces: int = 30

var _pieces: Array[MeshInstance3D] = []
var _full: int = 1


func setup(ingredient: IngredientData, full_count: int, jar_radius: float, jar_height: float) -> void:
	_full = maxi(full_count, 1)
	var aabb: AABB = ingredient.mesh.get_aabb()
	var s: float = ingredient.mesh_scale
	var axis: int = aabb.get_longest_axis_index()
	var length: float = aabb.size[axis] * s
	# odstęp między sztukami: listki itp. mogą na siebie zachodzić
	var width: float = minf(aabb.size[(axis + 2) % 3] * s, jar_radius * inner_radius * 0.35)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = ingredient.color
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(ingredient.id)
	var room: float = jar_radius * inner_radius
	var xforms: Array[Transform3D] = []
	if length > room * 1.6:
		var fit: float = minf(1.0, jar_height * fill_height * 1.15 / length)  # długie sztuki pod korek
		_standing(xforms, rng, room, length * fit, width, s * fit, axis)
	else:
		_layers(xforms, rng, room, jar_height * fill_height, aabb.size[(axis + 1) % 3] * s, length, s)
	for t in xforms:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = ingredient.mesh
		mi.material_override = mat
		mi.transform = t
		add_child(mi)
		_pieces.append(mi)


## Pokazuje część sztuk proporcjonalną do `count` (górne znikają pierwsze).
func show_count(count: int) -> void:
	var visible_n: int = ceili(float(_pieces.size()) * clampf(float(count) / _full, 0.0, 1.0))
	for k in _pieces.size():
		_pieces[k].visible = k < visible_n


func _standing(out: Array[Transform3D], rng: RandomNumberGenerator, room: float, length: float, width: float, s: float, axis: int) -> void:
	var ring: float = 0.0
	while ring <= room - width * 0.5 and out.size() < max_pieces:
		var n: int = 1 if ring == 0.0 else floori(TAU * ring / maxf(width, 0.006))
		var off: float = rng.randf() * TAU
		for k in n:
			var yaw: float = off + TAU * k / n
			var lean: float = deg_to_rad(rng.randf_range(-tilt_deg, tilt_deg) + (tilt_deg * ring / room))
			var b: Basis = Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, PI / 2.0 + lean) * _axis_to_x(axis)
			var pos: Vector3 = Vector3(cos(yaw) * ring, length * 0.5 + 0.004, sin(yaw) * ring)
			out.append(Transform3D(b.scaled(Vector3.ONE * s), pos))
		ring += maxf(width, 0.008) * 1.05


func _layers(out: Array[Transform3D], rng: RandomNumberGenerator, room: float, fill: float, thick: float, length: float, s: float) -> void:
	var layer_h: float = maxf(thick * 0.75, 0.004)
	var per_layer: int = clampi(roundi(PI * room * room / (length * length * 0.5)), 1, 6)
	var y: float = 0.006 + layer_h * 0.5
	while y < fill and out.size() < max_pieces:
		var off: float = rng.randf() * TAU
		for k in per_layer:
			var ang: float = off + TAU * k / per_layer
			var r: float = 0.0 if per_layer == 1 else clampf(room - length * 0.5, 0.0, room * 0.6)
			var b: Basis = Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
			out.append(Transform3D(b.scaled(Vector3.ONE * s), Vector3(cos(ang) * r, y, sin(ang) * r)))
		y += layer_h


func _axis_to_x(axis: int) -> Basis:
	if axis == 1:
		return Basis(Vector3.BACK, -PI / 2.0)
	return Basis.IDENTITY if axis == 0 else Basis(Vector3.UP, PI / 2.0)
