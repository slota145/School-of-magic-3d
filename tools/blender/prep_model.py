# Przygotowanie modelu z generatora AI: skala, transformacje, tekstury.
# Użycie: blender -b -P prep_model.py -- <in.glb> <out.glb> [wysokość_m=1.7] [tekstura_px=2048]
import sys
import bpy

args: list = sys.argv[sys.argv.index("--") + 1:]
src: str = args[0]
dst: str = args[1]
target_height: float = float(args[2]) if len(args) > 2 else 1.7
tex_size: int = int(args[3]) if len(args) > 3 else 2048

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)

meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
	o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
# Wypiecz obrót z importu w siatkę
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

min_z: float = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
max_z: float = max((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
factor: float = target_height / (max_z - min_z)
for o in meshes:
	o.scale = (factor, factor, factor)
	o.location.z -= min_z * factor  # stopy na z=0
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
meshes[0].name = "Student"

for img in bpy.data.images:
	if img.size[0] > tex_size:
		img.scale(tex_size, tex_size)
		img.pack()

bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="AUTO", use_selection=False)
print("PREP_OK height=%.3f factor=%.3f" % (target_height, factor))
