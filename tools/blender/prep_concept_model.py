# Porządkowanie modelu z generatora AI (bez UV i tekstur) pod teksturę rzutowaną z obrazka koncepcyjnego.
# Etap "prep":   blender -b -P prep_concept_model.py -- prep <in.glb> <out_dir> [ratio=0.35] [tex=2048]
#   scala wierzchołki, wygładza głowę (artefakty okularów/nosa), decymuje, robi UV, zapisuje mesh.blend
#   oraz zrasteryzowane w UV mapy pozycji (pos.npy) i normalnych (nrm.npy), float32 HxWx3 do złożenia tekstury
#   (tools/images/concept_texture.py).
# Etap "export": blender -b -P prep_concept_model.py -- export <out_dir> <basecolor.png> <out.glb> [wzrost=1.8]
import sys
import bmesh
import bpy
import numpy as np
from mathutils import Vector

args: list = sys.argv[sys.argv.index("--") + 1:]
HEAD_Z: float = 0.68  # w układzie modelu (środek bboxu w 0, wysokość ~1.9): powyżej szyi
SMOOTH_ITER: int = 6
FEET_GAP: float = 0.018
FEET_H: float = 0.1
FACE_TOP: float = 0.86
FACE_HALF_W: float = 0.1
FACE_Y: float = -0.06
FACE_ITER: int = 25
## Normalne głowy z elipsoidy (gładkie cieniowanie twarzy jak w anime): środek i promienie, płynne przejście nad szyją.
HEAD_C: tuple = (0.0, -0.067, 0.82)
HEAD_R: tuple = (0.1, 0.105, 0.13)
HEAD_BLEND: float = 0.05


## Generator zlewa buty w jedną bryłę: wycina błonę przy osi (|x| < FEET_GAP) na wysokości stóp i łata
## powstałe dziury osobno w każdym bucie (inaczej przy kroku błona się rozciąga).
def _split_feet(bm: bmesh.types.BMesh) -> None:
	z0 = min(v.co.z for v in bm.verts)
	web = [f for f in bm.faces if abs(f.calc_center_median().x) < FEET_GAP and f.calc_center_median().z < z0 + FEET_H]
	bmesh.ops.delete(bm, geom=web, context="FACES")
	edges = [e for e in bm.edges if e.is_boundary and all(v.co.z < z0 + FEET_H + 0.02 for v in e.verts)]
	bmesh.ops.holes_fill(bm, edges=edges, sides=0)
	print("FEET_SPLIT faces=%d" % len(web))


def _prep(src: str, out: str, ratio: float, tex: int) -> None:
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=src)
	o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
	bpy.context.view_layer.objects.active = o
	o.select_set(True)
	bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
	bm = bmesh.new()
	bm.from_mesh(o.data)
	bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
	_split_feet(bm)
	head = [v for v in bm.verts if v.co.z > HEAD_Z]
	for _ in range(SMOOTH_ITER):
		bmesh.ops.smooth_vert(bm, verts=head, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
	face = [v for v in head if v.co.z < FACE_TOP and abs(v.co.x) < FACE_HALF_W and v.co.y < FACE_Y]
	for _ in range(FACE_ITER):  # mocniej: okulary i nos z generatora to postrzępione płaty
		bmesh.ops.smooth_vert(bm, verts=face, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
	bm.to_mesh(o.data)
	bm.free()
	dec = o.modifiers.new("dec", "DECIMATE")
	dec.ratio = ratio
	bpy.ops.object.modifier_apply(modifier="dec")
	bpy.ops.object.shade_smooth()
	_head_normals(o.data)
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004)
	bpy.ops.uv.pack_islands(rotate=True, margin=0.003)
	bpy.ops.object.mode_set(mode="OBJECT")
	print("TRIS", sum(len(p.vertices) - 2 for p in o.data.polygons))
	_raster(o, out, tex)
	bpy.ops.wm.save_as_mainfile(filepath=out + "/mesh.blend")


def _head_normals(me: bpy.types.Mesh) -> None:
	normals: list = []
	for v in me.vertices:
		n = v.normal.copy()
		t = min(max((v.co.z - HEAD_Z) / HEAD_BLEND, 0.0), 1.0)
		if t > 0.0:
			e = Vector([(v.co[i] - HEAD_C[i]) / (HEAD_R[i] ** 2) for i in range(3)]).normalized()
			n = n.lerp(e, t).normalized()
		normals.append(n)
	if hasattr(me, "use_auto_smooth"):  # Blender < 4.1
		me.use_auto_smooth = True
	me.normals_split_custom_set_from_vertices(normals)


## Rasteryzuje w UV pozycję i normalną (układ świata) trójkątów; zapisuje .npy (float32 HxWx3, wiersz 0 = góra)
## oraz maskę pokrycia (bake w Cycles tej wersji Blendera zwraca czarny obraz).
def _raster(o: bpy.types.Object, out: str, tex: int) -> None:
	me = o.data
	me.calc_loop_triangles()
	uv = np.empty(len(me.loops) * 2, np.float32)
	me.uv_layers.active.data.foreach_get("uv", uv)
	uv = uv.reshape(-1, 2)
	co = np.empty(len(me.vertices) * 3, np.float32)
	me.vertices.foreach_get("co", co)
	co = co.reshape(-1, 3)
	nr = np.empty(len(me.loops) * 3, np.float32)
	if hasattr(me, "corner_normals") and len(me.corner_normals) == len(me.loops):  # Blender 4.1+
		me.corner_normals.foreach_get("vector", nr)
	else:
		me.calc_normals_split()
		me.loops.foreach_get("normal", nr)
	nr = nr.reshape(-1, 3)
	lv = np.empty(len(me.loops), np.int32)
	me.loops.foreach_get("vertex_index", lv)
	tris = np.empty(len(me.loop_triangles) * 3, np.int32)
	me.loop_triangles.foreach_get("loops", tris)
	tris = tris.reshape(-1, 3)
	pos = np.zeros((tex, tex, 3), np.float32)
	nrm = np.zeros((tex, tex, 3), np.float32)
	mask = np.zeros((tex, tex), np.uint8)
	pix = uv * tex - 0.5
	for t in tris:
		p = pix[t]
		x0, y0 = np.floor(p.min(0)).astype(int)
		x1, y1 = np.ceil(p.max(0)).astype(int)
		x0, y0 = max(x0, 0), max(y0, 0)
		x1, y1 = min(x1, tex - 1), min(y1, tex - 1)
		if x1 < x0 or y1 < y0:
			continue
		gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
		d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
		if abs(d) < 1e-12:
			continue
		w0 = ((p[1, 1] - p[2, 1]) * (gx - p[2, 0]) + (p[2, 0] - p[1, 0]) * (gy - p[2, 1])) / d
		w1 = ((p[2, 1] - p[0, 1]) * (gx - p[2, 0]) + (p[0, 0] - p[2, 0]) * (gy - p[2, 1])) / d
		w2 = 1.0 - w0 - w1
		inside = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
		if not inside.any():
			continue
		w = np.stack([w0, w1, w2], -1)[inside]
		yy, xx = gy[inside], gx[inside]
		pos[yy, xx] = w @ co[lv[t]]
		nrm[yy, xx] = w @ nr[t]
		mask[yy, xx] = 1
	np.save(out + "/pos.npy", pos[::-1])
	np.save(out + "/nrm.npy", nrm[::-1])
	np.save(out + "/mask.npy", mask[::-1])
	print("RASTER", int(mask.sum()))


def _export(out: str, color: str, dst: str, height: float) -> None:
	bpy.ops.wm.open_mainfile(filepath=out + "/mesh.blend")
	o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
	mat = bpy.data.materials.new("professor")
	mat.use_nodes = True
	bsdf = mat.node_tree.nodes["Principled BSDF"]
	tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
	tex.image = bpy.data.images.load(color)
	mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
	bsdf.inputs["Roughness"].default_value = 0.8
	o.data.materials.clear()
	o.data.materials.append(mat)
	zs = [v.co.z for v in o.data.vertices]
	k = height / (max(zs) - min(zs))
	o.scale = (k, k, k)
	o.location.z = -min(zs) * k
	bpy.ops.object.select_all(action="SELECT")
	bpy.context.view_layer.objects.active = o
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="AUTO")
	print("EXPORT_OK", dst)


if args[0] == "prep":
	_prep(args[1], args[2], float(args[3]) if len(args) > 3 else 0.35, int(args[4]) if len(args) > 4 else 2048)
else:
	_export(args[1], args[2], args[3], float(args[4]) if len(args) > 4 else 1.8)
