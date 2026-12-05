class_name BrewRecipeBook
extends StationItem
## Księga z przepisem: strony to tekstura z SubViewport (lewa: przepis i lista kroków,
## prawa: bieżący krok dużymi literami). Kliknięcie prosi o przybliżenie kamery (`zoom_toggled`).

signal zoom_toggled

const INK: Color = Color(0.1, 0.05, 0.02)
const FADED: Color = Color(0.4, 0.34, 0.28)
const ACCENT: Color = Color(0.5, 0.06, 0.03)

## Rozmiar jednej strony (m), środek strony od grzbietu (m), wysokość i nachylenie strony.
@export var page_size: Vector2 = Vector2(0.19, 0.27)
@export var page_center_x: float = 0.113
@export var page_height: float = 0.0425
@export var page_slope_deg: float = 4.6
@export var texture_size: Vector2i = Vector2i(1024, 728)

var _viewport: SubViewport
var _left: RichTextLabel
var _right: RichTextLabel


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(page_center_x * 4.0, 0.06, page_size.y)
	shape.shape = box
	shape.position.y = 0.03
	add_child(shape)
	_viewport = SubViewport.new()
	_viewport.size = texture_size
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	var half: int = texture_size.x / 2
	_left = _page_label(Rect2(36, 30, half - 60, texture_size.y - 60), 26)
	_right = _page_label(Rect2(half + 30, 30, half - 60, texture_size.y - 60), 40)
	var tex: ViewportTexture = _viewport.get_texture()
	_add_page(tex, -1.0)
	_add_page(tex, 1.0)


func grab(_item_parent: Node3D) -> StationItem:
	zoom_toggled.emit()
	return null


func hover_text() -> String:
	return "Księga przepisów – kliknij, by przybliżyć / oddalić"


## Odświeża strony: `status` to tekst pod bieżącym krokiem (postęp), `finished` / `ruined` – koniec.
func show_state(recipe: PotionRecipe, step_index: int, status: String, finished: bool, ruined: bool) -> void:
	var t: String = "[center][font_size=40][color=#%s]%s[/color][/font_size][/center]\n" % [ACCENT.to_html(false), recipe.display_name]
	t += "[i]%s[/i]\n\n" % recipe.description
	for i in recipe.steps.size():
		var line: String = "%d. %s" % [i + 1, recipe.steps[i].describe()]
		if i < step_index or finished:
			t += "[color=#%s][s]%s[/s][/color]\n" % [FADED.to_html(false), line]
		elif i == step_index and not ruined:
			t += "[b][color=#%s]» %s[/color][/b]\n" % [ACCENT.to_html(false), line]
		else:
			t += line + "\n"
	_left.text = t
	var r: String
	if ruined:
		r = "[center][color=#%s]Mikstura zepsuta![/color][/center]\n\n%s" % [ACCENT.to_html(false), status]
	elif finished:
		r = "[center]Gotowe![/center]\n\n%s" % status
	else:
		r = "[center][color=#%s]Krok %d z %d[/color][/center]\n\n%s\n\n[font_size=34]%s[/font_size]" % [
			ACCENT.to_html(false), step_index + 1, recipe.steps.size(), recipe.steps[step_index].describe(), status]
	_right.text = r
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _page_label(rect: Rect2, font_size: int) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = false
	label.scroll_active = false
	label.position = rect.position
	label.size = rect.size
	label.add_theme_color_override(&"default_color", INK)
	for key in [&"normal_font_size", &"bold_font_size", &"italics_font_size"]:
		label.add_theme_font_size_override(key, font_size)
	_viewport.add_child(label)
	return label


func _add_page(tex: ViewportTexture, side: float) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = page_size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(0.5, 1.0, 1.0)
	mat.uv1_offset = Vector3(0.5 if side > 0.0 else 0.0, 0.0, 0.0)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(side * page_center_x, page_height + 0.0015, 0.0)
	mi.rotation.z = side * deg_to_rad(page_slope_deg)
	add_child(mi)
