class_name WandHolder
extends Node
## Trzyma różdżkę: za pasem (schowana) albo w dłoni z pozą ręki (WandArmPose) i zaciśniętą dłonią (HandGrip). Steruje poświatą końcówki.

@export var target: Node
@export var wand_scene: PackedScene = preload("res://scenes/items/wand.tscn")
@export var hand_bone: StringName = &"RightHand"
## Chwyt w przestrzeni kości dłoni: +Y = palce, +X = kciuk, +Z = wnętrze dłoni.
@export var grip_offset: Vector3 = Vector3(0.027, 0.069, 0.031)  # środek otworu pięści
@export var grip_rotation_deg: Vector3 = Vector3(0.0, 0.0, -99.0)  # wzdłuż otworu pięści, wychodzi przy kciuku
@export var belt_bone: StringName = &"Hips"
@export var belt_offset: Vector3 = Vector3(-0.07, 0.03, 0.15)  # +X = lewa strona postaci, +Z = przód
@export var belt_rotation_deg: Vector3 = Vector3(205.0, 0.0, -30.0)
@export var drawn: bool = false
@export var draw_time: float = 0.25
@export_range(0.0, 1.0, 0.01) var pose_weight: float = 1.0:
	set = set_pose_weight

var _pose: WandArmPose
var _grip: HandGrip
var _wand: Node3D
var _hand: BoneAttachment3D
var _belt: BoneAttachment3D
var _tween: Tween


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
	_grip = HandGrip.new()
	_grip.name = "HandGrip"
	skeleton.add_child(_grip)
	skeleton.move_child(_grip, 1)
	_grip.influence = 1.0 if drawn else 0.0
	_hand = _make_attachment(skeleton, "WandHandAttachment", hand_bone)
	_belt = _make_attachment(skeleton, "WandBeltAttachment", belt_bone)
	_wand = wand_scene.instantiate()
	_place(drawn)
	_pose.influence = pose_weight if drawn else 0.0
	var axes: PackedVector3Array = _pose.axes
	axes[axes.size() - 1] = Basis.from_euler(grip_rotation_deg * PI / 180.0) * Vector3.UP  # oś różdżki w dłoni
	_pose.axes = axes


## Kierunki kości ręki z różdżką (WandArmPose.directions), np. uniesiona ręka na siedząco.
func get_arm_directions() -> PackedVector3Array:
	return _pose.directions


func set_arm_directions(dirs: PackedVector3Array) -> void:
	_pose.directions = dirs


func set_drawn(value: bool) -> void:
	drawn = value
	if _wand == null:
		return
	if not value:
		stop_tip_glow()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if value:
		_place(true)
		_tween.tween_property(_pose, "influence", pose_weight, draw_time)
		_tween.parallel().tween_property(_grip, "influence", 1.0, draw_time)
	else:
		_tween.tween_property(_pose, "influence", 0.0, draw_time)
		_tween.parallel().tween_property(_grip, "influence", 0.0, draw_time)
		_tween.tween_callback(_place.bind(false))


func start_tip_glow() -> void:
	if drawn:
		_set_glow(true)


func stop_tip_glow() -> void:
	_set_glow(false)


## Celowanie różdżką: weight 0..1, point globalnie, wiggle = drobne odchylenie (rad).
func set_aim(weight: float, point: Vector3, wiggle: Vector2) -> void:
	if _pose:
		_pose.aim_weight = weight if drawn else 0.0
		_pose.aim_point = point
		_pose.wiggle = wiggle


func set_pose_weight(value: float) -> void:
	pose_weight = value
	if _pose and drawn:
		_pose.influence = value


func set_wand_visible(value: bool) -> void:
	if _wand:
		_wand.visible = value


func _make_attachment(skeleton: Skeleton3D, node_name: String, bone: StringName) -> BoneAttachment3D:
	var a: BoneAttachment3D = BoneAttachment3D.new()
	a.name = node_name
	a.bone_name = bone
	skeleton.add_child(a)
	return a


func _place(in_hand: bool) -> void:
	var parent: Node3D = _hand if in_hand else _belt
	if _wand.get_parent():
		_wand.reparent(parent, false)
	else:
		parent.add_child(_wand)
	_wand.position = grip_offset if in_hand else belt_offset
	_wand.rotation_degrees = grip_rotation_deg if in_hand else belt_rotation_deg


func _set_glow(value: bool) -> void:
	var glow: Node = _wand.get_node_or_null("TipGlow") if _wand else null
	if glow and glow.has_method("set_glowing"):
		glow.call("set_glowing", value)
