# Dokleja warkocz (3 splecione pasma + gumka + kitka) do siatki AI, scala voxel remeshem
# i decymuje do liczby trójkątów dla gry. Zapisuje też <out>.proj.json dla project_texture.py.
# blender -b -P tools/blender/add_braid.py -- in.glb out.glb params.json
# params.json: {"img_bbox":[x0,y0,x1,y1], "img_size":[W,H], "path":[[px,py],...], "radius_px":27,
#   "tie_index":4, "tuft":[[px,py,r_px],...], "periods":2.0, "voxel":0.0035, "tris":40000}
import bpy
import json
import math
import os
import sys
from mathutils import Vector

sys.path.append(os.path.dirname(__file__))
from ref_projection import RefProjection


def _import(path: str) -> bpy.types.Object:
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=path)
	meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
	obj = meshes[0]
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	return obj


def _surface_y(obj: bpy.types.Object, x: float, z: float) -> float:
	hit, loc, _n, _i = obj.ray_cast(Vector((x, -10.0, z)), Vector((0, 1, 0)))
	return loc.y if hit else 0.0


def _catmull(pts: list, samples: int) -> list:
	out = []
	n = len(pts)
	for s in range(samples):
		t = s / (samples - 1) * (n - 1)
		i = min(int(t), n - 2)
		f = t - i
		p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, n - 1)]
		out.append(0.5 * ((2 * p1) + (-p0 + p2) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (-p0 + 3 * p1 - 3 * p2 + p3) * f * f * f))
	return out


def _smooth(vals: list, k: int) -> list:
	return [sum(vals[max(0, i - k):i + k + 1]) / len(vals[max(0, i - k):i + k + 1]) for i in range(len(vals))]


def _centerline(obj, proj: RefProjection, pts_px: list, r: float, samples: int) -> tuple:
	# Zwraca (linia środka warkocza, głębokość "podłoża" – peleryny obok warkocza).
	ctrl = [Vector((*proj.px_to_xz(p[0], p[1]),)) for p in pts_px]
	ctrl = [Vector((c[0], 0.0, c[1])) for c in ctrl]
	line = _catmull(ctrl, samples)
	base = []
	for p in line:
		side = [_surface_y(obj, p.x + s * 1.9 * r, p.z) for s in (-1.0, 1.0)]
		base.append(sum(side) / 2.0)
	base = _smooth(base, 4)
	return [Vector((p.x, y - 0.5 * r, p.z)) for p, y in zip(line, base)], base


def _flatten_old(obj, line: list, base: list, r: float, z_max: float) -> int:
	# Wciska stary, zgnieciony warkocz w powierzchnię peleryny.
	n = 0
	for v in obj.data.vertices:
		co = v.co
		if co.z > z_max or co.z < line[-1].z - r:
			continue
		i = min(range(len(line)), key=lambda k: abs(line[k].z - co.z))
		if abs(co.x - line[i].x) < 1.35 * r and co.y < base[i] - 0.05 * r:
			co.y = base[i] - 0.05 * r
			n += 1
	return n


def _tube(name: str, pts: list, radii: list) -> bpy.types.Object:
	cu = bpy.data.curves.new(name, "CURVE")
	cu.dimensions = "3D"
	cu.bevel_depth = 1.0
	cu.bevel_resolution = 4
	cu.use_fill_caps = True
	sp = cu.splines.new("POLY")
	sp.points.add(len(pts) - 1)
	for p, co, r in zip(sp.points, pts, radii):
		p.co = (co.x, co.y, co.z, 1.0)
		p.radius = r
	ob = bpy.data.objects.new(name, cu)
	bpy.context.scene.collection.objects.link(ob)
	return ob


def _braid(line: list, r: float, periods: float) -> list:
	objs = []
	n = len(line)
	for k in range(3):
		pts, radii = [], []
		for i, c in enumerate(line):
			t = i / (n - 1)
			tan = (line[min(i + 1, n - 1)] - line[max(i - 1, 0)]).normalized()
			lat = tan.cross(Vector((0, 1, 0))).normalized()
			th = 2 * math.pi * periods * t + 2 * math.pi * k / 3
			off = lat * (0.72 * r * math.sin(th)) + Vector((0, 1, 0)) * (0.5 * r * math.sin(2 * th))
			pts.append(c + off)
			# przewężenie przy krzyżowaniu, zwężenie na końcach
			taper = min(1.0, 0.55 + 4.0 * min(t, 1 - t))
			radii.append(r * 0.44 * (0.85 + 0.12 * abs(math.cos(th))) * taper)
		objs.append(_tube("Strand%d" % k, pts, radii))
	return objs


def _tuft(line: list, prof: list) -> list:
	# Kitka pod gumką: 3 kosmyki rozchodzące się i zbiegające do czubka.
	objs = []
	n = len(line)
	for k in (-1.0, 0.0, 1.0):
		pts, radii = [], []
		for i, c in enumerate(line):
			t = i / (n - 1)
			tan = (line[min(i + 1, n - 1)] - line[max(i - 1, 0)]).normalized()
			lat = tan.cross(Vector((0, 1, 0))).normalized()
			rr = prof[min(int(t * (len(prof) - 1) + 0.5), len(prof) - 1)]
			spread = math.sin(math.pi * min(t * 1.3, 1.0)) ** 0.7
			pts.append(c + lat * (k * 0.55 * rr * spread) + Vector((0, 1, 0)) * (abs(k) * 0.2 * rr))
			radii.append(rr * (0.55 if k else 0.62) * (1.0 - 0.85 * t ** 3))
		objs.append(_tube("Tuft%d" % int(k + 1), pts, _smooth(radii, 2)))
	return objs


def _tie(center: Vector, tangent: Vector, r: float) -> bpy.types.Object:
	bpy.ops.mesh.primitive_torus_add(major_radius=r * 0.72, minor_radius=r * 0.16, location=center)
	ob = bpy.context.active_object
	ob.rotation_mode = "QUATERNION"
	ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(tangent)
	return ob


def _to_mesh_and_join(main: bpy.types.Object, parts: list) -> None:
	dg = bpy.context.evaluated_depsgraph_get()
	meshes = []
	for p in parts:
		me = bpy.data.meshes.new_from_object(p.evaluated_get(dg))
		me.transform(p.matrix_world)
		ob = bpy.data.objects.new(p.name + "_m", me)
		bpy.context.scene.collection.objects.link(ob)
		bpy.data.objects.remove(p)
		meshes.append(ob)
	bpy.ops.object.select_all(action="DESELECT")
	for ob in meshes + [main]:
		ob.select_set(True)
	bpy.context.view_layer.objects.active = main
	bpy.ops.object.join()


def _apply_mod(obj: bpy.types.Object, kind: str, **props) -> None:
	m = obj.modifiers.new(kind, kind)
	for k, v in props.items():
		setattr(m, k, v)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.modifier_apply(modifier=m.name)


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	src, dst, params_path = args[0], args[1], args[2]
	with open(params_path, encoding="utf-8") as f:
		p = json.load(f)
	obj = _import(src)
	lo = [min(v.co[i] for v in obj.data.vertices) for i in range(3)]
	hi = [max(v.co[i] for v in obj.data.vertices) for i in range(3)]
	proj = RefProjection(p["img_bbox"], p["img_size"], lo, hi)
	r = proj.px_len(p["radius_px"])
	line, base = _centerline(obj, proj, p["path"], r, 80)
	tuft_px = [[t[0], t[1]] for t in p["tuft"]]
	tuft_line, tuft_base = _centerline(obj, proj, tuft_px, r, 24)
	z_max = proj.px_to_xz(0, p["flatten_from_py"])[1]
	flat = _flatten_old(obj, line + tuft_line, base + tuft_base, r, z_max)
	print("BRAID flattened verts: %d" % flat)
	parts = _braid(line, r, p["periods"])
	tie_i = len(line) - 1
	parts.append(_tie(line[tie_i], (line[tie_i] - line[tie_i - 1]).normalized(), r))
	parts += _tuft(tuft_line, [proj.px_len(t[2]) for t in p["tuft"]])
	_to_mesh_and_join(obj, parts)
	_apply_mod(obj, "REMESH", mode="VOXEL", voxel_size=p["voxel"], adaptivity=0.0)
	ratio = min(1.0, p["tris"] / max(1, len(obj.data.polygons) * 2))
	_apply_mod(obj, "DECIMATE", decimate_type="COLLAPSE", ratio=ratio, use_collapse_triangulate=True)
	bpy.ops.object.shade_smooth()
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False)
	proj.save(dst + ".proj.json")
	print("BRAID_OK tris=%d" % sum(len(pg.vertices) - 2 for pg in obj.data.polygons))


main()
