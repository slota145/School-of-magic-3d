class_name ToonMaterialApplier
extends Node
## Zamienia materiały siatek w celu (domyślnie: rodzic) na shader toon z obrysem.
## Tekstura i kolor są przejmowane z oryginalnego materiału.

@export var target: Node
@export var toon_shader: Shader = preload("res://shaders/toon.gdshader")
@export var outline_shader: Shader = preload("res://shaders/outline.gdshader")
## Materiały (nazwa z importu) rysowane z obu stron: płaty bez grubości w siatkach z AI (peleryny).
@export var double_sided_materials: PackedStringArray = []
@export var double_sided_shader: Shader = preload("res://shaders/toon_double.gdshader")
## Materiały bez obrysu: podszewka i zaślepka mankietu (obrys odwróconych ścianek czerni nadgarstek).
@export var no_outline_materials: PackedStringArray = ["CuffShadow", "CuffCap"]
@export var outline_color: Color = Color(0.07, 0.05, 0.1)
@export_range(0.0, 0.05, 0.0005) var outline_width: float = 0.004
## Mapa normalnych: z materiału albo plik `<tekstura>_normal.png` obok tekstury.
@export_range(0.0, 3.0) var normal_strength: float = 1.0
## Materiały świecące (np. szyby) zostają bez zmian.
@export var keep_emissive: bool = true
@export_group("World variation")
## Szum wielkoskalowy (R jasność, G odcień, B brud) – rozbija powtarzalność tekstur.
@export var macro_noise: Texture2D
@export_range(0.0, 1.0) var macro_strength: float = 0.0
@export var grime_height: float = 0.0
## Światło wypełniające (0..0.5) – rozjaśnia cienie niezależnie od lightmapy.
@export_range(0.0, 0.5) var fill_light: float = 0.0
@export_group("")

var _cache: Dictionary = {}  # BaseMaterial3D -> ShaderMaterial (wspólne dla powtarzanych modeli)


func _ready() -> void:
	apply_all()
	if get_parent().has_signal(&"body_changed"):  # StudentModel.set_body: nowe siatki
		get_parent().connect(&"body_changed", apply_all)


func apply_all() -> void:
	var root: Node = target if target else get_parent()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		_apply(node as MeshInstance3D)


func _apply(mesh_instance: MeshInstance3D) -> void:
	var all_emissive: bool = true
	for i in mesh_instance.mesh.get_surface_count():
		var src: BaseMaterial3D = mesh_instance.get_active_material(i) as BaseMaterial3D
		all_emissive = all_emissive and src != null and src.emission_enabled
		if src == null or (keep_emissive and src.emission_enabled):
			continue
		if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or src.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue  # plamy/naklejki z alfą i tła (unshaded) zostają jak są
		if _cache.has(src):
			mesh_instance.set_surface_override_material(i, _cache[src])
			continue
		var toon: ShaderMaterial = ShaderMaterial.new()
		toon.shader = double_sided_shader if src.resource_name in double_sided_materials else toon_shader
		toon.set_shader_parameter("albedo_texture", src.albedo_texture)
		toon.set_shader_parameter("albedo_color", src.albedo_color)
		var normal: Texture2D = _find_normal(src)
		if normal:
			toon.set_shader_parameter("normal_texture", normal)
			toon.set_shader_parameter("normal_strength", normal_strength)
		if macro_noise:
			toon.set_shader_parameter("macro_noise", macro_noise)
			toon.set_shader_parameter("macro_strength", macro_strength)
		toon.set_shader_parameter("grime_height", grime_height)
		toon.set_shader_parameter("fill_light", fill_light)
		if outline_width > 0.0 and not src.resource_name in no_outline_materials:
			var outline: ShaderMaterial = ShaderMaterial.new()
			outline.shader = outline_shader
			outline.set_shader_parameter("outline_color", outline_color)
			outline.set_shader_parameter("outline_width", outline_width)
			toon.next_pass = outline
		_cache[src] = toon
		mesh_instance.set_surface_override_material(i, toon)
	if all_emissive and keep_emissive:
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # szyby przepuszczają słońce


func _find_normal(src: BaseMaterial3D) -> Texture2D:
	if src.normal_enabled and src.normal_texture:
		return src.normal_texture
	if src.albedo_texture == null or src.albedo_texture.resource_path.is_empty():
		return null
	var path: String = src.albedo_texture.resource_path.get_basename() + "_normal.png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
