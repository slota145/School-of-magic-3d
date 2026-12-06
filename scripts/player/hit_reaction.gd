class_name HitReaction
extends SkeletonModifier3D
## Proceduralna reakcja na trafienie: tułów i głowa odchylają się od uderzenia (sprężyna),
## przy ogłuszeniu postać trzyma pochylenie. Kierunki w przestrzeni szkieletu.

@export var bones: PackedStringArray = ["Spine", "Chest", "UpperChest", "Neck", "Head"]
@export var weights: PackedFloat32Array = [0.25, 0.25, 0.2, 0.15, 0.15]
@export var max_angle_deg: float = 35.0
@export var stiffness: float = 120.0
@export var damping: float = 14.0
@export var knocked_angle_deg: float = 40.0

var _axis: Vector3 = Vector3.RIGHT
var _angle: float = 0.0
var _velocity: float = 0.0
var _target: float = 0.0


## direction: kierunek lotu pocisku (globalny); strength 0..1.
func hit(direction: Vector3, strength: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var local: Vector3 = sk.global_basis.inverse() * direction
	local.y = 0.0
	if local.length_squared() < 0.0001:
		local = Vector3.BACK
	_axis = Vector3.UP.cross(local.normalized()).normalized()  # pochyla górę ciała w stronę lotu
	_velocity += deg_to_rad(max_angle_deg) * clampf(strength, 0.0, 1.0) * 14.0


func set_knocked(value: bool) -> void:
	_target = deg_to_rad(knocked_angle_deg) if value else 0.0


func _process(delta: float) -> void:
	var accel: float = (_target - _angle) * stiffness - _velocity * damping
	_velocity += accel * delta
	_angle = clampf(_angle + _velocity * delta, -deg_to_rad(max_angle_deg), deg_to_rad(max_angle_deg) * 1.5)


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or absf(_angle) < 0.0005:
		return
	var solved: Dictionary = {}
	for i in mini(bones.size(), weights.size()):
		var b: int = sk.find_bone(bones[i])
		if b < 0:
			continue
		var parent: int = sk.get_bone_parent(b)
		var parent_basis: Basis = solved.get(parent, sk.get_bone_global_pose(parent).basis.orthonormalized())
		var current: Basis = parent_basis * Basis(sk.get_bone_pose_rotation(b))
		var new_global: Basis = Basis(_axis, _angle * weights[i]) * current
		solved[b] = new_global
		sk.set_bone_pose_rotation(b, (parent_basis.inverse() * new_global).get_rotation_quaternion())
