class_name PourStream
extends Node3D
## Wygląd nalewania: cienki strumień od dzióbka do celu albo pojedyncze spadające krople.
## Węzeł działa w przestrzeni świata (top_level).

@export var radius: float = 0.004
@export var drop_radius: float = 0.006
@export var drop_time: float = 0.25

var _jet: MeshInstance3D
var _mat: StandardMaterial3D
var _drop_mesh: SphereMesh


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 0.7
	cyl.height = 1.0
	cyl.radial_segments = 8
	cyl.material = _mat
	_jet = MeshInstance3D.new()
	_jet.mesh = cyl
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jet.visible = false
	add_child(_jet)
	_drop_mesh = SphereMesh.new()
	_drop_mesh.radius = drop_radius
	_drop_mesh.height = drop_radius * 2.6
	_drop_mesh.radial_segments = 8
	_drop_mesh.rings = 4
	_drop_mesh.material = _mat


## Ciągły strumień (co klatkę podczas nalewania).
func flow(from: Vector3, to: Vector3, color: Color) -> void:
	_mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	var length: float = maxf(from.distance_to(to), 0.01)
	_jet.visible = true
	_jet.global_position = (from + to) * 0.5
	_jet.scale = Vector3(1.0, length, 1.0)


## Jedna kropla spadająca od `from` do `to`.
func drop(from: Vector3, to: Vector3, color: Color) -> void:
	_mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	var d: MeshInstance3D = MeshInstance3D.new()
	d.mesh = _drop_mesh
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	d.global_position = from
	var t: Tween = d.create_tween()
	t.tween_property(d, "global_position", to, drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(d.queue_free)


func stop() -> void:
	_jet.visible = false
