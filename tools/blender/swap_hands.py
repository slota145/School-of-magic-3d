# Podmienia dłonie siatki AI (płaskie, z rozmazaną teksturą) na dłonie starego ucznia:
# wycina dłoń AI za nadgarstkiem (tylko część połączona z czubkiem palców), wstawia dłoń
# z assets/models/student/student.glb (grupy *Hand, *Fingers*, *Thumb*) dopasowaną do kości
# Hand z joints.json (kciuk do przodu = wnętrze dłoni do ciała), z własnym materiałem i wagami
# (atrybuty "_w_<kość>": rig_student.py zachowuje te wagi zamiast liczyć automatyczne).
# blender -b -P tools/blender/swap_hands.py -- prep.glb joints.json student.glb out.glb [rękawice=#rrggbb]
import bpy
import bmesh
import json
import math
import os
import sys
from mathutils import Matrix, Vector

sys.path.append(os.path.dirname(__file__))
import cuff_shell  # noqa: E402

HAND_BONE_FRAC = 0.144 / 0.155  # kość Hand / cała dłoń (jak w fit_rig_joints.py)
HAND_GROUPS = ("Hand", "Fingers1", "Fingers2", "Fingers3", "Thumb1", "Thumb2")
CUT_R = 0.65  # promień wycinania dłoni AI (w długościach dłoni): szerzej gryzie pelerynę wiszącą za dłonią
ARM_BINS, ARM_SLICE, ARM_GAP = 16, 0.1, 0.025  # rękaw: kierunki, plasterki (część odcinka), szczelina (m)
CORE_T, CORE_R = (0.25, 1.8), 0.3  # środek dłoni AI (ziarna wycinania): zakres wzdłuż osi, promień (długości dłoni)
BEYOND_T, BEYOND_R = 0.12, 0.5  # za nadgarstkiem w tym obszarze wszystko poza powłoką rękawu wycinane
BELL_MAX, BELL_KEEP, BELL_T = 1.25, 0.3, (-0.6, 0.3)  # dzwon rękawu: promień ponad 1.25 x rękaw ściśnięty do 0.3
JUNK_REACH = 2.6  # odłamki dłoni AI usuwane do tylu długości dłoni za nadgarstkiem
STUB_LEN = 0.025  # kikut przedramienia: tylko za zaślepkę mankietu (jedn. starego modelu); dłuższy przebija ciasny rękaw
STUB_REACH = 0.08  # brzeg nadgarstka: krawędzie bliżej głowy kości Hand
STUB_SHRINK = 1.0


def _b(p) -> Vector:
	return Vector((p[0], -p[2], p[1]))  # glTF -> Blender


def _import(path: str) -> list:
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=path)
	return [o for o in bpy.data.objects if o not in before]


def _cut_ai_hand(obj, wrist: Vector, d: Vector, length: float, prof) -> int:
	# wierzchołki za nadgarstkiem połączone z czubkiem palców (z uwzględnieniem szwów UV);
	# zewnętrzna powłoka rękawu aż do brzegu zostaje (prof.shell)
	bm = bmesh.new()
	bm.from_mesh(obj.data)
	key = lambda v: tuple(round(c, 5) for c in v.co)  # noqa: E731
	def inside(v) -> bool:  # za nadgarstkiem szeroko, w mankiecie tylko blisko osi (sam mankiet zostaje)
		t = (v.co - wrist).dot(d)
		r = ((v.co - wrist) - d * t).length
		return (0.0 < t < 1.3 * length and r < CUT_R * length) or (-0.3 * length < t <= 0.0 and r < 0.4 * length)
	def core(v) -> bool:  # środek dłoni: na osi, za nadgarstkiem (palce AI bywają dłuższe)
		t = (v.co - wrist).dot(d)
		return CORE_T[0] * length < t < CORE_T[1] * length and ((v.co - wrist) - d * t).length < CORE_R * length

	cand = {v for v in bm.verts if (inside(v) or core(v)) and not prof.shell(v.co)}
	same = {}
	for v in cand:
		same.setdefault(key(v), []).append(v)
	# ziarna: cały środek dłoni (najdalszy punkt bywa rogiem peleryny i dłoń AI zostawała)
	seeds = {v for v in cand if core(v)} or {max(cand, key=lambda v: (v.co - wrist).dot(d))}
	seen, stack = set(seeds), list(seeds)
	while stack:
		v = stack.pop()
		for nb in [e.other_vert(v) for e in v.link_edges] + same[key(v)]:
			if nb in cand and nb not in seen:
				seen.add(nb)
				stack.append(nb)
	# poszarpany brzeg rękawu i płaty dłoni AI za nadgarstkiem, niepołączone z dłonią (nie powłoka rękawu)
	def beyond(v) -> bool:
		t = (v.co - wrist).dot(d)
		return t > BEYOND_T * length and ((v.co - wrist) - d * t).length < BEYOND_R * length

	seen |= {v for v in cand if beyond(v)}
	bmesh.ops.delete(bm, geom=list(seen), context="VERTS")
	# oderwane odłamki dłoni AI (małe wyspy przy nadgarstku i dalej wzdłuż osi dłoni: palce AI bywają dłuższe)
	def near_axis(v) -> bool:
		t = (v.co - wrist).dot(d)
		return 0.0 < t < JUNK_REACH * length and ((v.co - wrist) - d * t).length < length

	near = {v for v in bm.verts if (v.co - wrist).length < 1.6 * length or near_axis(v)}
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


def _seg(p: Vector, a: Vector, b: Vector) -> tuple:
	ab = b - a
	t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
	return (p - (a + ab * t)).length, t


def _arm_weights(obj, side: str, sh: Vector, el: Vector, wr: Vector, radius: float, prof) -> int:
	# Rękaw od połowy ramienia do nadgarstka: tylko UpperArm/LowerArm (auto-wagi przy szerokich
	# rękawach blisko tułowia łapią biodra i mankiet zostaje przy ciele).
	# W każdym kierunku i plasterku wokół osi tylko warstwa najbliższa osi (do pierwszej szczeliny):
	# rogi szerokiej peleryny obok dłoni w pozie A nie idą za ręką.
	me = obj.data
	names = [side + "UpperArm", side + "LowerArm"]
	attrs = {n: me.attributes.get("_w_" + n) or me.attributes.new("_w_" + n, "FLOAT", "POINT") for n in names}
	x_min = abs(sh.x) + 0.03
	axis = (wr - el).normalized()
	u = axis.orthogonal().normalized()
	w = axis.cross(u)
	cells: dict = {}
	for v in me.vertices:
		if v.co.x * (1 if sh.x > 0 else -1) < x_min:
			continue
		du, tu = _seg(v.co, sh, el)
		dl, tl = _seg(v.co, el, wr)
		# za połową przedramienia (rzut) zawsze przedramię: dzwon zwisa w pozie A ku tułowiowi i bywa bliżej linii ramienia
		s = tu if du < dl and tl < 0.5 else 1.0 + tl
		cuff = s >= 1.5 and prof.shell(v.co)  # zwisający koniec dzwonu za nadgarstkiem też za przedramieniem
		if not cuff and (s < 0.4 or min(du, dl) > (radius if s < 1.0 else 1.3 * radius) or (s >= 2.0 and dl > 0.5 * radius)):
			continue
		rel = v.co - (el if s >= 1.0 else sh)
		ang = (math.atan2(rel.dot(w), rel.dot(u)) / math.tau) % 1.0
		key = (int(ang * ARM_BINS) % ARM_BINS, int(s / ARM_SLICE))
		cells.setdefault(key, []).append((min(du, dl), v.index, s))
	n = 0
	for pts in cells.values():
		pts.sort()
		for i, (r, vi, s) in enumerate(pts):
			if i and r - pts[i - 1][0] > ARM_GAP:
				break  # dalej już coś innego niż rękaw
			lower = min(1.0, max(0.0, (s - 0.85) / 0.3))
			attrs[names[0]].data[vi].value = 1.0 - lower
			attrs[names[1]].data[vi].value = lower
			n += 1
	return n


def _tighten_bell(obj, side: str, wrist: Vector, d: Vector, length: float, prof) -> int:
	# Zwisający dzwon rękawu (poza A) przy opuszczonej ręce sztywno sterczy w bok płatem:
	# część rękawu (waga przedramienia) dalej od osi niż BELL_MAX x promień rękawu ściągnięta do osi.
	attr = obj.data.attributes.get("_w_%sLowerArm" % side)
	radii = sorted(r for r in prof.r_out.values() if r > 0.0)
	if attr is None or not radii:
		return 0
	r_max = BELL_MAX * radii[len(radii) // 2]
	n = 0
	for v in obj.data.vertices:
		if attr.data[v.index].value < 0.5:
			continue
		rel = v.co - wrist
		t = rel.dot(d)
		if not BELL_T[0] * length < t < BELL_T[1] * length:
			continue
		rv = rel - d * t
		r = rv.length
		if r > r_max:
			v.co = wrist + d * t + rv * ((r_max + (r - r_max) * BELL_KEEP) / r)
			n += 1
	return n


def _glove(ob, hex_color: str) -> None:
	# rękawice z referencji: jednolity kolor zamiast skóry dłoni
	c = [int(hex_color.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
	col = tuple(x ** 2.2 for x in c) + (1.0,)  # sRGB -> liniowy
	mat = bpy.data.materials.get("Glove") or bpy.data.materials.new("Glove")
	mat.use_nodes = True
	mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col
	mat.diffuse_color = col
	ob.data.materials.clear()
	ob.data.materials.append(mat)


def main() -> None:
	a = sys.argv[sys.argv.index("--") + 1:]
	src, joints_path, old_path, dst = a[:4]
	glove = a[4] if len(a) > 4 and a[4] else ""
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
	parts, hands = [], []
	for side, sx in (("Left", 1.0), ("Right", -1.0)):
		w = _b((hand[2][0] * sx, hand[2][1], hand[2][2]))
		t = _b((hand[3][0] * sx, hand[3][1], hand[3][2]))
		d = (t - w).normalized()
		length = (t - w).length / HAND_BONE_FRAC
		mirror = lambda p: _b((p[0] * sx, p[1], p[2]))  # noqa: E731
		prof = cuff_shell.CuffProfile(obj.data.vertices, w, d, length, abs(mirror(upper[2]).x) + 0.03)
		print("CUFF %s brzeg (cm) %s" % (side, " ".join(str(s + 1) for s in prof.rim.values())))
		cut = _cut_ai_hand(obj, w, d, length, prof)
		arm_n = _arm_weights(obj, side, mirror(upper[2]), mirror(lower[2]), mirror(lower[3]), 0.9 * length, prof)
		print("ARM %s rękaw %d wierzchołków, dzwon %d" % (side, arm_n, _tighten_bell(obj, side, w, d, length, prof)))
		hands.append(_old_hand(old_mesh, arm, side, w, d, length))
		if glove:
			_glove(hands[-1], glove)
		parts.append(cuff_shell.cap(prof, obj, side))
		parts.append(cuff_shell.lining(prof, obj, side))
		print("HAND %s wycięto %d wierzchołków AI" % (side, cut))
	for o in old:
		bpy.data.objects.remove(o)
	parts += hands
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
