"""Usuwa namalowane tło (szachownica / jednolity kolor) z obrazków AI -> PNG z kanałem alfa.

Tryby:
  gray    – tło = szare piksele (niskie nasycenie) w zakresie jasności, połączone z krawędzią.
  outline – obiekty mają ciemny obrys; obiekt = wnętrze zamkniętego obrysu (dobre dla ikon z poświatą).
Użycie: python3 tools/images/remove_fake_bg.py plik.png [--mode gray] [--min-val 170] [--max-val 255] [--max-sat 30] [--out x.png]
"""
import argparse

import cv2
import numpy as np


def _border_labels(labels: np.ndarray) -> np.ndarray:
	b = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
	return b[b > 0]


def mask_gray(hsv: np.ndarray, min_val: int, max_val: int, max_sat: int) -> np.ndarray:
	v = hsv[..., 2]
	cand = ((hsv[..., 1] <= max_sat) & (v >= min_val) & (v <= max_val)).astype(np.uint8)
	_, labels = cv2.connectedComponents(cand, connectivity=4)
	obj = (~np.isin(labels, _border_labels(labels))).astype(np.uint8) * 255
	obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
	return cv2.erode(obj, np.ones((3, 3), np.uint8))  # zjedz jasną obwódkę


def _fill_outline(o: np.ndarray) -> np.ndarray | None:
	hull = np.zeros_like(o)
	cv2.fillPoly(hull, [cv2.convexHull(cv2.findNonZero(o))], 1)
	for k in [5, 9, 15]:
		c = cv2.morphologyEx(o * 255, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))
		inv = np.pad((c == 0).astype(np.uint8), 1, constant_values=1)
		_, lb = cv2.connectedComponents(inv, connectivity=4)
		f = (lb != lb[0, 0])[1:-1, 1:-1].astype(np.uint8)
		if f.sum() > 0.85 * hull.sum():
			return f
	return None


def mask_outline(hsv: np.ndarray) -> np.ndarray:
	v = hsv[..., 2]
	groups = cv2.dilate((v < 55).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41)))
	n, l, st, _ = cv2.connectedComponentsWithStats(groups)
	out = np.zeros(v.shape, np.uint8)
	for i in range(1, n):
		if st[i, 4] < 20000:
			continue
		x, y, w, h = st[i, :4]
		x0, y0, x1, y1 = max(x - 20, 0), max(y - 20, 0), x + w + 20, y + h + 20
		reg = cv2.dilate((l == i).astype(np.uint8), np.ones((41, 41), np.uint8))[y0:y1, x0:x1]
		for t in [55, 70, 85, 100]:  # obrys bywa brązowy zamiast czarnego
			f = _fill_outline(((v[y0:y1, x0:x1] < t) & (reg > 0)).astype(np.uint8))
			if f is not None:
				out[y0:y1, x0:x1] |= f
				break
	return cv2.morphologyEx(out * 255, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))


if __name__ == "__main__":
	p = argparse.ArgumentParser()
	p.add_argument("path")
	p.add_argument("--mode", choices=["gray", "outline"], default="gray")
	p.add_argument("--min-val", type=int, default=170)
	p.add_argument("--max-val", type=int, default=255)
	p.add_argument("--max-sat", type=int, default=30)
	p.add_argument("--out", default="")
	a = p.parse_args()
	bgr = cv2.imread(a.path, cv2.IMREAD_COLOR)
	hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
	m = mask_outline(hsv) if a.mode == "outline" else mask_gray(hsv, a.min_val, a.max_val, a.max_sat)
	alpha = cv2.GaussianBlur(m, (3, 3), 0)
	cv2.imwrite(a.out or a.path, np.dstack([bgr, alpha]))
	print(f"{a.path}: obiekt zajmuje {(alpha > 0).mean():.0%}")
