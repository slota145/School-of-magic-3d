# Podmiana obrazu tekstury w GLB.
# Użycie: blender -b -P replace_texture.py -- <model.glb> <nazwa_obrazu> <nowy.png>
import sys
import bpy

args: list = sys.argv[sys.argv.index("--") + 1:]
glb: str = args[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
img = bpy.data.images[args[1]]
img.filepath = args[2]
img.reload()
img.pack()
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_image_format="AUTO")
print("REPLACE_OK")
