# Wypełnia puste piksele tekstury (przerwy między wyspami UV) kolorami sąsiednich wysp
# metodą pull-push, żeby mipmapy w grze nie wciągały czerni na brzegi wysp.
import numpy as np


def _down(c: np.ndarray, w: np.ndarray) -> tuple:
	h2, w2 = c.shape[0] // 2, c.shape[1] // 2
	cs = (c[:h2 * 2, :w2 * 2] * w[:h2 * 2, :w2 * 2, None]).reshape(h2, 2, w2, 2, -1).sum((1, 3))
	ws = w[:h2 * 2, :w2 * 2].reshape(h2, 2, w2, 2).sum((1, 3))
	return cs / np.maximum(ws, 1e-6)[:, :, None], np.minimum(ws, 1.0)


def fill(px: np.ndarray, valid: np.ndarray) -> np.ndarray:
	"""px: (h, w, c) float, valid: (h, w) bool. Zwraca kopię z wypełnionymi pikselami ~valid."""
	levels = [(px.astype(np.float32), valid.astype(np.float32))]
	while min(levels[-1][0].shape[:2]) > 1:
		levels.append(_down(*levels[-1]))
	c = levels[-1][0]
	for lc, lw in reversed(levels[:-1]):
		up = np.repeat(np.repeat(c, 2, 0), 2, 1)
		up = np.pad(up, ((0, lc.shape[0] - up.shape[0]), (0, lc.shape[1] - up.shape[1]), (0, 0)), mode="edge")
		c = lc * lw[:, :, None] + up * (1.0 - lw[:, :, None])
	out = px.copy()
	out[~valid] = c[~valid]
	return out
