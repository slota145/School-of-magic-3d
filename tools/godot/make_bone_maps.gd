# Tworzy BoneMap (profil humanoidalny Godota) dla rigu ucznia i dla Mixamo.
# Użycie: godot --headless -s tools/godot/make_bone_maps.gd
extends SceneTree

const BODY: Array[String] = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]
const SIDE: Array[String] = ["Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot", "Toes"]
const MIXAMO_BODY: Dictionary = {"Hips": "Hips", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head"}
const MIXAMO_SIDE: Dictionary = {"Shoulder": "Shoulder", "UpperArm": "Arm", "LowerArm": "ForeArm", "Hand": "Hand",
	"UpperLeg": "UpLeg", "LowerLeg": "Leg", "Foot": "Foot", "Toes": "ToeBase"}
const MIXAMO_FINGERS: Dictionary = {"Thumb": ["Metacarpal", "Proximal", "Distal"], "Index": ["Proximal", "Intermediate", "Distal"],
	"Middle": ["Proximal", "Intermediate", "Distal"], "Ring": ["Proximal", "Intermediate", "Distal"], "Little": ["Proximal", "Intermediate", "Distal"]}


func _init() -> void:
	var student: BoneMap = _new_map()
	var mixamo: BoneMap = _new_map()
	for b in BODY:
		student.set_skeleton_bone_name(b, b)
		mixamo.set_skeleton_bone_name(b, "mixamorig_" + MIXAMO_BODY[b])
	for side in ["Left", "Right"]:
		for b in SIDE:
			student.set_skeleton_bone_name(side + b, side + b)
			mixamo.set_skeleton_bone_name(side + b, "mixamorig_" + side + MIXAMO_SIDE[b])
		for f in MIXAMO_FINGERS:
			var mix_name: String = "Pinky" if f == "Little" else f
			for i in 3:
				mixamo.set_skeleton_bone_name(side + f + MIXAMO_FINGERS[f][i], "mixamorig_%sHand%s%d" % [side, mix_name, i + 1])
	ResourceSaver.save(student, "res://assets/models/student/student_bone_map.tres")
	ResourceSaver.save(mixamo, "res://assets/animations/mixamo_bone_map.tres")
	print("BONEMAPS_OK")
	quit()


func _new_map() -> BoneMap:
	var m: BoneMap = BoneMap.new()
	m.profile = SkeletonProfileHumanoid.new()
	return m
