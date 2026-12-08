# Zapisuje trójkąty UV siatki i to, jak bardzo każdy patrzy w bok (nie do przodu / do tyłu):
# boki postaci nie dostają rzutu referencji, tylko malowanie Hunyuana (plamy) -> mocniejsze czyszczenie
# w tools/images/clean_character_texture.py --facing.
# blender -b -P tools/blender/uv_facing.py -- model.glb out.npz
import sys
import bpy
import numpy as np

a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
obj = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
me = obj.data
me.calc_loop_triangles()
uv = me.uv_layers.active.data
tris = np.array([[uv[li].uv[:] for li in t.loops] for t in me.loop_triangles], np.float32)
front = np.array([abs(t.normal.y) for t in me.loop_triangles], np.float32)  # Blender -Y = przód postaci
np.savez(a[1], uv=tris, front=front)
print("FACING_OK", len(tris))
