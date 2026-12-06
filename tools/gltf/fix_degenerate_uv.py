"""Naprawia zdegenerowane UV0 w plikach glTF kitu zamku.

Rzuty planarne (np. UV chodnika z góry, fit_uv) dają ścianom bocznym zerowe pole UV.
Godot liczy z tego tangenty (MikkTSpace) równoległe do normalnej -> binormal = 0 ->
normalize(0) = NaN w Forward+ (mapa normalnych w toon) -> czarne piksele, które glow
rozlewa w białe, przepalone paski. Tu takie trójkąty dostają rzut pudełkowy wzdłuż własnej
normalnej (jak box_uv w Blenderze). Topologia bez zmian, więc UV2/lightmapa zostają ważne.

python tools/gltf/fix_degenerate_uv.py assets/models/castle_kit/*.gltf [--dry]
"""
import json
import os
import struct
import sys

UV_EPS = 1e-7  # pole UV (jedn. UV^2) uznawane za zero, gdy pole 3D jest wyraźne
AREA_EPS = 1e-6


def _acc(g, bins, i):
	a = g["accessors"][i]
	bv = g["bufferViews"][a["bufferView"]]
	n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
	fmt = {5126: "f", 5125: "I", 5123: "H", 5121: "B"}[a["componentType"]]
	size = struct.calcsize(fmt)
	stride = bv.get("byteStride", size * n)
	off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
	buf = bins[bv["buffer"]]
	out = [struct.unpack_from("<" + fmt * n, buf, off + k * stride) for k in range(a["count"])]
	return out, (bv["buffer"], off, stride, fmt, n)


def _sub(a, b):
	return [a[i] - b[i] for i in range(len(a))]


def _cross(a, b):
	return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def _box(p, n):
	ax = max(range(3), key=lambda i: abs(n[i]))
	if ax == 0:  # glTF: Y w górę; jak box_uv (Blender Z w górę -> glTF Y)
		return (p[2] * (-1 if n[0] > 0 else 1), p[1])
	if ax == 2:
		return (p[0] * (1 if n[2] > 0 else -1), p[1])
	return (p[0], p[2])


def fix(path, dry):
	g = json.load(open(path, encoding="utf8"))
	base = os.path.dirname(path)
	bins = [bytearray(open(os.path.join(base, b["uri"]), "rb").read()) for b in g["buffers"]]
	total = 0
	for m in g["meshes"]:
		for p in m["primitives"]:
			at = p["attributes"]
			if "TEXCOORD_0" not in at or "indices" not in p:
				continue
			pos, _ = _acc(g, bins, at["POSITION"])
			uv, (bi, off, stride, fmt, n) = _acc(g, bins, at["TEXCOORD_0"])
			idx = [t[0] for t in _acc(g, bins, p["indices"])[0]]
			tris = [idx[k:k + 3] for k in range(0, len(idx), 3)]
			bad, good_verts = [], set()
			for t in tris:
				a, b, c = (pos[i] for i in t)
				nrm = _cross(_sub(b, a), _sub(c, a))
				area3 = sum(x * x for x in nrm) ** 0.5
				ua, ub, uc = (uv[i] for i in t)
				area_uv = abs((ub[0] - ua[0]) * (uc[1] - ua[1]) - (uc[0] - ua[0]) * (ub[1] - ua[1]))
				if area3 > AREA_EPS and area_uv < UV_EPS:
					bad.append((t, nrm))
				else:
					good_verts.update(t)
			shared = sum(1 for t, _ in bad for i in t if i in good_verts)
			if not bad:
				continue
			total += len(bad)
			print(f"{os.path.basename(path)} {m.get('name')} mat={p.get('material')}: {len(bad)} trójk., wspólne wierzch.={shared}")
			if shared:
				print("  POMINIĘTO: wierzchołki dzielone z dobrymi trójkątami (wymaga podziału siatki)")
				continue
			for t, nrm in bad:
				for i in t:
					u, v = _box(pos[i], nrm)
					uv[i] = (u, v)
			if not dry:
				for k, val in enumerate(uv):
					struct.pack_into("<" + fmt * n, bins[bi], off + k * stride, *val)
	if total and not dry:
		for b, data in zip(g["buffers"], bins):
			open(os.path.join(base, b["uri"]), "wb").write(data)
	return total


if __name__ == "__main__":
	dry = "--dry" in sys.argv
	files = [a for a in sys.argv[1:] if not a.startswith("--")]
	print("razem trójkątów:", sum(fix(f, dry) for f in files))
