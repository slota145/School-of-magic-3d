# Podmiana obrazu tekstury w GLB.
# Użycie: blender -b -P replace_texture.py -- <model.glb> <nazwa_obrazu> <nowy.png>
# Obraz z importu glTF jest spakowany (reload() wczytałby stare dane), więc nowy plik jest
# wczytywany osobno i podpinany w węzłach materiałów; nazwa zostaje (nazwa pliku po eksporcie).
import sys
import bpy

args: list = sys.argv[sys.argv.index("--") + 1:]
glb: str = args[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
old = bpy.data.images[args[1]]
new = bpy.data.images.load(args[2])
new.colorspace_settings.name = old.colorspace_settings.name
new.pack()
swapped = 0
for mat in bpy.data.materials:
	if mat.use_nodes:
		for node in mat.node_tree.nodes:
			if node.type == "TEX_IMAGE" and node.image == old:
				node.image = new
				swapped += 1
name = old.name
bpy.data.images.remove(old)
new.name = name
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_image_format="AUTO")
print("REPLACE_OK węzłów %d" % swapped)
