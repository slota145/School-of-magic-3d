# Łączy teksturę siatki (np. z Hunyuan3D Paint – spójny tył i boki) z ostrym rzutem referencji
# na przód (i opcjonalnie tył). Kolory tekstury siatki są najpierw dopasowane do referencji (gain/bias
# na kanał), żeby nie było widać szwu. Wypala do nowej tekstury na UV siatki i eksportuje GLB.
# blender -b -P tools/blender/merge_front_projection.py -- painted.glb ref.png proj.json out.glb params.json
# params.json: {"tex_size":2048, "blend":[0.15,0.55]}  (blend: zakres -normal.y przejścia bok→przód)
#   proj.json = "auto": rzut z params "img_bbox", "img_size" i granic siatki
#   tył: "back_ref": ścieżka, "back_bbox", "back_size", "front_cx", "back_cx" (środek tułowia, px),
#   "back_tol": [0.12, 0.2] (opcjonalnie: różnica koloru ref–siatka, od której tył ustępuje siatce)
import bpy
import json
import os
import sys
import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(__file__))
from ref_projection import RefProjection
import project_texture as pt
import back_gate
import texture_fill

SENTINEL = (1.0, 0.0, 1.0, 1.0)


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


def _front_weight(obj, lo: float, hi: float, side: float = -1.0, name: str = "proj") -> np.ndarray:
	# waga przodu (side=-1) lub tyłu (side=1) na wierzchołek: widoczny z tej strony (raycast)
	# * płynne przejście po normalnej
	attr = obj.data.color_attributes.new(name, "FLOAT_COLOR", "POINT")
	w = np.zeros(len(obj.data.vertices), np.float32)
	for v in obj.data.vertices:
		co = v.co
		hit, loc, _n, _i = obj.ray_cast(Vector((co.x, 10.0 * side, co.z)), Vector((0, -side, 0)))
		if hit and (loc - co).length < 0.006:
			t = min(1.0, max(0.0, (side * v.normal.y - lo) / (hi - lo)))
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


def _add_back(nt, mix_front, back_img, uvmap: tuple) -> None:
	# Wstawia rzut tyłu między teksturę siatki a przód: kolor = mix(mix(siatka, tył, wb), przód, wf)
	su, ou, sv, ov = uvmap
	geo = pt._node(nt, "ShaderNodeNewGeometry", (-900, -500))
	sep = pt._node(nt, "ShaderNodeSeparateXYZ", (-700, -500))
	mu = pt._node(nt, "ShaderNodeMath", (-500, -400), operation="MULTIPLY_ADD")
	mv = pt._node(nt, "ShaderNodeMath", (-500, -600), operation="MULTIPLY_ADD")
	mu.inputs[1].default_value, mu.inputs[2].default_value = su, ou
	mv.inputs[1].default_value, mv.inputs[2].default_value = sv, ov
	comb = pt._node(nt, "ShaderNodeCombineXYZ", (-300, -500))
	tb = pt._node(nt, "ShaderNodeTexImage", (-100, -500), image=back_img, extension="EXTEND")
	attr = pt._node(nt, "ShaderNodeVertexColor", (-100, -300), layer_name="proj_back")
	mix = pt._node(nt, "ShaderNodeMix", (100, -300), data_type="RGBA")
	links = nt.links
	links.new(geo.outputs["Position"], sep.inputs[0])
	links.new(sep.outputs["X"], mu.inputs[0])
	links.new(sep.outputs["Z"], mv.inputs[0])
	links.new(mu.outputs[0], comb.inputs["X"])
	links.new(mv.outputs[0], comb.inputs["Y"])
	links.new(comb.outputs[0], tb.inputs["Vector"])
	src = mix_front.inputs[6].links[0].from_socket  # tekstura siatki
	links.new(src, mix.inputs[6])
	links.new(tb.outputs["Color"], mix.inputs[7])
	links.new(attr.outputs["Color"], mix.inputs["Factor"])
	links.new(mix.outputs[2], mix_front.inputs[6])


def _projection(obj, proj_path: str, p: dict) -> RefProjection:
	if proj_path != "auto":
		return RefProjection.load(proj_path)
	co = [v.co for v in obj.data.vertices]
	lo = [min(c[i] for c in co) for i in range(3)]
	hi = [max(c[i] for c in co) for i in range(3)]
	return RefProjection(p["img_bbox"], p["img_size"], lo, hi)


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	src, ref_path, proj_path, dst, params_path = args[:5]
	with open(params_path, encoding="utf-8") as f:
		p = json.load(f)
	obj, tex = _load(src)
	proj = _projection(obj, proj_path, p)
	lo, hi = p.get("blend", [0.15, 0.55])
	w = _front_weight(obj, lo, hi)
	wb = _front_weight(obj, lo, hi, 1.0, "proj_back") if p.get("back_ref") else None
	ref_px = pt._bleed_background(bpy.data.images.load(ref_path))
	front = pt._image_from("ref_front", ref_px)
	back = _color_matched(obj, tex, ref_px, proj, w)
	size = p.get("tex_size", 2048)
	target = bpy.data.images.new("baked", size, size)
	target.generated_color = SENTINEL  # niewypalone piksele -> wypełnienie po bake
	obj.data.materials.clear()
	pt._bake_material(obj, front, back, proj, target, back_uv=True)
	if p.get("back_ref"):
		back_px, back_mask = pt._bleed_background(bpy.data.images.load(p["back_ref"]), with_mask=True)
		uvmap = proj.back_uv_mapping(p["back_bbox"], p["back_size"], p["front_cx"], p["back_cx"])
		tw, th = back.size
		tex_px = np.array(back.pixels[:], np.float32).reshape(th, tw, 4)
		wb = back_gate.gate(obj, wb, back_px, back_mask, tex_px, uvmap, p.get("back_tol"))
		attr = obj.data.color_attributes["proj_back"]
		for i, x in enumerate(wb):
			attr.data[i].color = (float(x),) * 3 + (1.0,)
		nt = obj.data.materials[0].node_tree
		mix_front = [n for n in nt.nodes if n.type == "MIX"][0]
		_add_back(nt, mix_front, pt._image_from("ref_back", back_px), uvmap)
		nt.nodes.active = [n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image == target][0]
	sc = bpy.context.scene
	sc.render.engine = "CYCLES"
	sc.cycles.device = "CPU"
	sc.cycles.samples = 1
	sc.render.bake.margin = 16
	sc.render.bake.use_clear = False  # zostaw SENTINEL w niewypalonych pikselach
	sc.render.bake.margin_type = "EXTEND"  # ADJACENT_FACES czyta też niewypalone piksele
	bpy.ops.object.bake(type="EMIT")
	px = np.array(target.pixels[:], np.float32).reshape(size, size, 4)
	empty = np.all(np.abs(px - np.array(SENTINEL, np.float32)) < 1e-3, axis=2)
	px = texture_fill.fill(px, ~empty)
	px[:, :, 3] = 1.0
	target.pixels.foreach_set(px.ravel())
	tex_path = os.path.splitext(dst)[0] + "_basecolor.png"
	target.filepath_raw = tex_path
	target.file_format = "PNG"
	target.save()
	pt._final_material(obj, target)
	if "proj_back" in obj.data.color_attributes:
		obj.data.color_attributes.remove(obj.data.color_attributes["proj_back"])
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB")
	print("MERGE_OK " + tex_path)


main()
