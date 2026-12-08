# Łączy teksturę siatki (np. z Hunyuan3D Paint – spójny tył i boki) z ostrym rzutem referencji
# na przód. Kolory tekstury siatki są najpierw dopasowane do referencji (gain/bias na kanał),
# żeby nie było widać szwu. Wypala do nowej tekstury na UV siatki i eksportuje GLB.
# blender -b -P tools/blender/merge_front_projection.py -- painted.glb ref.png proj.json out.glb params.json
# params.json: {"tex_size":2048, "blend":[0.15,0.55]}  (blend: zakres -normal.y przejścia bok→przód)
import bpy
import json
import os
import sys
import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(__file__))
from ref_projection import RefProjection
import project_texture as pt


def _load(path: str) -> tuple:
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=path)
	obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
	bpy.ops.object.select_all(action="DESELECT")
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	img = [n.image for n in obj.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"][0]
	return obj, img


def _front_weight(obj, lo: float, hi: float) -> np.ndarray:
	# waga przodu na wierzchołek: widoczny z przodu (raycast) * płynne przejście po normalnej
	attr = obj.data.color_attributes.new("proj", "FLOAT_COLOR", "POINT")
	w = np.zeros(len(obj.data.vertices), np.float32)
	for v in obj.data.vertices:
		co = v.co
		hit, loc, _n, _i = obj.ray_cast(Vector((co.x, -10.0, co.z)), Vector((0, 1, 0)))
		if hit and (loc - co).length < 0.006:
			t = min(1.0, max(0.0, (-v.normal.y - lo) / (hi - lo)))
			w[v.index] = t * t * (3 - 2 * t)
		attr.data[v.index].color = (w[v.index],) * 3 + (1.0,)
	return w


def _sample(px: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
	h, w = px.shape[:2]
	x = np.clip((u * (w - 1)).astype(int), 0, w - 1)
	y = np.clip((v * (h - 1)).astype(int), 0, h - 1)
	return px[y, x, :3]


def _color_matched(obj, tex: bpy.types.Image, ref_px: np.ndarray, proj: RefProjection, w: np.ndarray) -> bpy.types.Image:
	me = obj.data
	tw, th = tex.size
	tex_px = np.array(tex.pixels[:], np.float32).reshape(th, tw, 4)
	n = len(me.loops)
	uv = np.zeros(n * 2, np.float32)
	me.uv_layers.active.data.foreach_get("uv", uv)
	vidx = np.zeros(n, np.int32)
	me.loops.foreach_get("vertex_index", vidx)
	co = np.zeros(len(me.vertices) * 3, np.float32)
	me.vertices.foreach_get("co", co)
	co = co.reshape(-1, 3)[vidx]
	sel = w[vidx] > 0.9
	su, ou, sv, ov = proj.uv_mapping()
	a = _sample(tex_px, uv[0::2][sel], uv[1::2][sel])
	b = _sample(ref_px, co[sel, 0] * su + ou, co[sel, 2] * sv + ov)
	for c in range(3):
		# średnia + odchylenie (regresja spłaszcza kontrast, bo tekstura siatki jest rozmyta)
		gain = float(np.clip(np.std(b[:, c]) / max(np.std(a[:, c]), 1e-4), 0.6, 1.6))
		bias = float(np.mean(b[:, c]) - gain * np.mean(a[:, c]))
		tex_px[:, :, c] = np.clip(tex_px[:, :, c] * gain + bias, 0, 1)
		print("MATCH ch%d gain=%.2f bias=%.3f (próbek %d)" % (c, gain, bias, len(a)))
	return pt._image_from("tex_matched", tex_px)


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	src, ref_path, proj_path, dst, params_path = args[:5]
	with open(params_path, encoding="utf-8") as f:
		p = json.load(f)
	obj, tex = _load(src)
	proj = RefProjection.load(proj_path)
	lo, hi = p.get("blend", [0.15, 0.55])
	w = _front_weight(obj, lo, hi)
	ref_px = pt._bleed_background(bpy.data.images.load(ref_path))
	front = pt._image_from("ref_front", ref_px)
	back = _color_matched(obj, tex, ref_px, proj, w)
	size = p.get("tex_size", 2048)
	target = bpy.data.images.new("baked", size, size)
	obj.data.materials.clear()
	pt._bake_material(obj, front, back, proj, target, back_uv=True)
	sc = bpy.context.scene
	sc.render.engine = "CYCLES"
	sc.cycles.device = "CPU"
	sc.cycles.samples = 1
	sc.render.bake.margin = 16
	bpy.ops.object.bake(type="EMIT")
	tex_path = os.path.splitext(dst)[0] + "_basecolor.png"
	target.filepath_raw = tex_path
	target.file_format = "PNG"
	target.save()
	pt._final_material(obj, target)
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB")
	print("MERGE_OK " + tex_path)


main()
