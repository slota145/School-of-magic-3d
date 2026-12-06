class_name WandArmPose
extends SkeletonModifier3D
## Poza ręki z różdżką na animacji ciała: każda kość kierowana osią `axes[i]` w kierunek `directions[i]`
## (przestrzeń modelu: +Z przód, +X lewa strona postaci; obracane razem z klatką).
## Dla dłoni oś = oś różdżki w dłoni, więc kierunek dotyczy różdżki.
## Celowanie (`aim_weight` > 0): kości kierują się na `aim_point` (globalnie), z odchyleniem `wiggle` (rad).

@export var reference_bone: StringName = &"UpperChest"
@export var bones: PackedStringArray = ["RightUpperArm", "RightLowerArm", "RightHand"]
@export var directions: PackedVector3Array = [
	Vector3(-0.12, -0.97, 0.15), Vector3(0.15, -0.4, 0.9), Vector3(0.15, -0.12, 1.0)]
@export var axes: PackedVector3Array = [Vector3.UP, Vector3.UP, Vector3.UP]
## Jak mocno każda kość podąża za celem (ramię mniej, przedramię i różdżka w pełni).
@export var aim_influence: PackedFloat32Array = [0.45, 0.9, 1.0]
@export_range(0.0, 1.0, 0.01) var aim_weight: float = 0.0

var aim_point: Vector3 = Vector3.ZERO
var wiggle: Vector2 = Vector2.ZERO  # x = odchylenie w bok, y = w górę


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var ref: int = sk.find_bone(reference_bone)
	if ref < 0:
		return
	var ref_rot: Basis = sk.get_bone_global_pose(ref).basis.orthonormalized() \
		* sk.get_bone_global_rest(ref).basis.orthonormalized().inverse()
	var target: Vector3 = sk.global_transform.affine_inverse() * aim_point
	var solved: Dictionary = {}  # bone -> [baza, pozycja]; globalne pozy w skeletonie są nieaktualne w trakcie
	for i in mini(bones.size(), directions.size()):
		var b: int = sk.find_bone(bones[i])
		if b < 0:
			continue
		var parent: int = sk.get_bone_parent(b)
		var parent_pose: Transform3D = sk.get_bone_global_pose(parent)
		var parent_basis: Basis = solved[parent][0] if solved.has(parent) else parent_pose.basis.orthonormalized()
		var parent_pos: Vector3 = solved[parent][1] if solved.has(parent) else parent_pose.origin
		var pos: Vector3 = parent_pos + parent_basis * sk.get_bone_pose_position(b)
		var current: Basis = parent_basis * Basis(sk.get_bone_pose_rotation(b))
		var target_dir: Vector3 = (ref_rot * directions[i]).normalized()
		if aim_weight > 0.0 and i < aim_influence.size():
			var to_target: Vector3 = _wiggled(target - pos)
			if to_target.length_squared() > 0.0001:
				target_dir = target_dir.slerp(to_target.normalized(), aim_weight * aim_influence[i])
		var axis: Vector3 = axes[i] if i < axes.size() else Vector3.UP
		var arc: Quaternion = Quaternion((current * axis).normalized(), target_dir)
		var new_global: Basis = (Basis(arc) * current).orthonormalized()
		solved[b] = [new_global, pos]
		sk.set_bone_pose_rotation(b, (parent_basis.inverse() * new_global).get_rotation_quaternion())


func _wiggled(dir: Vector3) -> Vector3:
	if wiggle == Vector2.ZERO:
		return dir
	var side: Vector3 = Vector3.UP.cross(dir).normalized()
	return dir.rotated(Vector3.UP, wiggle.x).rotated(side, -wiggle.y) if side != Vector3.ZERO else dir
