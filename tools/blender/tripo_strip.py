# Postać z Tripo (GLB z rigiem Mixamo) -> sama siatka w pozycji spoczynkowej, materiał "Character"
# blender -b -P tripo_strip.py -- <tripo.glb> <out.glb> <nazwa>
import bpy, sys
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
mesh = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
mw = mesh.matrix_world.copy()
for m in list(mesh.modifiers): mesh.modifiers.remove(m)
mesh.parent = None; mesh.matrix_world = mw
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh.vertex_groups.clear()
for o in list(bpy.data.objects):
    if o != mesh: bpy.data.objects.remove(o)
mesh.name = mesh.data.name = "Character"
mesh.data.materials[0].name = "Character"
img = [i for i in bpy.data.images][0]
img.name = a[2] + "_basecolor"
bpy.ops.export_scene.gltf(filepath=a[1], export_format="GLB", export_image_format="AUTO")
print("STRIP_OK", len(mesh.data.vertices))
