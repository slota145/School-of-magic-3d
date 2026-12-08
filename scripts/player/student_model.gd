class_name StudentModel
extends Node3D
## Wizualna warstwa ucznia: odtwarza animacje z płynnym przejściem.

signal animation_finished(anim_name: StringName)
signal body_changed

@export var default_animation: StringName = &"basic/idle"
@export_range(0.0, 1.0, 0.01) var blend_time: float = 0.2

var _body: PackedScene

@onready var _anim: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_anim.animation_finished.connect(animation_finished.emit)
	play(default_animation)


func play(anim_name: StringName, blend: float = -1.0, from_time: float = -1.0) -> void:
	if _anim.current_animation == anim_name and from_time < 0.0:
		return
	_anim.play(anim_name, blend_time if blend < 0.0 else blend)
	if from_time >= 0.0:
		_anim.seek(from_time, true)


func get_animation_position() -> float:
	return _anim.current_animation_position


func seek(time: float) -> void:
	_anim.seek(time, true)


## Zakłada inną postać (GLB z tym samym szkieletem rig_student, np. ucznia z AI): siatki i pozycje
## spoczynkowe kości przechodzą do istniejącego szkieletu, więc wszystko, co się do niego podpina
## (różdżka, fizyka szaty, reakcje na trafienie, kroki), zostaje.
func body() -> PackedScene:
	return _body


func set_body(scene: PackedScene) -> bool:
	var skel: Skeleton3D = _skeleton(self)
	if scene == null or skel == null or scene == _body:
		return false
	var src: Node = scene.instantiate()
	var src_skel: Skeleton3D = _skeleton(src)
	if src_skel == null:
		src.free()
		return false
	for i in skel.get_bone_count():
		var j: int = src_skel.find_bone(skel.get_bone_name(i))
		if j >= 0:
			skel.set_bone_rest(i, src_skel.get_bone_rest(j))
	skel.reset_bone_poses()
	for mi in skel.get_children():
		if mi is MeshInstance3D:
			skel.remove_child(mi)
			mi.queue_free()
	for mi in src_skel.find_children("*", "MeshInstance3D", false, false):
		mi.owner = null
		mi.reparent(skel, false)
		(mi as MeshInstance3D).skeleton = NodePath("..")
	src.free()
	_body = scene
	body_changed.emit()
	return true


static func _skeleton(root: Node) -> Skeleton3D:
	var found: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null
