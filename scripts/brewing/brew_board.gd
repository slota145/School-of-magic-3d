class_name BrewBoard
extends BrewContainer
## Deska do krojenia: mieści jeden składnik, ułożony wzdłuż osi X deski. Nóż tnie go w poprzek (`cut_at`);
## linie pomocnicze pokazują równy podział na `guide_pieces` kawałków.

## Wysokość blatu deski (lokalnie).
@export var surface_height: float = 0.022
## Najkrótszy kawałek (ułamek długości składnika).
@export var min_piece: float = 0.08
@export var guide_color: Color = Color(0.15, 0.08, 0.04, 0.8)

var guide_pieces: int = 0:
	set(value):
		guide_pieces = value
		_update_guides()

var _guides: Node3D
var _guide_mat: StandardMaterial3D


func _ready() -> void:
	super._ready()
	_guides = Node3D.new()
	add_child(_guides)
	_guide_mat = StandardMaterial3D.new()
	_guide_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_guide_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_guide_mat.albedo_color = guide_color


func hover_text() -> String:
	if contents.is_empty():
		return "Deska (pusta) – połóż składnik i pokrój go nożem"
	return "Deska: %s (kawałki: %d) – przenieś nad kociołek, by wsypać" % [content_names(), contents[0].visual.cuts.size() + 1]


## Cięcie w miejscu ostrza (globalnie); true, gdy przecięło składnik.
func cut_at(blade: Vector3) -> bool:
	_squash(0.02)
	if contents.is_empty() or contents[0].get_parent() != contents_root:
		return false
	var visual: IngredientVisual = contents[0].visual
	if not visual.add_cut(visual.t_at(blade), min_piece):
		return false
	_update_guides()
	return true


func _spot_for(_item: PickableIngredient) -> Vector3:
	return global_transform * Vector3(0.0, surface_height, 0.0)


func _on_item_settled(item: PickableIngredient) -> void:
	item.visual.lay_along(global_basis.x)
	_update_guides()


func _contents_updated() -> void:
	_update_guides()
	super._contents_updated()


func _update_guides() -> void:
	if _guides == null:
		return
	for child in _guides.get_children():
		child.queue_free()
	if guide_pieces < 2 or contents.is_empty() or contents[0].get_parent() != contents_root:
		return
	var visual: IngredientVisual = contents[0].visual
	var line: BoxMesh = BoxMesh.new()
	line.size = Vector3(0.003, 0.002, 0.08)
	for k in range(1, guide_pieces):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = line
		mi.material_override = _guide_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_guides.add_child(mi)
		var local: Vector3 = global_transform.affine_inverse() * visual.point_at(float(k) / guide_pieces)
		mi.position = Vector3(local.x, surface_height + 0.001, 0.0)
