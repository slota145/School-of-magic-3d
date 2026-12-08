# Podmienia dłonie siatki AI (płaskie, z rozmazaną teksturą) na dłonie starego ucznia:
# wycina dłoń AI za nadgarstkiem (tylko część połączona z czubkiem palców), wstawia dłoń
# z assets/models/student/student.glb (grupy *Hand, *Fingers*, *Thumb*) dopasowaną do kości
# Hand z joints.json (kciuk do przodu = wnętrze dłoni do ciała), z własnym materiałem i wagami
# (atrybuty "_w_<kość>": rig_student.py zachowuje te wagi zamiast liczyć automatyczne).
# blender -b -P tools/blender/swap_hands.py -- prep.glb joints.json student.glb out.glb
import bpy
import bmesh
import json
import math
import sys
from mathutils import Matrix, Vector

HAND_BONE_FRAC = 0.144 / 0.155  # kość Hand / cała dłoń (jak w fit_rig_joints.py)
HAND_GROUPS = ("Hand", "Fingers1", "Fingers2", "Fingers3", "Thumb1", "Thumb2")
STUB_LEN = 0.07  # długość kikuta przedramienia (jednostki starego modelu, przed skalowaniem)
STUB_REACH = 0.08  # brzeg nadgarstka: krawędzie bliżej głowy kości Hand
STUB_SHRINK = 1.0
CAP_DEPTH = 0.02  # zaślepka mankietu: tyle w głąb od końca rękawu (m)
CAP_BINS = 24
CAP_INSET = 0.92  # promień zaślepki względem wnętrza rękawu
CAP_COLOR = (0.06, 0.065, 0.09, 1.0)


def _b(p) -> Vector:
	return Vector((p[0], -p[2], p[1]))  # glTF -> Blender


def _import(path: str) -> list:
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=path)
	return [o for o in bpy.data.objects if o not in before]


def _cut_ai_hand(obj, wrist: Vector, d: Vector, length: float) -> int:
	# wierzchołki za nadgarstkiem połączone z czubkiem palców (z uwzględnieniem szwów UV)
	bm = bmesh.new()
	bm.from_mesh(obj.data)
	key = lambda v: tuple(round(c, 5) for c in v.co)  # noqa: E731
	def inside(v) -> bool:  # za nadgarstkiem szeroko, w mankiecie tylko blisko osi (sam mankiet zostaje)
		t = (v.co - wrist).dot(d)
		r = ((v.co - wrist) - d * t).length
		return (0.0 < t < 1.3 * length and r < 0.9 * length) or (-0.3 * length < t <= 0.0 and r < 0.4 * length)
	cand = {v for v in bm.verts if inside(v)}
	same = {}
	for v in cand:
		same.setdefault(key(v), []).append(v)
	start = max(cand, key=lambda v: (v.co - wrist).dot(d))
	seen, stack = {start}, [start]
	while stack:
		v = stack.pop()
		for nb in [e.other_vert(v) for e in v.link_edges] + same[key(v)]:
			if nb in cand and nb not in seen:
				seen.add(nb)
				stack.append(nb)
	bmesh.ops.delete(bm, geom=list(seen), context="VERTS")
	# oderwane odłamki dłoni AI (małe wyspy przy nadgarstku)
	near = {v for v in bm.verts if (v.co - wrist).length < 1.6 * length}
	same = {}
	for v in near:
		same.setdefault(key(v), []).append(v)
	done, junk = set(), []
	for v0 in near:
		if v0 in done:
			continue
		isl, stack, big = {v0}, [v0], False
		while stack and not big:
			v = stack.pop()
			for nb in [e.other_vert(v) for e in v.link_edges] + same.get(key(v), []):
				if nb not in isl:
					if nb not in near or len(isl) > 400:
						big = True
						break
					isl.add(nb)
					stack.append(nb)
		done |= isl
		if not big:
			junk += list(isl)
	bmesh.ops.delete(bm, geom=junk, context="VERTS")
	bm.to_mesh(obj.data)
	bm.free()
	return len(seen) + len(junk)


def _add_stub(bm, arm, side: str) -> None:
	# Otwarty brzeg nadgarstka wyciągnięty w głąb mankietu (kawałek przedramienia, waga LowerArm):
	# przy zgięciu nadgarstka nie widać przerwy między dłonią a rękawem.
	h0 = arm.matrix_world @ arm.data.bones[side + "Hand"].head_local
	back = (arm.matrix_world @ arm.data.bones[side + "LowerArm"].head_local - h0).normalized()
	layer = bm.verts.layers.float.new("_stub")
	edges = [e for e in bm.edges if e.is_boundary and all((v.co - h0).length < STUB_REACH for v in e.verts)]
	ring = {v for e in edges for v in e.verts}
	center = sum((v.co for v in ring), Vector()) / max(len(ring), 1)
	geom = bmesh.ops.extrude_edge_only(bm, edges=edges)["geom"]
	for v in (g for g in geom if isinstance(g, bmesh.types.BMVert)):
		v.co = center + (v.co - center) * STUB_SHRINK + back * STUB_LEN
		v[layer] = 1.0
	# nowe ścianki na zewnątrz (od osi kikuta)
	inward = []
	for f in (g for g in geom if isinstance(g, bmesh.types.BMFace)):
		c = f.calc_center_median() - center
		if f.normal.dot(c - back * c.dot(back)) < 0.0:
			inward.append(f)
	bmesh.ops.reverse_faces(bm, faces=inward)
	print("STUB %s brzeg %d krawędzi" % (side, len(edges)))


def _old_hand(src, arm, side: str, wrist: Vector, d: Vector, length: float) -> bpy.types.Object:
	ob = src.copy()
	ob.data = src.data.copy()
	bpy.context.scene.collection.objects.link(ob)
	names = {side + n for n in HAND_GROUPS}
	gid = {g.index for g in ob.vertex_groups if g.name in names}
	bm = bmesh.new()
	bm.from_mesh(ob.data)
	# import glTF rozcina siatkę na szwach UV: zszycie, żeby brzegiem był tylko otwór nadgarstka
	bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
	dl = bm.verts.layers.deform.active
	drop = [v for v in bm.verts if sum(w for g, w in v[dl].items() if g in gid) < 0.5]
	bmesh.ops.delete(bm, geom=drop, context="VERTS")
	_add_stub(bm, arm, side)
	bm.to_mesh(ob.data)
	bm.free()
	stub = ob.data.attributes["_stub"]
	lower = ob.data.attributes.new("_w_%sLowerArm" % side, "FLOAT", "POINT")
	for i, s in enumerate(stub.data):
		lower.data[i].value = s.value
	# wagi dłoni -> atrybuty "_w_<kość>" (glTF zapisuje atrybuty z "_", grup wierzchołków bez szkieletu nie)
	for g in ob.vertex_groups:
		if g.name in names:
			attr = ob.data.attributes.new("_w_" + g.name, "FLOAT", "POINT")
			for v in ob.data.vertices:
				w = next((x.weight for x in v.groups if x.group == g.index), 0.0)
				attr.data[v.index].value = w * (1.0 - stub.data[v.index].value)
	ob.data.attributes.remove(ob.data.attributes["_stub"])
	ob.vertex_groups.clear()
	bones = arm.data.bones
	h0 = arm.matrix_world @ bones[side + "Hand"].head_local
	tip0 = arm.matrix_world @ bones[side + "Fingers3"].tail_local
	th0 = arm.matrix_world @ bones[side + "Thumb1"].head_local
	d0 = (tip0 - h0).normalized()
	s0 = ((th0 - h0) - d0 * (th0 - h0).dot(d0)).normalized()
	fwd = Vector((0.0, -1.0, 0.0))
	s1 = (fwd - d * fwd.dot(d)).normalized()  # kciuk do przodu
	r0 = Matrix((d0, s0, d0.cross(s0))).transposed()
	r1 = Matrix((d, s1, d.cross(s1))).transposed()
	k = length / (tip0 - h0).length
	rot = r1 @ r0.transposed()
	offset = wrist - d * 0.012 * k  # nasada dłoni lekko w mankiecie
	ob.data.transform(Matrix.Translation(-h0))
	ob.data.transform(rot.to_4x4() @ Matrix.Scale(k, 4))
	ob.data.transform(Matrix.Translation(offset))
	ob.matrix_world = Matrix.Identity(4)
	# zapisane normalne starej dłoni miejscami patrzą do środka -> otoczka (outline) przebija grzbiet
	bpy.context.view_layer.objects.active = ob
	bpy.ops.mesh.customdata_custom_splitnormals_clear()
	for p in ob.data.polygons:
		p.use_smooth = True
	return ob


def _cuff_cap(obj, side: str, wrist: Vector, d: Vector, length: float, x_min: float) -> bpy.types.Object:
	# Ciemny dysk w głębi mankietu (kształt z przekroju rękawu): nie widać pustego wnętrza dzwonu
	# i śmieci z tekstury w środku rękawa. Waga 100% LowerArm, jak koniec rękawa.
	sgn = 1.0 if wrist.x > 0 else -1.0
	pts = []
	for v in obj.data.vertices:
		rel = v.co - wrist
		t = rel.dot(d)
		if v.co.x * sgn > x_min and -0.6 * length < t < 0.6 * length and (rel - d * t).length < 0.8 * length:
			pts.append((t, rel - d * t))
	ts = sorted(p[0] for p in pts)
	t_cap = ts[int(0.98 * (len(ts) - 1))] - CAP_DEPTH
	u = d.orthogonal().normalized()
	w = d.cross(u)
	bins = [[] for _i in range(CAP_BINS)]
	for t, r in pts:
		if abs(t - t_cap) < 0.012:
			ang = (math.atan2(r.dot(w), r.dot(u)) / math.tau) % 1.0
			bins[int(ang * CAP_BINS) % CAP_BINS].append(r.length)
	rad = [min(b) * CAP_INSET if b else None for b in bins]
	known = [i for i, r in enumerate(rad) if r]
	safe = min(rad[k] for k in known)
	rad = [r if r else safe for r in rad]  # puste kierunki: najmniejszy promień (nie wystaje z rękawu)
	c = wrist + d * t_cap
	verts = [c] + [c + (u * math.cos(a) + w * math.sin(a)) * rad[i]
		for i, a in enumerate(math.tau * (i + 0.5) / CAP_BINS for i in range(CAP_BINS))]
	faces = [(0, 1 + i, 1 + (i + 1) % CAP_BINS) for i in range(CAP_BINS)]
	me = bpy.data.meshes.new("CuffCap")
	me.from_pydata(verts, [], faces)
	for p in me.polygons:  # przód dysku w stronę dłoni
		if p.normal.dot(d) < 0.0:
			p.flip()
	me.uv_layers.new()
	attr = me.attributes.new("_w_%sLowerArm" % side, "FLOAT", "POINT")
	for a in attr.data:
		a.value = 1.0
	mat = bpy.data.materials.get("CuffShadow") or bpy.data.materials.new("CuffShadow")
	mat.diffuse_color = CAP_COLOR
	mat.use_nodes = True
	mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = CAP_COLOR
	me.materials.append(mat)
	ob = bpy.data.objects.new("CuffCap" + side, me)
	bpy.context.scene.collection.objects.link(ob)
	print("CAP %s promień %.3f-%.3f, %d pustych kierunków" % (side, min(rad), max(rad), CAP_BINS - len(known)))
	return ob


def _seg(p: Vector, a: Vector, b: Vector) -> tuple:
	ab = b - a
	t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
	return (p - (a + ab * t)).length, t


def _arm_weights(obj, side: str, sh: Vector, el: Vector, wr: Vector, radius: float) -> int:
	# Rękaw od połowy ramienia do nadgarstka: tylko UpperArm/LowerArm (auto-wagi przy szerokich
	# rękawach blisko tułowia łapią biodra i mankiet zostaje przy ciele).
	me = obj.data
	names = [side + "UpperArm", side + "LowerArm"]
	attrs = {n: me.attributes.get("_w_" + n) or me.attributes.new("_w_" + n, "FLOAT", "POINT") for n in names}
	x_min = abs(sh.x) + 0.03
	n = 0
	for v in me.vertices:
		if v.co.x * (1 if sh.x > 0 else -1) < x_min:
			continue
		du, tu = _seg(v.co, sh, el)
		dl, tl = _seg(v.co, el, wr)
		s = tu if du < dl else 1.0 + tl
		if s < 0.4 or min(du, dl) > (radius if s < 1.0 else 1.3 * radius) or (s >= 2.0 and dl > 0.5 * radius):
			continue
		lower = min(1.0, max(0.0, (s - 0.85) / 0.3))
		attrs[names[0]].data[v.index].value = 1.0 - lower
		attrs[names[1]].data[v.index].value = lower
		n += 1
	return n


def main() -> None:
	a = sys.argv[sys.argv.index("--") + 1:]
	src, joints_path, old_path, dst = a[:4]
	j = json.load(open(joints_path, encoding="utf-8"))
	hand = [b for b in j["SIDE"] if b[0] == "Hand"][0]
	upper = [b for b in j["SIDE"] if b[0] == "UpperArm"][0]
	lower = [b for b in j["SIDE"] if b[0] == "LowerArm"][0]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	obj = [o for o in _import(src) if o.type == "MESH"][0]
	old = _import(old_path)
	arm = [o for o in old if o.type == "ARMATURE"][0]
	old_mesh = max((o for o in old if o.type == "MESH"), key=lambda o: len(o.data.vertices))
	old_mesh.data.transform(old_mesh.matrix_world)
	old_mesh.parent = None
	old_mesh.matrix_world = Matrix.Identity(4)
	parts = []
	for side, sx in (("Left", 1.0), ("Right", -1.0)):
		w = _b((hand[2][0] * sx, hand[2][1], hand[2][2]))
		t = _b((hand[3][0] * sx, hand[3][1], hand[3][2]))
		d = (t - w).normalized()
		length = (t - w).length / HAND_BONE_FRAC
		cut = _cut_ai_hand(obj, w, d, length)
		mirror = lambda p: _b((p[0] * sx, p[1], p[2]))  # noqa: E731
		arm_n = _arm_weights(obj, side, mirror(upper[2]), mirror(lower[2]), mirror(lower[3]), 0.9 * length)
		print("ARM %s rękaw %d wierzchołków" % (side, arm_n))
		parts.append(_old_hand(old_mesh, arm, side, w, d, length))
		parts.append(_cuff_cap(obj, side, w, d, length, abs(mirror(upper[2]).x) + 0.03))
		print("HAND %s wycięto %d wierzchołków AI" % (side, cut))
	for o in old:
		bpy.data.objects.remove(o)
	for p in parts:  # wspólna nazwa UV, żeby join nie zrobił drugiej mapy
		if not p.data.uv_layers:
			p.data.uv_layers.new()
		p.data.uv_layers[0].name = obj.data.uv_layers[0].name
	bpy.ops.object.select_all(action="DESELECT")
	for o in parts + [obj]:
		o.select_set(True)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.join()
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_attributes=True)
	print("HANDS_OK")


main()
