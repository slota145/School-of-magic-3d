# Rig humanoidalny (nazwy kości wg SkeletonProfileHumanoid Godota) + automatyczne wagi.
# Użycie: blender -b -P rig_student.py -- <in.glb> <out.glb> [test_pose_out.glb] [--joints stawy.json]
# --joints: JSON nadpisujący stałe modułu (SPINE, SIDE, ROBE_*, FINGERS, ...) – inna postać/wzrost/poza
#   (np. assets/models/professor/professor_joints.json, T-pose 1.8 m).
# Wejście (model po prep_model.py): `git show f543b93:assets/models/student/student.glb > in.glb`
import json
import sys
from math import atan2, cos, degrees, pi, radians, sin
import bmesh
import bpy
from mathutils import Matrix, Vector

args: list = sys.argv[sys.argv.index("--") + 1:]
_joints: str = ""
if "--joints" in args:
	_joints = args.pop(args.index("--joints") + 1)
	args.remove("--joints")

# Pozycje stawów we współrzędnych glTF (x: lewa postaci +, y: góra, z: przód). A-pose, wzrost 1.7 m.
SPINE: list = [
	("Hips", None, (0, 0.90, 0.0), (0, 1.02, 0.0)),
	("Spine", "Hips", (0, 1.02, 0.0), (0, 1.15, -0.01)),
	("Chest", "Spine", (0, 1.15, -0.01), (0, 1.27, -0.02)),
	("UpperChest", "Chest", (0, 1.27, -0.02), (0, 1.40, -0.03)),
	("Neck", "UpperChest", (0, 1.40, -0.03), (0, 1.48, -0.02)),
	("Head", "Neck", (0, 1.48, -0.02), (0, 1.70, -0.01)),
]
# Strona lewa (+x); prawa to lustro.
SIDE: list = [
	("Shoulder", "UpperChest", (0.03, 1.38, -0.03), (0.17, 1.37, -0.03)),
	("UpperArm", "Shoulder", (0.17, 1.37, -0.03), (0.32, 1.15, 0.0)),
	("LowerArm", "UpperArm", (0.32, 1.15, 0.0), (0.46, 0.94, 0.06)),
	("Hand", "LowerArm", (0.46, 0.94, 0.06), (0.53, 0.82, 0.10)),
	("UpperLeg", "Hips", (0.09, 0.90, 0.0), (0.10, 0.49, 0.0)),
	("LowerLeg", "UpperLeg", (0.10, 0.49, 0.0), (0.11, 0.09, -0.04)),
	("Foot", "LowerLeg", (0.11, 0.09, -0.04), (0.12, 0.03, 0.07)),
	("Toes", "Foot", (0.12, 0.03, 0.07), (0.12, 0.02, 0.15)),
]


# Łańcuchy szaty: (nazwa, kąt wokół bioder w stopniach; 0 = przód, 90 = lewa strona postaci)
ROBE_CHAINS: list = [("RobeL", 90.0), ("RobeR", -90.0), ("RobeBL", 150.0), ("RobeBR", -150.0)]
# Przednie poły (|kąt| < FRONT_ANGLE) idą za udem, żeby noga nie przebijała szaty
FRONT_ANGLE: float = 45.0
FRONT_BLEND: float = 30.0
FRONT_LEG_FOLLOW: float = 0.8
ROBE_TOP: float = 0.88
ROBE_HEM: float = 0.25
ROBE_SEGMENTS: int = 3
ROBE_RADIUS: float = 0.17
ARM_KEEP: float = 0.1  # z gotowymi wagami rękawów: auto-wagi ręki zostają tylko tak blisko kości
WEB_REACH: float = 0.2  # błony dłoń-szata usuwane tak blisko kości dłoni/przedramienia
SPLIT_REACH: float = 0.2  # przy dłoni/przedramieniu wierzchołki AI całe za ręką albo za szatą
SPLIT_ARM: float = 0.5  # tyle wagi ręki, żeby wierzchołek spoza rękawu poszedł za ręką
ROBE_FLOOR: float = 0.12  # niżej tylko buty: zostają przy nogach
LEG_CORE: float = 0.055  # bliżej osi nogi = noga
LEG_BLEND: float = 0.09  # strefa przejścia noga -> szata
HAND_BONES: dict = {}  # z joints.json (swap_hands.py): kości palców starej dłoni; puste = szablon FINGERS/THUMB


if _joints:
	globals().update(json.load(open(_joints, encoding="utf-8")))


def to_blender(p: tuple) -> Vector:
	return Vector((p[0], -p[2], p[1]))


def build_bones() -> list:
	bones: list = list(SPINE)
	for side, sx in (("Left", 1), ("Right", -1)):
		for name, parent, h, t in SIDE:
			par = parent if parent in ("UpperChest", "Hips") else side + parent
			bones.append((side + name, par, (h[0] * sx, h[1], h[2]), (t[0] * sx, t[1], t[2])))
	return bones


def robe_bones() -> list:
	bones: list = []
	step: float = (ROBE_TOP - ROBE_HEM) / ROBE_SEGMENTS
	for name, ang in ROBE_CHAINS:
		x, z = ROBE_RADIUS * sin(radians(ang)), ROBE_RADIUS * cos(radians(ang))
		for i in range(ROBE_SEGMENTS):
			par = "Hips" if i == 0 else "%s%d" % (name, i)
			bones.append(("%s%d" % (name, i + 1), par, (x, ROBE_TOP - i * step, z), (x, ROBE_TOP - (i + 1) * step, z)))
	return bones


def seg_dist(p: Vector, a: Vector, b: Vector) -> tuple:
	ab = b - a; t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
	return (p - (a + ab * t)).length, t


def weight_robe(mesh, arm_data) -> int:
	# Wierzchołki szaty (daleko od nóg, poniżej bioder) -> łańcuchy szaty zamiast nóg
	legs = [arm_data.bones[n] for n in ("LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg")]
	arm_bones = [arm_data.bones[sd + n] for sd in ("Left", "Right") for n in ("LowerArm", "Hand")]
	groups = {g.name: g for g in mesh.vertex_groups}
	for name, _ang in ROBE_CHAINS:
		for i in range(ROBE_SEGMENTS):
			n = "%s%d" % (name, i + 1)
			if n not in groups:
				groups[n] = mesh.vertex_groups.new(name=n)
	angs = [(n, radians(a)) for n, a in ROBE_CHAINS]
	step: float = (ROBE_TOP - ROBE_HEM) / ROBE_SEGMENTS
	count = 0
	for v in mesh.data.vertices:
		x, z, y = v.co.x, -v.co.y, v.co.z  # -> glTF
		# poniżej rąbka (np. peleryna dłuższa od sukienki) też szata, jeśli daleko od nóg; buty nie
		if y > ROBE_TOP + 0.03 or y < ROBE_FLOOR:
			continue
		arm_w = sum(g.weight for g in v.groups if "Arm" in mesh.vertex_groups[g.group].name or "Hand" in mesh.vertex_groups[g.group].name)
		# dłonie i rękawy zostają przy rękach; z gotowymi wagami (swap_hands) rękaw = tylko one,
		# a róg peleryny wiszący w pozie A przy dłoni (auto-wagi ręki) idzie za szatą
		if _preset:
			if v.index in _preset or (arm_w > 0.2 and min(seg_dist(v.co, b.head_local, b.tail_local)[0] for b in arm_bones) < ARM_KEEP):
				continue
		elif arm_w > 0.2 and abs(x) > 0.23:
			continue
		d = min(seg_dist(v.co, b.head_local, b.tail_local)[0] for b in legs)
		robe = max(0.0, min(1.0, (d - LEG_CORE) / LEG_BLEND))
		top_fade = max(0.0, min(1.0, (ROBE_TOP + 0.03 - y) / 0.08))
		robe *= top_fade
		if robe <= 0.0:
			continue
		a = atan2(x, z)
		front = max(0.0, min(1.0, (FRONT_ANGLE + FRONT_BLEND - degrees(abs(a))) / FRONT_BLEND))
		for vg in list(v.groups):
			vg.weight *= (1.0 - robe)
		if front > 0.0:  # przednia poła: udo + biodra
			leg = "LeftUpperLeg" if x >= 0.0 else "RightUpperLeg"
			groups[leg].add([v.index], robe * front * FRONT_LEG_FOLLOW, "ADD")
			groups["Hips"].add([v.index], robe * front * (1.0 - FRONT_LEG_FOLLOW), "ADD")
		chain_w: float = robe * (1.0 - front)
		if chain_w <= 0.0:
			count += 1
			continue
		# interpolacja między dwoma najbliższymi łańcuchami po kącie
		ds = sorted(((abs((a - ca + pi) % (2 * pi) - pi), n) for n, ca in angs))[:2]
		w1 = ds[1][0] / (ds[0][0] + ds[1][0] + 1e-6)
		seg = min(ROBE_SEGMENTS - 1, max(0, int((ROBE_TOP - y) / step)))
		for (dd, n), w in ((ds[0], w1), (ds[1], 1.0 - w1)):
			groups["%s%d" % (n, seg + 1)].add([v.index], chain_w * w, "ADD")
		count += 1
	return count


# Palce: dłoń z generatora ma palce bez kości. Cztery palce = jeden łańcuch (zginają się razem),
# kciuk = dwie kości. Pozycje w układzie dłoni (t: wzdłuż kości Hand, s: w bok ku kciukowi/przodowi,
# n: od wnętrza ku grzbietowi dłoni), w metrach od nasady kości Hand.
FINGERS: list = [("Fingers1", "Hand", (0.085, 0.0, -0.012), (0.11, 0.0, -0.014)),
	("Fingers2", "Fingers1", (0.11, 0.0, -0.014), (0.13, 0.0, -0.014)),
	("Fingers3", "Fingers2", (0.13, 0.0, -0.014), (0.155, 0.0, -0.012))]
THUMB: list = [("Thumb1", "Hand", (0.02, 0.045, -0.03), (0.058, 0.064, -0.04)),
	("Thumb2", "Thumb1", (0.058, 0.064, -0.04), (0.098, 0.072, -0.045))]
KNUCKLE_T: tuple = (0.072, 0.095)  # przejście dłoń -> palce
FINGER_JOINT_BLEND: float = 0.012
THUMB_S: tuple = (0.042, 0.056)  # przejście dłoń -> kciuk (w bok)
THUMB_T_MAX: float = 0.112
# Obszar dłoni w układzie (t, s, n): poza nim (szata, rękaw) wagi palców nie są nadawane
HAND_BOX: tuple = ((-0.03, 0.18), (-0.07, 0.09), (-0.075, 0.035))


def hand_frame(side: str) -> tuple:
	sx = 1 if side == "Left" else -1
	h, t = [Vector(p) for p in [x for x in SIDE if x[0] == "Hand"][0][2:]]
	h.x *= sx; t.x *= sx
	ax = (t - h).normalized()
	lat = (Vector((0, 0, 1)) - ax * ax.z).normalized()
	nrm = ax.cross(lat) * (-sx)
	return h, ax, lat, nrm


def finger_bones() -> list:
	bones: list = []
	if HAND_BONES:  # kości palców przeniesione ze starej dłoni (swap_hands.py)
		for side in ("Left", "Right"):
			for name, parent, a, b in HAND_BONES[side]:
				bones.append((side + name, side + parent, tuple(a), tuple(b)))
		return bones
	for side in ("Left", "Right"):
		h, ax, lat, nrm = hand_frame(side)
		pt = lambda c: tuple(h + ax * c[0] + lat * c[1] + nrm * c[2])  # noqa: E731
		for name, parent, a, b in FINGERS + THUMB:
			bones.append((side + name, side + parent, pt(a), pt(b)))
	return bones


def _ramp(x: float, a: float, b: float) -> float:
	return max(0.0, min(1.0, (x - a) / (b - a)))


def weight_fingers(mesh) -> int:
	"""Część wagi kości Hand przechodzi na palce/kciuk wg położenia w układzie dłoni."""
	groups = {g.name: g for g in mesh.vertex_groups}
	count = 0
	for side in ("Left", "Right"):
		h, ax, lat, nrm = hand_frame(side)
		hand = groups[side + "Hand"]
		for n, _p, _a, _b in FINGERS + THUMB:
			if side + n not in groups:
				groups[side + n] = mesh.vertex_groups.new(name=side + n)
		for v in mesh.data.vertices:
			wh = next((g.weight for g in v.groups if g.group == hand.index), 0.0)
			if wh <= 0.0:
				continue
			p = Vector((v.co.x, v.co.z, -v.co.y)) - h  # -> glTF
			t, s, n = p.dot(ax), p.dot(lat), p.dot(nrm)
			if not all(lo <= c <= hi for c, (lo, hi) in zip((t, s, n), HAND_BOX)):
				continue
			thumb = _ramp(s, *THUMB_S) * (1.0 - _ramp(t, THUMB_T_MAX, THUMB_T_MAX + 0.01)) * _ramp(t, 0.0, 0.03)
			fing = _ramp(t, *KNUCKLE_T) * (1.0 - thumb)
			if thumb + fing <= 0.0:
				continue
			shares: dict = {}
			if thumb > 0.0:
				tb = _ramp(t, THUMB[1][2][0] - FINGER_JOINT_BLEND, THUMB[1][2][0] + FINGER_JOINT_BLEND)
				shares["Thumb1"] = thumb * (1.0 - tb); shares["Thumb2"] = thumb * tb
			if fing > 0.0:
				j1 = _ramp(t, FINGERS[1][2][0] - FINGER_JOINT_BLEND, FINGERS[1][2][0] + FINGER_JOINT_BLEND)
				j2 = _ramp(t, FINGERS[2][2][0] - FINGER_JOINT_BLEND, FINGERS[2][2][0] + FINGER_JOINT_BLEND)
				shares["Fingers1"] = fing * (1.0 - j1); shares["Fingers2"] = fing * (j1 - j2); shares["Fingers3"] = fing * j2
			moved = 0.0
			for n, w in shares.items():
				if w > 0.0:
					groups[side + n].add([v.index], wh * w, "ADD"); moved += w
			hand.add([v.index], wh * (1.0 - moved), "REPLACE")
			count += 1
	return count


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args[0])
mesh = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]

# Zespawanie szwów UV, żeby bone heat widział jedną bryłę (UV zostają w pętlach)
bpy.context.view_layer.objects.active = mesh
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.0001)
bpy.ops.object.mode_set(mode="OBJECT")

# Wierzchołki z atrybutami "_w_<kość>" (np. dłonie ze swap_hands.py) mają gotowe wagi – zachowaj je
_preset: dict = {}
_bone_names: dict = {b[0].upper(): b[0] for b in build_bones() + finger_bones()}  # glTF pisze nazwy wielkimi
for _a in [a for a in mesh.data.attributes if a.name.lower().startswith("_w_")]:
	_bone = _bone_names[_a.name[3:].upper()]
	for _i, _d in enumerate(_a.data):
		if _d.value > 0.0:
			_preset.setdefault(_i, {})[_bone] = _d.value
for _a in [a.name for a in mesh.data.attributes if a.name.lower().startswith("_w_")]:
	mesh.data.attributes.remove(mesh.data.attributes[_a])

arm_data = bpy.data.armatures.new("StudentSkeleton")
arm = bpy.data.objects.new("Skeleton", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm


def add_bones(bones: list) -> None:
	bpy.context.view_layer.objects.active = arm
	bpy.ops.object.mode_set(mode="EDIT")
	for name, parent, h, t in bones:
		eb = arm_data.edit_bones.new(name)
		eb.head, eb.tail = to_blender(h), to_blender(t)
		if parent:
			eb.parent = arm_data.edit_bones[parent]
			eb.use_connect = (eb.parent.tail - eb.head).length < 1e-4
	bpy.ops.object.mode_set(mode="OBJECT")


add_bones(build_bones())

bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True); arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")

# Wierzchołki bez wag -> najbliższa kość
bone_segs = [(b.name, b.head_local, b.tail_local) for b in arm_data.bones]
groups = {g.name: g for g in mesh.vertex_groups}
fixed = 0
for v in mesh.data.vertices:
	if any(g.weight > 0.001 for g in v.groups):
		continue
	best, bd = None, 1e9
	for name, a, b in bone_segs:
		ab = b - a; t = max(0.0, min(1.0, (v.co - a).dot(ab) / ab.length_squared))
		d = (v.co - (a + ab * t)).length
		if d < bd:
			best, bd = name, d
	groups[best].add([v.index], 1.0, "REPLACE"); fixed += 1
add_bones(robe_bones())
robe_count: int = weight_robe(mesh, arm_data)
add_bones(finger_bones())  # na końcu: indeksy dotychczasowych kości bez zmian
finger_count: int = weight_fingers(mesh)
bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
for _i, _ws in _preset.items():
	for g in mesh.vertex_groups:
		g.remove([_i])
	for _n, _w in _ws.items():
		mesh.vertex_groups[_n].add([_i], _w, "REPLACE")


def hand_to_forearm(mesh) -> int:
	# Dłoń AI wycięta (swap_hands): reszta siatki AI (brzeg rękawu, kolce mankietu, peleryna przy dłoni)
	# nie idzie za dłonią i palcami, bo przy zgięciu nadgarstka rozciąga się w płaty -> waga na przedramię.
	if not _preset:
		return 0
	vg = mesh.vertex_groups
	moves = {g.index: vg[side + "LowerArm"] for side in ("Left", "Right") for g in vg
		if g.name.startswith(side) and any(k in g.name for k in ("Hand", "Fingers", "Thumb"))}
	n = 0
	for v in mesh.data.vertices:
		if v.index in _preset:
			continue
		for g in [g for g in v.groups if g.group in moves and g.weight > 0.0]:
			moves[g.group].add([v.index], g.weight, "ADD")
			vg[g.group].remove([v.index])
			n += 1
	return n


def split_arm_robe(mesh, arm_data) -> int:
	# Przy dłoni wierzchołek AI idzie w całości za ręką albo za szatą: mieszane wagi (przedramię + szata/noga)
	# ciągną się przy ruchu w odłamki; ścianki na granicy usuwa potem cut_hand_webs.
	if not _preset:
		return 0
	vg = mesh.vertex_groups
	segs = [(arm_data.bones[sd + n].head_local, arm_data.bones[sd + n].tail_local) for sd in ("Left", "Right") for n in ("Hand", "LowerArm")]
	armish = {g.index for g in vg if any(k in g.name for k in ("Arm", "Hand", "Fingers", "Thumb"))}
	n = 0
	for v in mesh.data.vertices:
		if v.index in _preset or min(seg_dist(v.co, a, b)[0] for a, b in segs) > SPLIT_REACH:
			continue
		ws = [(g.group, g.weight) for g in v.groups if g.weight > 0.0]
		arm_w = sum(w for gi, w in ws if gi in armish)
		total = sum(w for _gi, w in ws)
		if arm_w <= 0.0 or arm_w >= total - 1e-4:
			continue
		keep_arm = arm_w >= SPLIT_ARM * total  # poza rękawem (ten ma gotowe wagi) zwykle szata
		for gi, _w in ws:
			if (gi in armish) != keep_arm:
				vg[gi].remove([v.index])
		n += 1
	return n


print("HAND_TO_FOREARM %d" % hand_to_forearm(mesh))
print("SPLIT_ARM_ROBE %d" % split_arm_robe(mesh, arm_data))


def cuff_follow_sleeve(mesh) -> int:
	# Podszewka i zaślepka mankietu (materiał CuffShadow) z wagami najbliższego wierzchołka rękawu AI:
	# z innymi wagami rozjeżdża się z rękawem w ruchu i wystaje na zewnątrz ciemnymi łatami.
	from mathutils import kdtree
	me = mesh.data
	mats = [m.name if m else "" for m in me.materials]
	if "CuffShadow" not in mats or "Character" not in mats:
		return 0
	dark, body = mats.index("CuffShadow"), mats.index("Character")
	dark_v, body_v = set(), set()
	for p in me.polygons:
		(dark_v if p.material_index == dark else body_v if p.material_index == body else set()).update(p.vertices)
	body_v -= dark_v
	tree = kdtree.KDTree(len(body_v))
	for i in body_v:
		tree.insert(me.vertices[i].co, i)
	tree.balance()
	vg = mesh.vertex_groups
	for i in dark_v:
		src = me.vertices[tree.find(me.vertices[i].co)[1]]
		for g in list(me.vertices[i].groups):
			vg[g.group].remove([i])
		for g in src.groups:
			vg[g.group].add([i], g.weight, "REPLACE")
	return len(dark_v)


print("CUFF_FOLLOW %d" % cuff_follow_sleeve(mesh))
bpy.ops.object.vertex_group_limit_total(limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)


def cut_hand_webs(mesh, arm_data) -> int:
	# Błony siatki AI między ręką a szatą (poza A): ścianka z wierzchołkami na ręce i poza nią
	# rozciąga się w drzazgę, gdy ręka opada -> usunięta. Tylko z gotowymi wagami dłoni (swap_hands).
	if not _preset:
		return 0
	near = [arm_data.bones[sd + n] for sd in ("Left", "Right") for n in ("Hand", "LowerArm")]
	names = [g.name for g in mesh.vertex_groups]
	armish = [any(k in n for k in ("Arm", "Hand", "Fingers", "Thumb")) for n in names]
	bm = bmesh.new()
	bm.from_mesh(mesh.data)
	dl = bm.verts.layers.deform.active

	def is_arm(v) -> bool:
		w = v[dl]
		return bool(w) and armish[max(w.items(), key=lambda kv: kv[1])[0]]

	webs = []
	for f in bm.faces:
		if len({is_arm(v) for v in f.verts}) == 2:
			c = f.calc_center_median()
			if min(seg_dist(c, b.head_local, b.tail_local)[0] for b in near) < WEB_REACH:
				webs.append(f)
	bmesh.ops.delete(bm, geom=webs, context="FACES_ONLY")
	bm.to_mesh(mesh.data)
	bm.free()
	return len(webs)


web_count: int = cut_hand_webs(mesh, arm_data)
print("WEBS usunięto %d ścianek" % web_count)
print("RIG_OK bones=%d unweighted_fixed=%d robe_verts=%d finger_verts=%d preset_verts=%d" % (len(arm_data.bones), fixed, robe_count, finger_count, len(_preset)))

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=args[1], export_format="GLB", export_image_format="AUTO", export_animations=False)

def rot_world(pb, axis: tuple, deg: float) -> None:
	# obrót kości wokół osi świata (Blender), niezależnie od rolla
	r = pb.bone.matrix_local.to_3x3()
	q = (r.inverted() @ Matrix.Rotation(radians(deg), 3, Vector(axis)) @ r).to_quaternion()
	pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = q


if len(args) > 2:  # poza testowa: ręce w dół, krok, skręt głowy
	pb = arm.pose.bones
	rot_world(pb["LeftUpperArm"], (0, 1, 0), 40); rot_world(pb["RightUpperArm"], (0, 1, 0), -40)
	rot_world(pb["LeftLowerArm"], (1, 0, 0), -50); rot_world(pb["RightLowerArm"], (1, 0, 0), -50)
	rot_world(pb["LeftUpperLeg"], (1, 0, 0), -35); rot_world(pb["LeftLowerLeg"], (1, 0, 0), 45)
	rot_world(pb["Head"], (0, 0, 1), 35)
	bpy.context.view_layer.update()
	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	bpy.ops.export_scene.gltf(filepath=args[2], export_format="GLB", use_selection=True, export_apply=True,
		export_skins=False, export_animations=False)
	print("POSE_OK")
