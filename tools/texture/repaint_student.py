# Przemalowanie tekstury ucznia: czerwień -> fiolet, złoto -> srebro, nowy herb (rzutowany z przodu).
# Użycie: python3 repaint_student.py <model.glb> <base_in.png> <base_out.png>
import json, struct, sys
import numpy as np
from PIL import Image, ImageDraw

HOUSE_HUE: float = 275.0 / 360.0  # fiolet
CREST_CENTER: tuple = (0.108, 1.24)  # x, y (m) na piersi, widok z przodu
CREST_SIZE: float = 0.098  # wysokość herbu w metrach


def load_mesh(path: str) -> tuple:
	d = open(path, "rb").read()
	n = struct.unpack("<I", d[12:16])[0]
	j = json.loads(d[20:20 + n]); b = d[20 + n + 8:]
	def acc(i: int) -> np.ndarray:
		a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
		c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
		dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
		r = np.frombuffer(b, dt, a["count"] * c, bv.get("byteOffset", 0) + a.get("byteOffset", 0))
		return r.reshape(-1, c) if c > 1 else r
	p = j["meshes"][0]["primitives"][0]
	return (acc(p["attributes"]["POSITION"]).astype(float), acc(p["attributes"]["TEXCOORD_0"]).astype(float),
		acc(p["indices"]).reshape(-1, 3))


def rgb_to_hsv(rgb: np.ndarray) -> tuple:
	mx = rgb.max(-1); mn = rgb.min(-1); df = mx - mn + 1e-9
	r, g, bl = rgb[..., 0], rgb[..., 1], rgb[..., 2]
	h = np.where(mx == r, (g - bl) / df % 6, np.where(mx == g, (bl - r) / df + 2, (r - g) / df + 4)) / 6
	return h, np.where(mx > 0, (mx - mn) / (mx + 1e-9), 0), mx


def hsv_to_rgb(h: np.ndarray, s: np.ndarray, v: np.ndarray) -> np.ndarray:
	i = np.floor(h * 6) % 6; f = h * 6 - np.floor(h * 6)
	p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	sel = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]
	out = np.zeros(h.shape + (3,))
	for k, (a, bb, c) in enumerate(sel):
		m = i == k; out[m] = np.stack([a[m], bb[m], c[m]], -1)
	return out


def recolor(tex: np.ndarray) -> np.ndarray:
	rgb = tex / 255.0
	h, s, v = rgb_to_hsv(rgb)
	red = ((h > 0.92) | (h < 0.035)) & (s > 0.4) & ~((v > 0.8) & (s < 0.55))
	gold = (h > 0.03) & (h < 0.16) & (s > 0.5) & (v > 0.3) & ~((v > 0.7) & (s < 0.6))
	out = rgb.copy()
	out[red] = hsv_to_rgb(np.full(red.sum(), HOUSE_HUE), s[red] * 0.85, np.minimum(v[red] * 1.1, 1))
	g = np.clip(v[gold] * 0.95, 0, 1)[:, None]
	out[gold] = g * np.array([0.92, 0.94, 1.0])  # srebro z lekkim chłodem
	return (out * 255).astype(np.uint8)


def draw_crest(px: int) -> Image.Image:
	im = Image.new("RGBA", (px, px), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
	w = px
	shield = [(0.12 * w, 0.06 * w), (0.88 * w, 0.06 * w), (0.88 * w, 0.5 * w), (0.5 * w, 0.95 * w), (0.12 * w, 0.5 * w)]
	d.polygon(shield, fill=(200, 205, 215, 255))  # srebrny obrys
	inner = [(x * 0.84 + 0.08 * w, y * 0.84 + 0.06 * w) for x, y in shield]
	d.polygon(inner, fill=(70, 30, 110, 255))  # fioletowe pole
	c, r = (0.47 * w, 0.42 * w), 0.2 * w  # półksiężyc
	d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=(225, 228, 235, 255))
	d.ellipse([c[0] - r + 0.09 * w, c[1] - r - 0.03 * w, c[0] + r + 0.09 * w, c[1] + r - 0.03 * w], fill=(70, 30, 110, 255))
	for sx, sy, sr in [(0.63, 0.30, 0.05), (0.66, 0.52, 0.035), (0.5, 0.7, 0.04)]:  # gwiazdy
		pts = []
		for k in range(10):
			a = np.pi / 2 + k * np.pi / 5; rr = sr * w * (1 if k % 2 == 0 else 0.42)
			pts.append((sx * w + rr * np.cos(a), sy * w - rr * np.sin(a)))
		d.polygon(pts, fill=(235, 238, 245, 255))
	return im


def project_crest(tex: np.ndarray, P: np.ndarray, UV: np.ndarray, I: np.ndarray) -> None:
	W = 512; half = CREST_SIZE / 2
	x0, y0 = CREST_CENTER[0] - half, CREST_CENTER[1] - half
	crest = np.asarray(draw_crest(W)).astype(float) / 255
	X = (P[:, 0] - x0) / CREST_SIZE * W; Y = W - (P[:, 1] - y0) / CREST_SIZE * W; Z = P[:, 2]
	zb = np.full((W, W), -1e9); uvb = np.full((W, W, 2), -1.0)
	keep = (X[I].max(1) >= 0) & (X[I].min(1) < W) & (Y[I].max(1) >= 0) & (Y[I].min(1) < W)
	for t in I[keep]:
		xs, ys = X[t], Y[t]
		a0, a1 = int(max(xs.min(), 0)), int(min(xs.max() + 1, W)); b0, b1 = int(max(ys.min(), 0)), int(min(ys.max() + 1, W))
		dd = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
		if a1 <= a0 or b1 <= b0 or abs(dd) < 1e-12:
			continue
		gx, gy = np.meshgrid(np.arange(a0, a1) + .5, np.arange(b0, b1) + .5)
		w0 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / dd
		w1 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / dd; w2 = 1 - w0 - w1
		z = w0 * Z[t[0]] + w1 * Z[t[1]] + w2 * Z[t[2]]
		m = (w0 >= 0) & (w1 >= 0) & (w2 >= 0) & (z > zb[b0:b1, a0:a1])
		zb[b0:b1, a0:a1][m] = z[m]
		uvb[b0:b1, a0:a1][m] = (w0[..., None] * UV[t[0]] + w1[..., None] * UV[t[1]] + w2[..., None] * UV[t[2]])[m]
	H, Wt = tex.shape[:2]; tf = tex.astype(float)
	for yy, xx in zip(*np.nonzero((crest[..., 3] > 0) & (uvb[..., 0] >= 0))):
		tx, ty = int(uvb[yy, xx, 0] * Wt), int(uvb[yy, xx, 1] * H)
		a = crest[yy, xx, 3]
		tf[max(ty - 1, 0):ty + 2, max(tx - 1, 0):tx + 2] = tf[max(ty - 1, 0):ty + 2, max(tx - 1, 0):tx + 2] * (1 - a) + crest[yy, xx, :3] * 255 * a
	tex[:] = tf.astype(np.uint8)


if __name__ == "__main__":
	P, UV, I = load_mesh(sys.argv[1])
	tex = recolor(np.asarray(Image.open(sys.argv[2]).convert("RGB")))
	project_crest(tex, P, UV, I)
	Image.fromarray(tex).save(sys.argv[3])
	print("REPAINT_OK")
