class_name LightningBolt
extends MeshInstance3D
## Poszarpana błyskawica (ImmediateMesh): główny kanał z przemieszczeniem punktów środkowych
## i kilka odgałęzień; wstęgi zwrócone do kamery, addytywnie. `regenerate()` = nowy kształt (migotanie).

@export var color: Color = Color(0.75, 0.85, 1.0)
@export var width: float = 0.3
@export var jitter: float = 0.18  # względem długości odcinka
@export var depth: int = 6
@export var branches: int = 3

var from: Vector3
var to: Vector3

var _im: ImmediateMesh = ImmediateMesh.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _strip_texture()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


func regenerate(alpha: float = 1.0) -> void:
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var main: PackedVector3Array = _path(from, to, depth)
	_ribbon(main, width * 3.5, Color(color, alpha * 0.22))  # poświata
	_ribbon(main, width, Color(color, alpha))
	_ribbon(main, width * 0.35, Color(1, 1, 1, alpha))  # jasny rdzeń
	for i in branches:
		var k: int = _rng.randi_range(main.size() / 5, main.size() * 3 / 4)
		var start: Vector3 = main[k]
		var len: float = from.distance_to(to) * _rng.randf_range(0.12, 0.3)
		var dir: Vector3 = ((to - from).normalized() + _rand_dir() * 0.9).normalized()
		_ribbon(_path(start, start + dir * len, depth - 2), width * 0.45, Color(color, alpha * 0.7))
	_im.surface_end()


func _path(a: Vector3, b: Vector3, levels: int) -> PackedVector3Array:
	var pts: PackedVector3Array = [a, b]
	var amp: float = a.distance_to(b) * jitter
	for l in levels:
		var next: PackedVector3Array = []
		for i in pts.size() - 1:
			next.append(pts[i])
			var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5
			var axis: Vector3 = (pts[i + 1] - pts[i]).normalized()
			var off: Vector3 = _rand_dir()
			off = (off - axis * off.dot(axis)).normalized()
			next.append(mid + off * amp * _rng.randf_range(0.3, 1.0))
		next.append(pts[pts.size() - 1])
		pts = next
		amp *= 0.5
	return pts


func _ribbon(pts: PackedVector3Array, w: float, c: Color) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye: Vector3 = cam.global_position if cam else global_position + Vector3(0, 0, 10)
	var inv: Transform3D = global_transform.affine_inverse()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var side: Vector3 = (b - a).cross(eye - a).normalized() * w * 0.5
		var t: float = 1.0 - float(i) / pts.size() * 0.4  # lekko cieńsza ku końcowi
		var s: Vector3 = side * t
		var quad: Array[Vector3] = [a - s, a + s, b + s, b - s]
		var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for idx in [0, 1, 2, 0, 2, 3]:
			_im.surface_set_color(c)
			_im.surface_set_uv(uvs[idx])
			_im.surface_add_vertex(inv * quad[idx])


func _rand_dir() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()


## Poprzeczny gradient wstęgi: jasny środek, miękkie brzegi.
static func _strip_texture() -> Texture2D:
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 4
	return t
