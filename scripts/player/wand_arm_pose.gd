class_name WandArmPose
extends SkeletonModifier3D
## Nadpisuje kierunki kości ręki (poza trzymania różdżki) na animacji ciała.
## Kierunki w przestrzeni modelu (+Z przód, +X lewa strona postaci), obracane razem z klatką.
## Płynność włączania: wbudowane `influence`.

@export var reference_bone: StringName = &"UpperChest"
@export var bones: PackedStringArray = ["RightUpperArm", "RightLowerArm", "RightHand"]
@export var directions: PackedVector3Array = [
	Vector3(-0.12, -0.97, 0.15), Vector3(0.15, -0.4, 0.9), Vector3(0.15, -0.12, 1.0)]


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var ref: int = sk.find_bone(reference_bone)
	if ref < 0:
		return
	var ref_rot: Basis = sk.get_bone_global_pose(ref).basis.orthonormalized() \
		* sk.get_bone_global_rest(ref).basis.orthonormalized().inverse()
	var solved: Dictionary = {}  # bone -> nowa globalna baza (globalne pozy w skeletonie są nieaktualne w trakcie)
	for i in mini(bones.size(), directions.size()):
		var b: int = sk.find_bone(bones[i])
		if b < 0:
			continue
		var parent: int = sk.get_bone_parent(b)
		var parent_basis: Basis = solved.get(parent, sk.get_bone_global_pose(parent).basis.orthonormalized())
		var current: Basis = parent_basis * Basis(sk.get_bone_pose_rotation(b))
		var target_dir: Vector3 = (ref_rot * directions[i]).normalized()
		var arc: Quaternion = Quaternion(current.y.normalized(), target_dir)
		var new_global: Basis = (Basis(arc) * current).orthonormalized()
		solved[b] = new_global
		sk.set_bone_pose_rotation(b, (parent_basis.inverse() * new_global).get_rotation_quaternion())
