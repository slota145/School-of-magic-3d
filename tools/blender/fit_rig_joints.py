# Wyznacza stawy dla rig_student.py z referencji z przodu (A-pose) i siatki AI:
# twarz (piksele skóry) -> broda i głowa, skrajne piksele -> dłonie, kostki -> rozstaw nóg;
# reszta z proporcji starego ucznia (względem wysokości brody). Głębokość stawów = środek
# grubości siatki (raycast przód/tył). Skaluje siatkę (broda na chin_height, stopy na 0).
# blender -b -P tools/blender/fit_rig_joints.py -- in.glb front.png out.glb joints.json [chin_height=1.49] [hand_twist=0] [chin_frac=0]
# Normalne wygładzone (toon). Dalej: swap_hands.py (dłonie ze starego ucznia), rig_student.py --joints.
import bmesh
import bpy
import json
import os
import sys
import numpy as np
from mathutils import Matrix, Vector

sys.path.append(os.path.dirname(__file__))
from ref_projection import RefProjection

# proporcje starego ucznia: wysokość / wysokość brody (1.49 m)
SPINE_R = [("Hips", 0.604), ("Spine", 0.685), ("Chest", 0.772), ("UpperChest", 0.852), ("Neck", 0.94), ("Head", 0.993)]
HEAD_TOP_R = 1.14
SHOULDER_R = (0.02, 0.114, 0.926)  # x wewn., x staw barku, wysokość
SHOULDER_MIN = 0.135  # min. rozstaw barku (ręce nie wchodzą w pelerynę/tułów)
KNEE_R, ANKLE_R = 0.329, 0.06
OLD_HAND_LEN = 0.155  # nasada dłoni -> czubki palców (stary uczeń)
HAND_BONE_FRAC = 0.144 / 0.155
# boczne kości szaty poza kapsułą kolizji nogi (RobePhysics: leg_radius 0.09 + joint_radius 0.03):
# w środku sprężyny wypychają je na boki i rogi szerokiej peleryny sterczą
ROBE_LEG_CLEAR = 0.135
TIP_WIN = 0.04  # okno (m) wokół czubka palców przy wyznaczaniu jego głębokości
SMOOTH_ITERS = 20  # wygładzanie normalnych (plamy cienia toon na nierównej siatce AI)
SCALED = ["FINGERS", "THUMB", "KNUCKLE_T", "FINGER_JOINT_BLEND", "THUMB_S", "THUMB_T_MAX", "HAND_BOX"]


def _image(path: str) -> np.ndarray:
	img = bpy.data.images.load(path)
	w, h = img.size
	return np.array(img.pixels[:], np.float32).reshape(h, w, 4)[::-1, :, :3]  # wiersz 0 = góra


def _measure(px: np.ndarray, chin_frac: float = 0.0) -> dict:
	fg = px.min(2) < 0.9
	ys, xs = np.nonzero(fg)
	x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
	r, g, b = px[:, :, 0], px[:, :, 1], px[:, :, 2]
	skin = fg & (r > 0.6) & (g > 0.7 * r) & (g < 0.95 * r) & (b > 0.6 * r) & (r - b > 0.1)
	cx = 0.5 * (x0 + x1)
	top = np.zeros_like(skin)
	top[y0:y0 + int(0.45 * (y1 - y0)), int(cx - 0.15 * (x1 - x0)):int(cx + 0.15 * (x1 - x0))] = True
	# twarz = pas wierszy ze skórą (ozdoby kapelusza są małe)
	cnt = (skin & top).sum(1)
	runs, cur = [], None
	for y in np.nonzero(cnt > 5)[0]:
		if cur and y - cur[1] <= 6:
			cur[1] = y
		else:
			cur = [y, y]
			runs.append(cur)
	start, end = max(runs, key=lambda r: cnt[r[0]:r[1] + 1].sum())
	fy, fx = np.nonzero((skin & top)[start:end + 1])
	chin = float(start + np.percentile(fy, 99))
	if chin_frac > 0.0:  # ręcznie: włosy/fartuch w kolorze skóry albo broda zasłaniają szczękę
		chin = y0 + chin_frac * (y1 - y0)
	face_cx = float(np.median(fx))
	# kostki: wiersz 5% nad ziemią, dwa skupiska
	row = fg[int(y1 - 0.05 * (y1 - y0))]
	cols = np.nonzero(row)[0]
	left_leg = cols[cols > face_cx]
	right_leg = cols[cols < face_cx]
	leg_dx = 0.5 * ((left_leg.mean() - face_cx) + (face_cx - right_leg.mean()))
	# dłonie: skrajne piksele postaci (A-pose); czubek palców = środek skrajnego paska
	tips = []
	for side in (1, -1):
		xe = x1 if side > 0 else x0
		band = fg[:, xe - 3:xe + 1] if side > 0 else fg[:, xe:xe + 4]
		rows = np.nonzero(band.any(1))[0]
		tips.append((side * (xe - face_cx), float(rows.mean())))
	tip = (0.5 * (tips[0][0] + tips[1][0]), 0.5 * (tips[0][1] + tips[1][1]))
	# oś ramienia: środek zewnętrznego paska (rękaw) w połowie między barkiem a dłonią,
	# przedłużony od czubków palców do wysokości barku -> rozstaw barków
	y_sh = y1 - SHOULDER_R[2] * (y1 - chin)
	y_e = int(0.5 * (y_sh + tip[1]))
	sh_dx = []
	for side in (1, -1):
		cols = np.nonzero(fg[y_e])[0]
		cols = cols[(cols - face_cx) * side > 0]
		if len(cols) == 0:
			continue
		runs = np.split(cols, np.nonzero(np.diff(cols) > 2)[0] + 1)
		if len(runs) < 2:
			continue  # rękaw zlany z tułowiem – zostają proporcje
		outer = runs[-1] if side > 0 else runs[0]
		ex = abs(float(outer.mean()) - face_cx)
		t = (y_sh - tip[1]) / (y_e - tip[1])
		sh_dx.append(tip[0] + (ex - tip[0]) * t)
	# rąbek szaty: idąc w górę środkiem od ziemi, pierwszy wiersz z postacią
	col = fg[:, int(face_cx) - 2:int(face_cx) + 3].any(1)
	hem = next((y for y in range(int(y1), int(chin), -1) if col[y]), y1)
	return {"bbox": [int(x0), int(y0), int(x1), int(y1)], "cx": face_cx, "chin": chin, "ground": float(y1),
		"leg_dx": float(leg_dx), "tip": tip, "hem": float(hem),
		"sh_dx": float(np.mean(sh_dx)) if sh_dx else None, "size": [px.shape[1], px.shape[0]]}


def main() -> None:
	a = sys.argv[sys.argv.index("--") + 1:]
	src, ref, dst, joints_path = a[:4]
	chin_h = float(a[4]) if len(a) > 4 else 1.49
	hand_twist = float(a[5]) if len(a) > 5 else 0.0
	chin_frac = float(a[6]) if len(a) > 6 else 0.0  # broda jako ułamek wysokości od góry (0 = wykryj)  # skręt przedramienia (0: dłonie podmienia swap_hands.py)
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=src)
	obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
	bpy.ops.object.select_all(action="DESELECT")
	obj.select_set(True)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	m = _measure(_image(ref), chin_frac)
	co = [v.co for v in obj.data.vertices]
	lo = [min(c[i] for c in co) for i in range(3)]
	hi = [max(c[i] for c in co) for i in range(3)]
	proj = RefProjection(m["bbox"], m["size"], lo, hi)
	# skala i przesunięcie: stopy na 0, broda na chin_h, środek twarzy na x=0
	cx0, cz_chin = proj.px_to_xz(m["cx"], m["chin"])
	k = chin_h / (cz_chin - lo[2])
	obj.data.transform(Matrix.Scale(k, 4))
	obj.data.transform(Matrix.Translation((-cx0 * k, 0.0, -lo[2] * k)))
	obj.data.update()
	px_m = k / proj.sz  # metry na piksel
	gy = lambda py: (m["ground"] - py) * px_m  # noqa: E731

	def depth(x: float, y: float) -> float:
		# środek grubości (glTF z = przód = -Y Blendera)
		hf, lf, _n, _i = obj.ray_cast(Vector((x, -10.0, y)), Vector((0, 1, 0)))
		hb, lb, _n, _i = obj.ray_cast(Vector((x, 10.0, y)), Vector((0, -1, 0)))
		return -0.5 * (lf.y + lb.y) if hf and hb else 0.0

	bpy.context.view_layer.update()
	c = gy(m["chin"])
	hips_z = depth(0.0, SPINE_R[0][1] * c)
	obj.data.transform(Matrix.Translation((0.0, hips_z, 0.0)))
	obj.data.update()
	bpy.context.view_layer.update()
	J = lambda x, y: [round(x, 4), round(y, 4), round(depth(x, y), 4)]  # noqa: E731
	spine = []
	pts = [J(0.0, r * c) for _n, r in SPINE_R] + [J(0.0, HEAD_TOP_R * c)]
	for i, (n, _r) in enumerate(SPINE_R):
		spine.append([n, SPINE_R[i - 1][0] if i else None, pts[i], pts[i + 1]])
	sh_x = SHOULDER_MIN * c
	if m["sh_dx"] is not None:
		sh_x = min(max(m["sh_dx"] * px_m, SHOULDER_MIN * c), 0.2 * c)
	sh = J(sh_x, SHOULDER_R[2] * c)
	sh_in = J(SHOULDER_R[0] * c, SHOULDER_R[2] * c + 0.01)
	tip = Vector((m["tip"][0] * px_m, gy(m["tip"][1]), 0.0))
	# głębokość czubków palców z wierzchołków w pobliżu (dłoń AI bywa wysunięta przed szatę:
	# średnia z trafień przód/tył wypada wtedy w pustce między dłonią a szatą)
	near = [-v.co.y for v in obj.data.vertices if abs(v.co.x - tip.x) < TIP_WIN and abs(v.co.z - tip.y) < TIP_WIN]
	tip.z = float(np.median(near)) if near else depth(tip.x, tip.y)
	s = Vector(sh)
	hand_len = OLD_HAND_LEN * c / 1.49
	wrist = tip + (s - tip).normalized() * hand_len
	elbow = (s + wrist) / 2 + Vector((0.0, 0.0, -0.02 * c / 1.49))  # łokieć lekko z tyłu (zgięcie naturalne)
	# szerokie rękawy zwisają pod linią ręki z obrazka: łokieć i nadgarstek -> środek przekroju rękawa
	# (inaczej skręt przedramienia w animacji obraca cały rękaw wokół jego krawędzi)
	x_min = sh_x + 0.03 * c / 1.3
	elbow = _sleeve_center(obj, elbow, (wrist - s).normalized(), x_min, 0.12 * c / 1.3)
	wrist = _sleeve_center(obj, wrist, (wrist - elbow).normalized(), x_min, 0.12 * c / 1.3)
	hand_tail = wrist + (wrist - elbow).normalized() * hand_len * HAND_BONE_FRAC
	lx = m["leg_dx"] * px_m
	hip = J(lx * 0.9, SPINE_R[0][1] * c)
	knee = J(lx, KNEE_R * c)
	ankle = J(lx, ANKLE_R * c)
	foot = [ankle[0], 0.03 * c / 1.49, ankle[2] + 0.11 * c / 1.49]
	toes = [foot[0], 0.02 * c / 1.49, foot[2] + 0.08 * c / 1.49]
	v = lambda p: [round(p[0], 4), round(p[1], 4), round(p[2], 4)]  # noqa: E731
	side = [["Shoulder", "UpperChest", sh_in, sh], ["UpperArm", "Shoulder", sh, v(elbow)],
		["LowerArm", "UpperArm", v(elbow), v(wrist)], ["Hand", "LowerArm", v(wrist), v(hand_tail)],
		["UpperLeg", "Hips", hip, knee], ["LowerLeg", "UpperLeg", knee, ankle],
		["Foot", "LowerLeg", ankle, foot], ["Toes", "Foot", foot, toes]]
	hips_y = SPINE_R[0][1] * c
	out = {"_note": "z fit_rig_joints.py (%s)" % os.path.basename(ref), "SPINE": spine, "SIDE": side,
		"ROBE_TOP": round(hips_y - 0.02, 3), "ROBE_HEM": round(min(gy(m["hem"]) + 0.03, hips_y - 0.1), 3),
		"ROBE_RADIUS": round(max(0.17, lx + ROBE_LEG_CLEAR), 3)}
	# palce: stałe modułu rig_student skalowane do długości dłoni
	f = hand_len / OLD_HAND_LEN
	scale = lambda x: [scale(e) for e in x] if isinstance(x, (list, tuple)) else (x * f if isinstance(x, float) else x)  # noqa: E731
	consts = _rig_constants()
	for name in SCALED:
		out[name] = scale(consts[name])
	json.dump(out, open(joints_path, "w", encoding="utf-8"), indent=1)
	twisted = sum(_twist_hand(obj, sd, Vector(elbow), wrist, tip, 0.1 * c / 1.49, hand_twist) for sd in (1, -1)) if hand_twist else 0
	_smooth_normals(obj, SMOOTH_ITERS)
	obj.name = "Student"
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB")
	print("FIT_OK chin=%.2f scale=%.3f hand=%.3f hem=%.2f leg_dx=%.3f shoulder_x=%.3f twisted=%d" % (
		c, k, hand_len, out["ROBE_HEM"], lx, sh_x, twisted))


def _sleeve_center(obj, p: Vector, d: Vector, x_min: float, reach: float) -> Vector:
	# środek wierzchołków rękawa w plasterku prostopadłym do osi ręki (glTF -> Blender -> glTF)
	pb, db = _to_b(p), _to_b(d).normalized()
	pts = [v.co for v in obj.data.vertices if v.co.x > x_min and abs((v.co - pb).dot(db)) < 0.012
		and (v.co - pb).length < reach]
	if len(pts) < 20:
		return p
	cb = sum(pts, Vector()) / len(pts)
	return Vector((cb.x, cb.z, -cb.y))


def _to_b(p) -> Vector:
	return Vector((p[0], -p[2], p[1]))  # glTF -> Blender


def _twist_hand(obj, side: int, elbow, wrist, tip, radius: float, deg: float) -> int:
	# Obraca przedramię i dłoń wokół osi łokieć->nadgarstek (płynnie od połowy przedramienia),
	# żeby wnętrze dłoni patrzyło na tułów jak u starego ucznia.
	e, w, t = [_to_b((p.x * side, p.y, p.z)) for p in (elbow, wrist, tip)]
	axis = (w - e).normalized()
	length = (t - e).length
	sign = 1.0 if (Matrix.Rotation(np.radians(90.0), 3, axis) @ Vector((0, -1, 0))).x * side < 0 else -1.0
	ax = (t - e).normalized()
	me = obj.data
	cand = {}
	for v in me.vertices:
		d = v.co - e
		u = d.dot(ax) / length
		r = (d - ax * d.dot(ax)).length
		if 0.0 <= u <= 1.25 and r <= (radius if u < 0.7 else 1.4 * radius):
			cand[v.index] = u
	# tylko wierzchołki połączone z czubkiem palców (bez zwoju, sakiewki itp. obok dłoni)
	# siatka z glTF jest pocięta na szwach UV: wierzchołki w tym samym miejscu = jeden węzeł
	key = {i: tuple(round(c, 5) for c in me.vertices[i].co) for i in cand}
	same = {}
	for i, k in key.items():
		same.setdefault(k, []).append(i)
	adj = {}
	for ed in me.edges:
		a, b = ed.vertices
		if a in cand and b in cand:
			adj.setdefault(a, []).append(b)
			adj.setdefault(b, []).append(a)
	start = max(cand, key=lambda i: me.vertices[i].co.x * side)  # czubek palców
	seen, stack = {start}, [start]
	while stack:
		i = stack.pop()
		for nb in adj.get(i, []) + same[key[i]]:
			if nb not in seen:
				seen.add(nb)
				stack.append(nb)
	for i in seen:
		v = me.vertices[i]
		f = min(1.0, max(0.0, (cand[i] - 0.3) / 0.4))
		f = f * f * (3 - 2 * f)
		v.co = e + Matrix.Rotation(np.radians(deg) * sign * f, 3, axis) @ (v.co - e)
	n = len(seen)
	obj.data.update()
	print("TWIST side=%d e=%s t=%s sign=%.0f n=%d" % (side, tuple(round(x, 3) for x in e), tuple(round(x, 3) for x in t), sign, n))
	return n


def _smooth_normals(obj, iters: int) -> None:
	# normalne z wygładzonej kopii siatki (kształt bez zmian) – cieniowanie toon bez plam.
	# Siatka z AI to osobne trójkąty: kopia jest najpierw zszywana, normalne wracają po pozycji.
	tmp = obj.copy()
	tmp.data = obj.data.copy()
	bpy.context.scene.collection.objects.link(tmp)
	bm = bmesh.new()
	bm.from_mesh(tmp.data)
	bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
	bm.to_mesh(tmp.data)
	bm.free()
	key = lambda co: (round(co.x, 4), round(co.y, 4), round(co.z, 4))  # noqa: E731
	before = {key(v.co): v.index for v in tmp.data.vertices}
	mod = tmp.modifiers.new("Smooth", "SMOOTH")
	mod.factor, mod.iterations = 0.5, iters
	dg = bpy.context.evaluated_depsgraph_get()
	sm = tmp.evaluated_get(dg).to_mesh()
	normals = [v.normal.copy() for v in sm.vertices]
	tmp.evaluated_get(dg).to_mesh_clear()
	bpy.data.objects.remove(tmp)
	obj.data.normals_split_custom_set_from_vertices([normals[before[key(v.co)]] for v in obj.data.vertices])


def _rig_constants() -> dict:
	# wyciąga listy/krotki stałych z rig_student.py bez uruchamiania go
	import ast
	tree = ast.parse(open(os.path.join(os.path.dirname(__file__), "rig_student.py"), encoding="utf-8").read())
	out = {}
	for node in tree.body:
		if isinstance(node, (ast.Assign, ast.AnnAssign)):
			t = node.targets[0] if isinstance(node, ast.Assign) else node.target
			if isinstance(t, ast.Name) and t.id in SCALED:
				out[t.id] = ast.literal_eval(node.value)
	return out


if __name__ == "__main__":
	main()
