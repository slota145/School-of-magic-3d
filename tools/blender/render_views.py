# Renderuje podgląd siatki z 4 stron (przód, 3/4, bok, tył) – Workbench, z teksturą jeśli jest.
# blender -b -P tools/blender/render_views.py -- in.glb out_prefix [cx cz ortho_scale]
# (opcjonalnie zbliżenie: środek kadru X/Z i rozmiar w metrach)
import bpy
import math
import sys
from mathutils import Vector

VIEWS = {"front": 0.0, "q34": 35.0, "side": 90.0, "back": 180.0}


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	src, prefix = args[0], args[1]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=src)
	objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
	pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
	lo = Vector([min(p[i] for p in pts) for i in range(3)])
	hi = Vector([max(p[i] for p in pts) for i in range(3)])
	center = (lo + hi) / 2
	scale = max(hi.x - lo.x, hi.z - lo.z) * 1.08
	if len(args) >= 5:
		center.x, center.z, scale = float(args[2]), float(args[3]), float(args[4])
	sc = bpy.context.scene
	sc.render.engine = "BLENDER_WORKBENCH"
	sc.display.shading.light = "STUDIO"
	sc.display.shading.color_type = "TEXTURE" if bpy.data.images else "SINGLE"
	sc.display.shading.show_cavity = True
	sc.render.resolution_x = 900
	sc.render.resolution_y = 900
	sc.render.film_transparent = False
	sc.world = bpy.data.worlds.new("Bg")
	sc.world.color = (0.55, 0.57, 0.6)
	cam_data = bpy.data.cameras.new("Cam")
	cam_data.type = "ORTHO"
	cam_data.ortho_scale = scale
	cam = bpy.data.objects.new("Cam", cam_data)
	sc.collection.objects.link(cam)
	sc.camera = cam
	for name, deg in VIEWS.items():
		a = math.radians(deg)
		# kamera krąży wokół osi Z; 0° = przód (-Y)
		cam.location = center + Vector((math.sin(a) * 5.0, -math.cos(a) * 5.0, 0.0))
		cam.rotation_euler = (math.radians(90), 0.0, a)
		sc.render.filepath = "%s_%s.png" % (prefix, name)
		bpy.ops.render.render(write_still=True)
	print("RENDER_OK")


main()
