extends RefCounted
## Pomocnik skryptów budujących sceny z kitu zamku: grupy, wstawianie elementów, wypełnianie stropu kafelkami.

const KIT: String = "res://assets/models/castle_kit/"
const GRID: float = 4.0

var root: Node3D


func _init(root_name: String) -> void:
	root = Node3D.new()
	root.name = root_name


func group(n: String, parent: Node = null) -> Node3D:
	var g: Node3D = Node3D.new()
	g.name = n
	add(parent if parent else root, g)
	return g


func add(parent: Node, n: Node) -> Node:
	parent.add_child(n, true)
	n.owner = root
	return n


func place(parent: Node, res: String, pos: Vector3, rot_y_deg: float = 0.0, sc: Vector3 = Vector3.ONE) -> Node3D:
	var path: String = res if res.begins_with("res://") else KIT + res + ".gltf"
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = sc
	add(parent, inst)
	return inst


## Wypełnia prostokąt x0..x1 (x0 < x1), z0..z1 (z0 > z1) kafelkami stropu w siatce 4 m od (0, 0).
## Pełne kafelki mają belki (full), przycięte w z – gładkie (plain); przycięte w x są skalowane.
func slab(parent: Node, x0: float, x1: float, z0: float, z1: float, y: float, full: String, plain: String) -> void:
	var gx: float = floorf(x0 / GRID) * GRID
	while gx < x1 - 0.001:
		var ax: float = maxf(gx, x0)
		var bx: float = minf(gx + GRID, x1)
		var gz: float = ceilf(z0 / GRID) * GRID
		while gz > z1 + 0.001:
			var az: float = minf(gz, z0)
			var bz: float = maxf(gz - GRID, z1)
			var whole_z: bool = is_equal_approx(az - bz, GRID)
			if bx - ax > 0.001 and az - bz > 0.001:
				place(parent, full if whole_z else plain, Vector3(ax, y, az), 0, Vector3((bx - ax) / GRID, 1, (az - bz) / GRID))
			gz -= GRID
		gx += GRID


func save(path: String) -> int:
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("BUILD ", path, " err=", err)
	root.free()
	return err
