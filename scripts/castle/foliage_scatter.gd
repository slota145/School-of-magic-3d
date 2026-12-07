class_name FoliageScatter
extends MultiMeshInstance3D
## Rozsiane rośliny (trawa, kwiaty): MultiMesh budowany przy starcie z zapisanych miejsc.
## (Generator headless nie potrafi zapisać bufora MultiMesh, więc w scenie są tylko dane.)

@export var plant_mesh: Mesh
## Po 5 liczb na roślinę: x, y, z, obrót wokół Y (rad), skala.
@export var spots: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = plant_mesh
	mm.instance_count = spots.size() / 5
	for i in mm.instance_count:
		var k: int = i * 5
		var basis: Basis = Basis(Vector3.UP, spots[k + 3]).scaled(Vector3.ONE * spots[k + 4])
		mm.set_instance_transform(i, Transform3D(basis, Vector3(spots[k], spots[k + 1], spots[k + 2])))
	multimesh = mm


func count() -> int:
	return spots.size() / 5
