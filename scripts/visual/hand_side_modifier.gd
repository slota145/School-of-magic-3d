class_name HandSideModifier
extends SkeletonModifier3D
## Po animacji obraca opuszczone dłonie kciukiem do przodu (wnętrze do uda): animacje Mixamo
## kierują je wnętrzem do kamery. Skręt dzielony między przedramię i dłoń; uniesionych rąk nie rusza.

## Które ręce (gracz: tylko lewa, prawa trzyma różdżkę).
@export var sides: PackedStringArray = ["Left", "Right"]
@export_range(0.0, 1.0, 0.05) var forearm_share: float = 0.4
@export_range(0.0, 120.0, 1.0) var max_angle_deg: float = 90.0
## Dodatkowy skręt ponad pozę spoczynkową (ujemny = wnętrze dłoni bardziej do uda).
@export_range(-60.0, 60.0, 1.0) var extra_angle_deg: float = -25.0
## Od jakiego opuszczenia przedramienia (cos kąta do pionu) skręt zaczyna i kiedy działa w pełni.
@export var down_start: float = 0.5
@export var down_full: float = 0.85


func _process_modification() -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel == null:
		return
	for side in sides:
		_turn_hand(skel, side)


func _turn_hand(skel: Skeleton3D, side: String) -> void:
	var lower: int = skel.find_bone(side + "LowerArm")
	var hand: int = skel.find_bone(side + "Hand")
	var fingers: int = skel.find_bone(side + "Fingers1")
	var thumb: int = skel.find_bone(side + "Thumb1")
	if lower < 0 or hand < 0 or fingers < 0 or thumb < 0:
		return
	var axis: Vector3 = _axis(skel, hand, fingers, false)
	var weight: float = smoothstep(down_start, down_full, axis.dot(Vector3.DOWN))
	if weight <= 0.0:
		return
	# cel: kąt kciuka względem przodu taki jak w pozie spoczynkowej (tam dłonie są bokiem)
	var angle: float = _thumb_angle(skel, hand, thumb, _axis(skel, hand, fingers, true), true) - _thumb_angle(skel, hand, thumb, axis, false)
	angle = wrapf(angle, -PI, PI) + deg_to_rad(extra_angle_deg) * (-1.0 if side == "Left" else 1.0)
	angle = clampf(angle, -deg_to_rad(max_angle_deg), deg_to_rad(max_angle_deg)) * weight * influence
	_rotate_bone(skel, lower, angle * forearm_share)
	_rotate_bone(skel, hand, angle * (1.0 - forearm_share))


func _pos(skel: Skeleton3D, bone: int, rest: bool) -> Vector3:
	return skel.get_bone_global_rest(bone).origin if rest else skel.get_bone_global_pose(bone).origin


func _axis(skel: Skeleton3D, hand: int, fingers: int, rest: bool) -> Vector3:
	return (_pos(skel, fingers, rest) - _pos(skel, hand, rest)).normalized()


## Kąt (wokół osi dłoni) od przodu postaci (+Z) do kierunku nasady kciuka.
func _thumb_angle(skel: Skeleton3D, hand: int, thumb: int, axis: Vector3, rest: bool) -> float:
	var t: Vector3 = (_pos(skel, thumb, rest) - _pos(skel, hand, rest)).slide(axis)
	return Vector3.BACK.slide(axis).signed_angle_to(t, axis)


## Obrót kości wokół jej własnej osi (kierunek do pierwszego dziecka) o kąt w przestrzeni szkieletu.
func _rotate_bone(skel: Skeleton3D, bone: int, angle: float) -> void:
	var g: Transform3D = skel.get_bone_global_pose(bone)
	var kids: PackedInt32Array = skel.get_bone_children(bone)
	if kids.is_empty():
		return
	var axis: Vector3 = (skel.get_bone_global_pose(kids[0]).origin - g.origin).normalized()
	var parent: int = skel.get_bone_parent(bone)
	var pb: Basis = skel.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var nb: Basis = Basis(axis, angle) * g.basis
	skel.set_bone_pose_rotation(bone, (pb.inverse() * nb).get_rotation_quaternion())
