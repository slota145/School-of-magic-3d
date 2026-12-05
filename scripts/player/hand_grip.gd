class_name HandGrip
extends SkeletonModifier3D
## Zaciska dłoń (palce + kciuk) – np. na różdżce. Obroty wokół osi w układzie kości dłoni
## (+Y = palce, +X = strona kciuka, +Z = wnętrze dłoni). Siła: wbudowane `influence`.
## Kości w kolejności rodzic przed dzieckiem.

@export var hand_bone: StringName = &"RightHand"
@export var bones: PackedStringArray = ["RightFingers1", "RightFingers2", "RightFingers3", "RightThumb1", "RightThumb2"]
@export var axes: PackedVector3Array = [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.UP, Vector3.UP]
@export var angles_deg: PackedFloat32Array = [70.0, 80.0, 50.0, -40.0, -40.0]


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var hand: int = sk.find_bone(hand_bone)
	if hand < 0:
		return
	var rel: Dictionary = {hand: Basis.IDENTITY}  # kość -> obrót względem dłoni (po zgięciu)
	for i in mini(bones.size(), mini(axes.size(), angles_deg.size())):
		var b: int = sk.find_bone(bones[i])
		var parent: int = sk.get_bone_parent(b) if b >= 0 else -1
		if not rel.has(parent):
			continue
		var parent_rel: Basis = rel[parent]
		var axis: Vector3 = (parent_rel.inverse() * axes[i]).normalized()
		var local: Quaternion = Quaternion(axis, deg_to_rad(angles_deg[i])) * sk.get_bone_pose_rotation(b)
		sk.set_bone_pose_rotation(b, local)
		rel[b] = parent_rel * Basis(local)
