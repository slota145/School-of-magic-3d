# Nakłada teksturę z obrazka referencyjnego (widok z przodu) na siatkę AI: UV (smart project),
# rzut z przodu na widoczne z przodu ściany, a na tył – ta sama referencja z twarzą zamalowaną
# kolorem włosów. Wypala (Cycles CPU) do jednej tekstury i eksportuje GLB.
# blender -b -P tools/blender/project_texture.py -- in.glb ref.png proj.json out.glb params.json
# params.json: {"tex_size":2048, "face":[cx,cy,rx,ry], "hair_px":[x,y]}  (piksele referencji)
import bpy
import json
import math
import os
import sys
import numpy as np
from mathutils import Vector

sys.path.append(os.path.dirname(__file__))
from ref_projection import RefProjection


def _import(path: str) -> bpy.types.Object:
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=path)
	obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
	bpy.ops.object.select_all(action="DESELECT")
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	obj.data.materials.clear()
	return obj


def _unwrap(obj: bpy.types.Object) -> None:
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
	bpy.ops.object.mode_set(mode="OBJECT")


def _front_factor(obj: bpy.types.Object) -> None:
	# 1 = bierz rzut z przodu, 0 = z tyłu; uwzględnia zasłanianie (raycast).
	tol = 0.006
	attr = obj.data.color_attributes.new("proj", "FLOAT_COLOR", "POINT")
	for v in obj.data.vertices:
		co, nf = v.co, -v.normal.y
		hf, lf, _n, _i = obj.ray_cast(Vector((co.x, -10.0, co.z)), Vector((0, 1, 0)))
		hb, lb, _n, _i = obj.ray_cast(Vector((co.x, 10.0, co.z)), Vector((0, -1, 0)))
		vf = 1.0 if hf and (lf - co).length < tol else 0.0
		vb = 1.0 if hb and (lb - co).length < tol else 0.0
		wf = vf * min(1.0, max(0.0, 0.5 + 2.5 * nf))
		wb = vb * min(1.0, max(0.0, 0.5 - 2.5 * nf))
		f = wf / (wf + wb) if wf + wb > 0 else (1.0 if nf >= 0 else 0.0)
		attr.data[v.index].color = (f, f, f, 1.0)


def _shift(a, dy: int, dx: int):
	return np.roll(np.roll(a, dy, 0), dx, 1)


def _bleed_background(img: bpy.types.Image, grow: int = 60, with_mask: bool = False):
	# Tło (białe, połączone z krawędzią obrazka) zastępuje kolorami postaci rozlanymi na zewnątrz,
	# żeby boki siatki nie łapały bieli.
	w, h = img.size
	px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
	white = px[:, :, :3].min(2) > 0.9
	bg = np.zeros_like(white)
	bg[0, :] = bg[-1, :] = bg[:, 0] = bg[:, -1] = True
	bg &= white
	while True:
		nb = bg | (white & (_shift(bg, 1, 0) | _shift(bg, -1, 0) | _shift(bg, 0, 1) | _shift(bg, 0, -1)))
		if nb.sum() == bg.sum():
			break
		bg = nb
	fg = ~bg
	for _i in range(4):  # zjedz jasną, wygładzoną krawędź konturu
		fg &= _shift(fg, 1, 0) & _shift(fg, -1, 0) & _shift(fg, 0, 1) & _shift(fg, 0, -1)
	mask = fg.copy()
	for _i in range(grow):
		acc = np.zeros_like(px)
		cnt = np.zeros((h, w), np.float32)
		for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			m = _shift(fg, dy, dx)
			acc += _shift(px, dy, dx) * m[:, :, None]
			cnt += m
		new = (~fg) & (cnt > 0)
		px[new] = acc[new] / cnt[new][:, None]
		fg |= new
	return (px, mask) if with_mask else px


def _image_from(name: str, px: np.ndarray) -> bpy.types.Image:
	# Nowy, spakowany obraz – Cycles nie przeładuje go z pliku (zmiany w pikselach zostają).
	h, w = px.shape[:2]
	img = bpy.data.images.new(name, w, h)
	img.pixels.foreach_set(px.ravel())
	img.pack()
	return img


def _back_image(px: np.ndarray, face: list, hair_px: list) -> bpy.types.Image:
	px = px.copy()  # wiersz 0 = dół
	h, w = px.shape[:2]
	hx, hy = int(hair_px[0]), h - 1 - int(hair_px[1])
	hair = px[hy - 6:hy + 7, hx - 6:hx + 7].reshape(-1, 4).mean(0)
	ys, xs = np.mgrid[0:h, 0:w]
	cx, cy, rx, ry = face
	inside = ((xs - cx) / rx) ** 2 + (((h - 1 - ys) - cy) / ry) ** 2 < 1.0
	px[inside] = hair
	return _image_from("ref_back", px)


def _node(nt, kind: str, loc: tuple, **props):
	n = nt.nodes.new(kind)
	n.location = loc
	for k, v in props.items():
		setattr(n, k, v)
	return n


def _bake_material(obj, front, back, proj: RefProjection, target, back_uv: bool = False) -> None:
	# back_uv: tył/boki z tekstury siatki (jej UV) zamiast z rzutu
	mat = bpy.data.materials.new("ProjBake")
	mat.use_nodes = True
	nt = mat.node_tree
	nt.nodes.clear()
	su, ou, sv, ov = proj.uv_mapping()
	geo = _node(nt, "ShaderNodeNewGeometry", (-900, 0))
	sep = _node(nt, "ShaderNodeSeparateXYZ", (-700, 0))
	mu = _node(nt, "ShaderNodeMath", (-500, 100), operation="MULTIPLY_ADD")
	mv = _node(nt, "ShaderNodeMath", (-500, -100), operation="MULTIPLY_ADD")
	mu.inputs[1].default_value, mu.inputs[2].default_value = su, ou
	mv.inputs[1].default_value, mv.inputs[2].default_value = sv, ov
	comb = _node(nt, "ShaderNodeCombineXYZ", (-300, 0))
	tf = _node(nt, "ShaderNodeTexImage", (-100, 150), image=front, extension="EXTEND")
	tb = _node(nt, "ShaderNodeTexImage", (-100, -150), image=back, extension="EXTEND")
	attr = _node(nt, "ShaderNodeVertexColor", (-100, 350), layer_name="proj")
	mix = _node(nt, "ShaderNodeMix", (200, 0), data_type="RGBA")
	emit = _node(nt, "ShaderNodeEmission", (400, 0))
	out = _node(nt, "ShaderNodeOutputMaterial", (600, 0))
	bake = _node(nt, "ShaderNodeTexImage", (400, -250), image=target)
	links = nt.links
	links.new(geo.outputs["Position"], sep.inputs[0])
	links.new(sep.outputs["X"], mu.inputs[0])
	links.new(sep.outputs["Z"], mv.inputs[0])
	links.new(mu.outputs[0], comb.inputs["X"])
	links.new(mv.outputs[0], comb.inputs["Y"])
	links.new(comb.outputs[0], tf.inputs["Vector"])
	if not back_uv:
		links.new(comb.outputs[0], tb.inputs["Vector"])
	links.new(attr.outputs["Color"], mix.inputs["Factor"])
	links.new(tb.outputs["Color"], mix.inputs[6])
	links.new(tf.outputs["Color"], mix.inputs[7])
	links.new(mix.outputs[2], emit.inputs["Color"])
	links.new(emit.outputs[0], out.inputs["Surface"])
	nt.nodes.active = bake
	obj.data.materials.append(mat)


def _final_material(obj, tex) -> None:
	obj.data.materials.clear()
	mat = bpy.data.materials.new("Character")
	mat.use_nodes = True
	bsdf = mat.node_tree.nodes["Principled BSDF"]
	bsdf.inputs["Roughness"].default_value = 0.85
	img = mat.node_tree.nodes.new("ShaderNodeTexImage")
	img.image = tex
	mat.node_tree.links.new(img.outputs["Color"], bsdf.inputs["Base Color"])
	obj.data.materials.append(mat)
	obj.data.color_attributes.remove(obj.data.color_attributes["proj"])


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	src, ref_path, proj_path, dst, params_path = args[:5]
	with open(params_path, encoding="utf-8") as f:
		p = json.load(f)
	obj = _import(src)
	proj = RefProjection.load(proj_path)
	_unwrap(obj)
	_front_factor(obj)
	bled = _bleed_background(bpy.data.images.load(ref_path))
	front = _image_from("ref_front", bled)
	back = _back_image(bled, p["face"], p["hair_px"])
	if p.get("debug_dir"):
		for im in (front, back):
			im.save(filepath=os.path.join(p["debug_dir"], im.name + "_dbg.png"))
	size = p.get("tex_size", 2048)
	target = bpy.data.images.new("baked", size, size)
	_bake_material(obj, front, back, proj, target)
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
	_final_material(obj, target)
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB")
	print("TEXTURE_OK " + tex_path)


if __name__ == "__main__":
	main()
