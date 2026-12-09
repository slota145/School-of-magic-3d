# Obraca cały GLB (siatka + rig) wokół Z, np. model z rigiem z Tripo MCP patrzy w +X -> -90
# blender -b -P rotate_glb.py -- in.glb out.glb deg_z
import bpy, sys, math
from mathutils import Matrix
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
r = Matrix.Rotation(math.radians(float(a[2])), 4, "Z")
for o in bpy.data.objects:
	if o.parent is None:
		o.matrix_world = r @ o.matrix_world
bpy.ops.export_scene.gltf(filepath=a[1], export_format="GLB", export_image_format="AUTO")
print("ROTATE_OK")
