class_name IngredientVisual
extends Node3D
## Wygląd składnika: bryłka, która może być pomniejszona (utłuczona) i pocięta w poprzek
## najdłuższej osi na kawałki (`cuts` – pozycje 0..1 wzdłuż osi).

@export var piece_gap: float = 0.008

var cuts: PackedFloat32Array = []
var shrink: float = 1.0

var _ingredient: IngredientData
var _mat: StandardMaterial3D
var _axis: int = 0
var _aabb: AABB


func setup(ingredient: IngredientData) -> void:
	_ingredient = ingredient
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = ingredient.color
	_mat.roughness = 0.8
	_mat.vertex_color_use_as_albedo = true
	_aabb = ingredient.mesh.get_aabb()
	_axis = _aabb.get_longest_axis_index()
	position.y = _aabb.size[_aabb.get_shortest_axis_index()] * 0.5 * ingredient.mesh_scale
	_rebuild()


func set_shrink(value: float) -> void:
	shrink = value
	_rebuild()


## Dodaje cięcie w punkcie t (0..1); false, gdy za blisko końca lub innego cięcia.
func add_cut(t: float, min_piece: float) -> bool:
	if t < min_piece or t > 1.0 - min_piece:
		return false
	for c in cuts:
		if absf(c - t) < min_piece:
			return false
	cuts.append(t)
	cuts.sort()
	_rebuild()
	return true


## Długości kawałków jako ułamki całości.
func piece_lengths() -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	var prev: float = 0.0
	for c in cuts:
		out.append(c - prev)
		prev = c
	out.append(1.0 - prev)
	return out


## Pozycja 0..1 wzdłuż osi dla punktu globalnego.
func t_at(global_point: Vector3) -> float:
	var local: Vector3 = global_transform.affine_inverse() * global_point
	var s: float = _ingredient.mesh_scale * shrink
	return (local[_axis] / s - _aabb.position[_axis]) / _aabb.size[_axis]


## Punkt globalny na osi dla pozycji t (0..1).
func point_at(t: float) -> Vector3:
	var local: Vector3 = _aabb.get_center()
	local[_axis] = _aabb.position[_axis] + _aabb.size[_axis] * t
	return global_transform * (local * _ingredient.mesh_scale * shrink)


## Obraca tak, by najdłuższa oś leżała wzdłuż `dir` (globalnie), a kolejna oś pionowo.
func lay_along(dir: Vector3) -> void:
	var cols: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	cols[_axis] = Vector3(dir.x, 0.0, dir.z).normalized()
	cols[(_axis + 1) % 3] = Vector3.UP
	cols[(_axis + 2) % 3] = cols[_axis].cross(Vector3.UP)
	global_basis = Basis(cols[0], cols[1], cols[2]).scaled(scale)
	position.y = _aabb.size[(_axis + 1) % 3] * 0.5 * _ingredient.mesh_scale * shrink  # leży na powierzchni


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var bounds: PackedFloat32Array = [0.0]
	bounds.append_array(cuts)
	bounds.append(1.0)
	var n: int = bounds.size() - 1
	var s: float = _ingredient.mesh_scale * shrink
	for i in n:
		var a: float = bounds[i]
		var b: float = bounds[i + 1]
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = _ingredient.mesh
		mi.material_override = _mat
		var sc: Vector3 = Vector3.ONE * s
		sc[_axis] *= b - a
		mi.scale = sc
		# środek kawałka trafia w środek jego odcinka (+ odstęp między kawałkami)
		var mid: float = _aabb.position[_axis] + _aabb.size[_axis] * (a + b) * 0.5
		var off: float = mid * s - _aabb.get_center()[_axis] * sc[_axis] + (i - (n - 1) * 0.5) * piece_gap
		mi.position[_axis] = off
		add_child(mi)
