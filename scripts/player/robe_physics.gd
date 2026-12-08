class_name RobePhysics
extends Node
## Dodaje SpringBoneSimulator3D do łańcuchów kości szaty + kapsuły kolizji na nogach.

@export var target: Node
@export var chains: PackedStringArray = ["RobeL", "RobeR", "RobeBL", "RobeBR"]
@export var segments: int = 3
@export_range(0.0, 4.0, 0.05) var stiffness: float = 1.2
@export_range(0.0, 1.0, 0.05) var drag: float = 0.5
@export_range(0.0, 4.0, 0.05) var gravity: float = 0.6
@export_range(0.0, 0.2, 0.005) var joint_radius: float = 0.03
@export var leg_bones: PackedStringArray = ["LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg"]
@export_range(0.0, 0.3, 0.005) var leg_radius: float = 0.09


func _ready() -> void:
	var root: Node = target if target else get_parent()
	var found: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		push_warning("RobePhysics: brak Skeleton3D")
		return
	var skeleton: Skeleton3D = found[0]
	var sim: SpringBoneSimulator3D = SpringBoneSimulator3D.new()
	sim.name = "RobeSimulator"
	skeleton.add_child(sim)
	if get_parent().has_signal(&"body_changed"):  # nowe pozycje spoczynkowe kości: symulacja od nowa
		get_parent().connect(&"body_changed", sim.reset)
	sim.set_setting_count(chains.size())
	for i in chains.size():
		sim.set_root_bone_name(i, chains[i] + "1")
		sim.set_end_bone_name(i, "%s%d" % [chains[i], segments])
		sim.set_extend_end_bone(i, true)
		sim.set_end_bone_length(i, 0.15)
		sim.set_stiffness(i, stiffness)
		sim.set_drag(i, drag)
		sim.set_gravity(i, gravity)
		sim.set_radius(i, joint_radius)
		sim.set_enable_all_child_collisions(i, true)
	for bone in leg_bones:
		var capsule: SpringBoneCollisionCapsule3D = SpringBoneCollisionCapsule3D.new()
		sim.add_child(capsule)
		capsule.set_bone_name(bone)
		capsule.set_radius(leg_radius)
		capsule.set_height(0.45)
		capsule.set_position_offset(Vector3(0.0, 0.2, 0.0))
