class_name BrewKnobFace
extends Node3D
## Nieruchoma tarcza wokół pokrętła ognia: łuk kropek od zimnych (małe, niebieskie) do gorących
## (duże, czerwone) oraz mały płomień na początku skali i duży na końcu. Oś pokrętła = lokalne +Z.

## Pokrętło, którego skalę rysuje (kąty startu i zakresu).
@export var knob: BrewKnob
@export var ring_radius: float = 0.036
@export var dot_count: int = 9
@export var dot_size_min: float = 0.0025
@export var dot_size_max: float = 0.0055
@export var cold_color: Color = Color(0.3, 0.6, 1.0)
@export var hot_color: Color = Color(1.0, 0.25, 0.1)
@export var icon: Texture2D = preload("res://assets/textures/brewing/flame_icon.png")
@export var icon_radius: float = 0.056
@export var icon_size_small: float = 0.011
@export var icon_size_big: float = 0.024


func _ready() -> void:
	for i in dot_count:
		var t: float = float(i) / float(dot_count - 1)
		var r: float = lerpf(dot_size_min, dot_size_max, t)
		var mesh: SphereMesh = SphereMesh.new()
		mesh.radius = r
		mesh.height = r * 2.0
		_add_mesh(mesh, _unshaded(cold_color.lerp(hot_color, t)), _point(t, ring_radius))
	_add_icon(0.0, icon_size_small)
	_add_icon(1.0, icon_size_big)


## Punkt na okręgu dla poziomu t (0 = góra, rośnie zgodnie z zegarem).
func _point(t: float, radius: float) -> Vector3:
	var a: float = deg_to_rad(knob.start_angle_deg + knob.max_angle_deg * t)
	return Vector3(sin(a), cos(a), 0.0) * radius


func _add_icon(t: float, size: float) -> void:
	var s: Sprite3D = Sprite3D.new()
	s.texture = icon
	s.pixel_size = size / float(icon.get_height())
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.position = _point(t, icon_radius)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


func _add_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _unshaded(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m
