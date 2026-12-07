class_name HouseTint
extends Node
## Barwi tkaniny (materiały o nazwach z `material_names`, np. z kitu dormitorium) kolorem domu gracza
## (GameState). Działa po ToonMaterialApplier; zmiana domu odświeża kolor.

@export var target: Node
@export var material_names: PackedStringArray = ["HouseFabric", "HouseBanner"]
## Kolor, gdy dom nie jest jeszcze wybrany.
@export var fallback_color: Color = Color(0.55, 0.5, 0.6)

var _tinted: Dictionary = {}  # materiał źródłowy -> kopia z kolorem (wspólna dla powtórzeń)


func _ready() -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state:
		state.house_chosen.connect(func(h: HouseData) -> void: apply(h.robe_color))
	apply.call_deferred(current_color())


func current_color() -> Color:
	var state: Node = get_node_or_null(^"/root/GameState")
	var h: HouseData = state.house() if state else null
	return h.robe_color if h else fallback_color


func apply(color: Color) -> void:
	var root: Node = target if target else get_parent()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			if src == null or not src.resource_name in material_names:
				continue
			if not _tinted.has(src):
				_tinted[src] = mi.get_active_material(i).duplicate()
				mi.set_surface_override_material(i, _tinted[src])
			elif mi.get_surface_override_material(i) != _tinted[src]:
				mi.set_surface_override_material(i, _tinted[src])
			_set_color(_tinted[src], color)


func _set_color(mat: Material, color: Color) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("albedo_color", color)
	elif mat is BaseMaterial3D:
		(mat as BaseMaterial3D).albedo_color = color
