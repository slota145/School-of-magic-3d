# Wyznacza stawy dla rig_student.py z referencji z przodu (A-pose) i siatki AI:
# twarz (piksele skóry) -> broda i głowa, skrajne piksele -> dłonie, kostki -> rozstaw nóg;
# reszta z proporcji starego ucznia (względem wysokości brody). Głębokość stawów = środek
# grubości siatki (raycast przód/tył). Skaluje siatkę (broda na chin_height, stopy na 0).
# blender -b -P tools/blender/fit_rig_joints.py -- in.glb front.png out.glb joints.json [chin_height=1.49]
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
KNEE_R, ANKLE_R = 0.329, 0.06
OLD_HAND_LEN = 0.155  # nasada dłoni -> czubki palców (stary uczeń)
HAND_BONE_FRAC = 0.144 / 0.155
SCALED = ["FINGERS", "THUMB", "KNUCKLE_T", "FINGER_JOINT_BLEND", "THUMB_S", "THUMB_T_MAX", "HAND_BOX"]


def _image(path: str) -> np.ndarray:
	img = bpy.data.images.load(path)
	w, h = img.size
	return np.array(img.pixels[:], np.float32).reshape(h, w, 4)[::-1, :, :3]  # wiersz 0 = góra


def _measure(px: np.ndarray) -> dict:
	fg = px.min(2) < 0.9
	ys, xs = np.nonzero(fg)
	x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
	r, g, b = px[:, :, 0], px[:, :, 1], px[:, :, 2]
	skin = fg & (r > 0.6) & (g > 0.7 * r) & (g < 0.95 * r) & (b > 0.6 * r) & (r - b > 0.1)
	cx = 0.5 * (x0 + x1)
	top = np.zeros_like(skin)
	top[y0:y0 + int(0.45 * (y1 - y0)), int(cx - 0.15 * (x1 - x0)):int(cx + 0.15 * (x1 - x0))] = True
	# twarz = pas wierszy ze skórą o największej liczbie pikseli (ozdoby kapelusza i jasny
	# medalion na piersi są mniejsze)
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
	# rąbek szaty: idąc w górę środkiem od ziemi, pierwszy wiersz z postacią
	col = fg[:, int(face_cx) - 2:int(face_cx) + 3].any(1)
	hem = next((y for y in range(int(y1), int(chin), -1) if col[y]), y1)
	return {"bbox": [int(x0), int(y0), int(x1), int(y1)], "cx": face_cx, "chin": chin, "ground": float(y1),
		"leg_dx": float(leg_dx), "tip": tip, "hem": float(hem), "size": [px.shape[1], px.shape[0]]}


def main() -> None:
	a = sys.argv[sys.argv.index("--") + 1:]
	src, ref, dst, joints_path = a[:4]
	chin_h = float(a[4]) if len(a) > 4 else 1.49
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=src)
	obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
	bpy.ops.object.select_all(action="DESELECT")
	obj.select_set(True)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	m = _measure(_image(ref))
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
	sh = J(SHOULDER_R[1] * c, SHOULDER_R[2] * c)
	sh_in = J(SHOULDER_R[0] * c, SHOULDER_R[2] * c + 0.01)
	tip = Vector((m["tip"][0] * px_m, gy(m["tip"][1]), 0.0))
	tip.z = depth(tip.x, tip.y)
	s = Vector(sh)
	hand_len = OLD_HAND_LEN * c / 1.49
	wrist = tip + (s - tip).normalized() * hand_len
	elbow = (s + wrist) / 2 + Vector((0.0, 0.0, 0.05 * c / 1.49))
	hand_tail = wrist + (tip - wrist) * HAND_BONE_FRAC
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
		"ROBE_TOP": round(hips_y - 0.02, 3), "ROBE_HEM": round(min(gy(m["hem"]) + 0.03, hips_y - 0.1), 3)}
	# palce: stałe modułu rig_student skalowane do długości dłoni
	f = hand_len / OLD_HAND_LEN
	scale = lambda x: [scale(e) for e in x] if isinstance(x, (list, tuple)) else (x * f if isinstance(x, float) else x)  # noqa: E731
	consts = _rig_constants()
	for name in SCALED:
		out[name] = scale(consts[name])
	json.dump(out, open(joints_path, "w", encoding="utf-8"), indent=1)
	obj.name = "Student"
	bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB")
	print("FIT_OK chin=%.2f scale=%.3f hand=%.3f hem=%.2f leg_dx=%.3f" % (c, k, hand_len, out["ROBE_HEM"], lx))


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


main()
