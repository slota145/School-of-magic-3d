class_name Outfit
extends RefCounted
## Podmiana tekstury stroju na modelu (toon ShaderMaterial z `albedo_texture`).


## Zamienia `albedo_texture` materiałów, których tekstura ma w ścieżce `match`, na `texture`.
## Materiał jest kopiowany raz (nadpisanie powierzchni), kolejne wywołania podmieniają w kopii.
static func apply(model: Node, texture: Texture2D, match: String) -> int:
	var changed: int = 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat: ShaderMaterial = mi.get_active_material(i) as ShaderMaterial
			if mat == null:
				continue
			var tex: Texture2D = mat.get_shader_parameter("albedo_texture")
			if tex == null or not match in tex.resource_path:
				continue
			if mat.get_meta(&"outfit_copy", false) == false:
				mat = mat.duplicate()
				mat.set_meta(&"outfit_copy", true)
				mi.set_surface_override_material(i, mat)
			mat.set_shader_parameter("albedo_texture", texture)
			changed += 1
	return changed
