# Bramka rzutu tyłu: zeruje wagę referencji tyłu tam, gdzie nie pasuje do modelu –
# poza sylwetką na obrazku (np. peleryna szersza niż na rysunku) albo gdzie kolor referencji
# mocno różni się od tekstury siatki (opcjonalnie, tol; np. na rysunku brak peleryny, widać nogi).
import numpy as np


def box_blur(a: np.ndarray, r: int) -> np.ndarray:
	if r < 1:
		return a
	k = 2 * r + 1
	for axis in (0, 1):
		pad = [(0, 0)] * a.ndim
		pad[axis] = (r + 1, r)
		c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype=np.float64)
		hi = np.take(c, range(k, c.shape[axis]), axis=axis)
		lo = np.take(c, range(0, c.shape[axis] - k), axis=axis)
		a = ((hi - lo) / k).astype(np.float32)
	return a


def _sample(px: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
	h, w = px.shape[:2]
	x = np.clip((u * (w - 1)).astype(int), 0, w - 1)
	y = np.clip((v * (h - 1)).astype(int), 0, h - 1)
	return px[y, x]


def _mesh_colors(me, tex_px: np.ndarray) -> np.ndarray:
	# kolor tekstury siatki uśredniony na wierzchołek
	n = len(me.loops)
	uv = np.zeros(n * 2, np.float32)
	me.uv_layers.active.data.foreach_get("uv", uv)
	vidx = np.zeros(n, np.int32)
	me.loops.foreach_get("vertex_index", vidx)
	c = _sample(tex_px, uv[0::2], uv[1::2])
	acc = np.zeros((len(me.vertices), 3), np.float32)
	cnt = np.zeros(len(me.vertices), np.float32)
	np.add.at(acc, vidx, c)
	np.add.at(cnt, vidx, 1.0)
	return acc / np.maximum(cnt, 1.0)[:, None]


def _smooth_min(me, w: np.ndarray, iters: int) -> np.ndarray:
	e = np.zeros(len(me.edges) * 2, np.int32)
	me.edges.foreach_get("vertices", e)
	a, b = e[0::2], e[1::2]
	out = w.copy()
	for _i in range(iters):
		s = np.zeros_like(out)
		cnt = np.zeros_like(out)
		np.add.at(s, a, out[b])
		np.add.at(s, b, out[a])
		np.add.at(cnt, a, 1.0)
		np.add.at(cnt, b, 1.0)
		out = 0.5 * out + 0.5 * s / np.maximum(cnt, 1.0)
	return np.minimum(out, w)


def gate(obj, w: np.ndarray, back_px: np.ndarray, back_mask: np.ndarray, tex_px: np.ndarray,
		uvmap: tuple, tol=None) -> np.ndarray:
	# tol=None: tylko sylwetka (kolor tekstury siatki z Hunyuana często różni się od rysunku tyłu)
	me = obj.data
	co = np.zeros(len(me.vertices) * 3, np.float32)
	me.vertices.foreach_get("co", co)
	co = co.reshape(-1, 3)
	su, ou, sv, ov = uvmap
	u, v = co[:, 0] * su + ou, co[:, 2] * sv + ov
	inside = _sample(box_blur(back_mask.astype(np.float32), 6), u, v)
	g_col = np.ones_like(w)
	if tol:
		ref = _sample(box_blur(back_px[:, :, :3], 10), u, v)
		hy = _mesh_colors(me, box_blur(tex_px[:, :, :3], 8))
		diff = np.abs(ref - hy).mean(1)
		g_col = np.clip((tol[1] - diff) / (tol[1] - tol[0]), 0.0, 1.0)
	g_sil = np.clip((inside - 0.5) / 0.4, 0.0, 1.0)
	out = _smooth_min(me, w * g_col * g_sil, 4)
	print("BACK_GATE kolor odrzucił %.0f%%, sylwetka %.0f%% wierzchołków tyłu" % (
		100 * ((w > 0.5) & (g_col < 0.5)).sum() / max(1, (w > 0.5).sum()),
		100 * ((w > 0.5) & (g_sil < 0.5)).sum() / max(1, (w > 0.5).sum())))
	return out
