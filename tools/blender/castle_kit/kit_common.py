# Wspólne narzędzia kitu zamku: materiały, bryły (bmesh), UV, eksport.
# Układ Blendera: X w prawo, Y w głąb (= -Z w Godot), Z w górę.
import math
import os
import bmesh
import bpy
from mathutils import Matrix, Vector

import kit_ao

TEX_DIR: str = ""  # ustawiane przez make_castle_kit.py
BAKE_AO: bool = True
_mats: dict = {}


def material(name: str, color=(1, 1, 1), tex: str = "", tile: float = 1.0, emission: float = 0.0, alpha: bool = False):
	"""Materiał; tile = ile metrów pokrywa jeden kafelek tekstury (dla UV); alpha = przezroczystość z tekstury."""
	if name in _mats:
		return _mats[name]
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	nt = m.node_tree
	bsdf = nt.nodes["Principled BSDF"]
	bsdf.inputs["Base Color"].default_value = (*color, 1.0)
	bsdf.inputs["Roughness"].default_value = 0.85
	if tex:
		img = bpy.data.images.load(os.path.join(TEX_DIR, tex), check_existing=True)
		node = nt.nodes.new("ShaderNodeTexImage")
		node.image = img
		nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
		if emission > 0:
			nt.links.new(node.outputs["Color"], bsdf.inputs["Emission Color"])
		if alpha:
			nt.links.new(node.outputs["Alpha"], bsdf.inputs["Alpha"])
			m.blend_method = "BLEND"
	if emission > 0:
		if not tex:
			bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
		bsdf.inputs["Emission Strength"].default_value = emission
	m["tile"] = tile
	_mats[name] = m
	return m


def _obj(bm: bmesh.types.BMesh, mat, smooth: bool) -> bpy.types.Object:
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	me = bpy.data.meshes.new("part")
	bm.to_mesh(me)
	bm.free()
	o = bpy.data.objects.new("part", me)
	bpy.context.collection.objects.link(o)
	if mat:
		me.materials.append(mat)
		box_uv(o, mat.get("tile", 1.0))
	if smooth:
		for p in me.polygons:
			p.use_smooth = True
		me.use_auto_smooth = True
		me.auto_smooth_angle = math.radians(40)
	return o


def box_uv(o: bpy.types.Object, tile: float) -> None:
	"""Rzutowanie pudełkowe w metrach: kafelki pasują między sąsiednimi elementami."""
	me = o.data
	uv = me.uv_layers.new(name="UVMap")
	for p in me.polygons:
		n = p.normal
		ax = max(range(3), key=lambda i: abs(n[i]))
		for li in p.loop_indices:
			v = me.vertices[me.loops[li].vertex_index].co
			if ax == 0:
				u, w = v.y * (1 if n.x > 0 else -1), v.z
			elif ax == 1:
				u, w = v.x * (-1 if n.y > 0 else 1), v.z
			else:
				u, w = v.x, v.y
			uv.data[li].uv = (u / tile, w / tile)


def box(mn, mx, mat, smooth: bool = False) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0)
	c = [(a + b) / 2 for a, b in zip(mn, mx)]
	s = [b - a for a, b in zip(mn, mx)]
	bmesh.ops.transform(bm, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)), verts=bm.verts)
	return _obj(bm, mat, smooth)


def prism(pts2d, y0: float, y1: float, mat, plane: str = "XZ", smooth: bool = False) -> bpy.types.Object:
	"""Wielokąt 2D wyciągnięty. plane XZ: punkty (x,z), oś Y; XY: punkty (x,y), oś Z."""
	bm = bmesh.new()
	if plane == "XZ":
		vs = [bm.verts.new((x, y0, z)) for x, z in pts2d]
		d = Vector((0, y1 - y0, 0))
	else:
		vs = [bm.verts.new((x, y, y0)) for x, y in pts2d]
		d = Vector((0, 0, y1 - y0))
	f = bm.faces.new(vs)
	ext = bmesh.ops.extrude_face_region(bm, geom=[f])
	moved = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
	bmesh.ops.translate(bm, vec=d, verts=moved)
	return _obj(bm, mat, smooth)


def cyl(center, radius: float, depth: float, mat, seg: int = 12, r2: float = -1.0, axis: str = "Z", smooth: bool = True):
	bm = bmesh.new()
	bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=radius, radius2=radius if r2 < 0 else r2, depth=depth)
	rot = {"Z": Matrix.Identity(4), "X": Matrix.Rotation(math.pi / 2, 4, "Y"), "Y": Matrix.Rotation(math.pi / 2, 4, "X")}[axis]
	bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ rot, verts=bm.verts)
	return _obj(bm, mat, smooth)


def sphere(center, radius: float, mat, seg: int = 12, scale=(1, 1, 1)):
	bm = bmesh.new()
	bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg // 2), radius=radius)
	bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ Matrix.Diagonal((*scale, 1)), verts=bm.verts)
	return _obj(bm, mat, True)


def arch_pts(w: float, z0: float, zs: float, r: float, zscale: float = 1.0, n: int = 10) -> list:
	"""Łuk ostry (gotycki): szerokość w, dół z0, wezgłowie zs, promień łuków r >= w/2."""
	b = math.acos(max(-1.0, min(1.0, (r - w / 2) / r)))
	pts = [(-w / 2, z0), (w / 2, z0)]
	for i in range(n + 1):
		t = b * i / n
		pts.append((w / 2 - r + r * math.cos(t), zs + r * math.sin(t) * zscale))
	for i in range(1, n + 1):
		t = math.pi - b + b * i / n
		pts.append((-w / 2 + r + r * math.cos(t), zs + r * math.sin(t) * zscale))
	return _dedupe(pts)


def arch_curve(w: float, zs: float, r: float, zscale: float = 1.0, n: int = 12) -> list:
	"""Sama krzywa łuku od prawego do lewego wezgłowia (z oboma punktami wezgłowia)."""
	b = math.acos(max(-1.0, min(1.0, (r - w / 2) / r)))
	pts = [(w / 2 - r + r * math.cos(b * i / n), zs + r * math.sin(b * i / n) * zscale) for i in range(n + 1)]
	pts += [(-w / 2 + r + r * math.cos(math.pi - b + b * i / n), zs + r * math.sin(math.pi - b + b * i / n) * zscale) for i in range(1, n + 1)]
	return pts


def _dedupe(pts: list) -> list:
	out = []
	for p in pts:
		if not out or (abs(p[0] - out[-1][0]) > 1e-5 or abs(p[1] - out[-1][1]) > 1e-5):
			out.append(p)
	if len(out) > 1 and abs(out[0][0] - out[-1][0]) < 1e-5 and abs(out[0][1] - out[-1][1]) < 1e-5:
		out.pop()
	return out


def cut(target: bpy.types.Object, cutter: bpy.types.Object) -> None:
	"""Boolean: target -= cutter (cutter usuwany)."""
	mod = target.modifiers.new("cut", "BOOLEAN")
	mod.operation = "DIFFERENCE"
	mod.solver = "EXACT"
	mod.object = cutter
	bpy.context.view_layer.objects.active = target
	bpy.ops.object.modifier_apply(modifier=mod.name)
	bpy.data.objects.remove(cutter)


def transform(o: bpy.types.Object, loc=(0, 0, 0), rot_z: float = 0.0, rot_x: float = 0.0, rot_y: float = 0.0) -> bpy.types.Object:
	m = Matrix.Translation(loc) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Rotation(rot_y, 4, "Y") @ Matrix.Rotation(rot_x, 4, "X")
	o.data.transform(m)
	o.data.update()
	return o


def export(name: str, parts: list, colliders: list, out_dir: str, extra_cols: tuple = (), separate: tuple = (), ao: str = "ground") -> None:
	"""Łączy części w jeden mesh, dodaje kolizje (-colonly) i eksportuje glTF.
	separate: osobne obiekty (np. szyby – w Godot bez rzucania cienia).
	ao: tryb wypalania AO do kolorów wierzchołków (kit_ao.bake), "none" wyłącza."""
	bpy.ops.object.select_all(action="DESELECT")
	for p in parts:
		p.select_set(True)
	bpy.context.view_layer.objects.active = parts[0]
	if len(parts) > 1:
		bpy.ops.object.join()
	vis = parts[0]
	vis.name = name
	if BAKE_AO:
		kit_ao.bake(vis, ao)
	cols = []
	for i, (mn, mx) in enumerate(colliders):
		c = box(mn, mx, None)
		c.name = f"{name}_col{i}-colonly"
		cols.append(c)
	for i, c in enumerate(extra_cols):
		c.name = f"{name}_ramp{i}-colonly"
		c.data.materials.clear()
		cols.append(c)
	for i, o in enumerate(separate):
		o.name = f"{name}_{o.data.materials[0].name.lower()}{i}"
		cols.append(o)
	for c in [vis] + cols:
		c.select_set(True)
	bpy.ops.export_scene.gltf(filepath=os.path.join(out_dir, name + ".gltf"), export_format="GLTF_SEPARATE",
		use_selection=True, export_keep_originals=True, export_apply=True, export_colors=True)
	for o in list(bpy.data.objects):
		bpy.data.objects.remove(o)
	print("KIT", name)



def fit_uv(o: bpy.types.Object, ax_u: int = 0, ax_v: int = 2) -> None:
	"""UV 0..1 rozciągnięte na obrys obiektu w osiach (ax_u, ax_v) – np. tablica, sztandar."""
	me = o.data
	vs = [v.co for v in me.vertices]
	lo = [min(v[i] for v in vs) for i in range(3)]
	hi = [max(v[i] for v in vs) for i in range(3)]
	uv = me.uv_layers[0]
	for lp in me.loops:
		v = me.vertices[lp.vertex_index].co
		uv.data[lp.index].uv = ((v[ax_u] - lo[ax_u]) / (hi[ax_u] - lo[ax_u]), (v[ax_v] - lo[ax_v]) / (hi[ax_v] - lo[ax_v]))


def jitter(o: bpy.types.Object, amount: float, seed: int) -> bpy.types.Object:
	"""Lekko przesuwa wierzchołki – krawędzie „rysowane ręcznie”, mniej sztuczne."""
	import random
	rng = random.Random(seed)
	for v in o.data.vertices:
		v.co.x += rng.uniform(-amount, amount)
		v.co.y += rng.uniform(-amount, amount) * 0.5
		v.co.z += rng.uniform(-amount, amount)
	return o


def sweep(points: list, width: float, depth: float, mat) -> object:
	"""Żebro: prostokątny profil (szer. width, w dół o depth) wzdłuż krzywej 3D."""
	bm = bmesh.new()
	secs = []
	for k, p in enumerate(points):
		p = Vector(p)
		t = (Vector(points[min(k + 1, len(points) - 1)]) - Vector(points[max(k - 1, 0)])).normalized()
		side = t.cross(Vector((0, 0, 1)))
		side = side.normalized() if side.length > 1e-4 else Vector((1, 0, 0))
		up = Vector((0, 0, 1))
		secs.append([bm.verts.new(p + side * s * width / 2 + up * z) for s, z in ((-1, 0.05), (1, 0.05), (1, -depth), (-1, -depth))])
	for k in range(len(secs) - 1):
		a, b = secs[k], secs[k + 1]
		for i in range(4):
			bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
	bm.faces.new(secs[0][::-1])
	bm.faces.new(secs[-1])
	return _obj(bm, mat, False)
