# Prosta różdżka low-poly wzdłuż osi +Y (glTF); punkt chwytu w (0,0,0).
# Użycie: blender -b -P make_wand.py -- <out.glb>
import sys
import bpy

out: str = sys.argv[sys.argv.index("--") + 1:][0]
LENGTH: float = 0.34
GRIP_BACK: float = 0.07  # ile różdżki wystaje za dłoń


def mat(name: str, rgb: tuple, rough: float = 0.7):
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	bsdf = m.node_tree.nodes["Principled BSDF"]
	bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
	bsdf.inputs["Roughness"].default_value = rough
	return m


def part(op, mat_obj, loc_z: float, **kw):
	op(location=(0, 0, loc_z), **kw)
	o = bpy.context.active_object
	o.data.materials.append(mat_obj)
	bpy.ops.object.shade_smooth()
	return o


bpy.ops.wm.read_factory_settings(use_empty=True)
wood = mat("WandWood", (0.16, 0.08, 0.035))
handle = mat("WandHandle", (0.06, 0.03, 0.02))
silver = mat("WandSilver", (0.75, 0.77, 0.82), 0.3)
gem = mat("WandGem", (0.45, 0.15, 0.75), 0.2)

# Blender Z = glTF Y; z=0 to punkt chwytu
shaft_len: float = LENGTH - 0.1
parts = [
	part(bpy.ops.mesh.primitive_cone_add, wood, 0.03 + shaft_len / 2, vertices=10, radius1=0.0085, radius2=0.0032, depth=shaft_len),
	part(bpy.ops.mesh.primitive_cylinder_add, handle, -GRIP_BACK / 2 + 0.015, vertices=10, radius=0.0105, depth=0.1),
	part(bpy.ops.mesh.primitive_cylinder_add, silver, 0.035, vertices=10, radius=0.0115, depth=0.008),
	part(bpy.ops.mesh.primitive_cylinder_add, silver, -GRIP_BACK + 0.005, vertices=10, radius=0.012, depth=0.008),
	part(bpy.ops.mesh.primitive_uv_sphere_add, gem, -GRIP_BACK - 0.004, segments=10, ring_count=6, radius=0.011),
]
bpy.ops.object.select_all(action="DESELECT")
for p in parts:
	p.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
parts[0].name = "Wand"
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
print("WAND_OK")
