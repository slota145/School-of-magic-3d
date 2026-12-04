class_name WandHolder
extends Node
## Przypina różdżkę do dłoni i dodaje pozę ręki (WandArmPose) do szkieletu celu.

@export var target: Node
@export var wand_scene: PackedScene = preload("res://scenes/items/wand.tscn")
@export var hand_bone: StringName = &"RightHand"
@export var grip_offset: Vector3 = Vector3(0.0, 0.08, 0.0)
@export var grip_rotation_deg: Vector3 = Vector3.ZERO
@export_range(0.0, 1.0, 0.01) var pose_weight: float = 1.0:
	set = set_pose_weight

var _pose: WandArmPose
var _wand: Node3D


func _ready() -> void:
	var root: Node = target if target else get_parent()
	var found: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		push_warning("WandHolder: brak Skeleton3D")
		return
	var skeleton: Skeleton3D = found[0]
	_pose = WandArmPose.new()
	_pose.name = "WandArmPose"
	skeleton.add_child(_pose)
	skeleton.move_child(_pose, 0)  # przed fizyką szaty
	_pose.influence = pose_weight
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = "WandAttachment"
	attachment.bone_name = hand_bone
	skeleton.add_child(attachment)
	_wand = wand_scene.instantiate()
	_wand.position = grip_offset
	_wand.rotation_degrees = grip_rotation_deg
	attachment.add_child(_wand)


func set_pose_weight(value: float) -> void:
	pose_weight = value
	if _pose:
		_pose.influence = value


func set_wand_visible(value: bool) -> void:
	if _wand:
		_wand.visible = value
