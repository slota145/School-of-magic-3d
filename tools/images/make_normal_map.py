"""Mapa normalnych (OpenGL, jak w Godocie) z malowanej tekstury kamieni/cegieł/desek.

Fugi = najciemniejsze piksele (próg Otsu albo --gap-pct). Kamienie dostają zaokrąglone brzegi
(odległość od fugi, --bevel px) + drobny relief z jasności (--detail). Liczone z zawijaniem,
więc mapa jest bezszwowa jak tekstura.
Użycie: python3 tools/images/make_normal_map.py tekstura.png [--bevel 14] [--strength 3] [--detail 0.6]
        [--gap-pct 0] [--out tekstura_normal.png] [--preview podglad.png]
"""
import argparse

import cv2
import numpy as np


def height_map(bgr: np.ndarray, bevel: float, detail: float, gap_pct: float) -> np.ndarray:
	h, w = bgr.shape[:2]
	lum = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB)[..., 0]
	big = np.tile(lum, (3, 3))  # zawijanie
	blur = cv2.GaussianBlur(big, (0, 0), 1.2)
	if gap_pct > 0:
		thr = np.percentile(blur, gap_pct)
	else:
		thr, _ = cv2.threshold(blur, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
		thr *= 0.8  # Otsu dzieli ciemne/jasne kamienie – fugi są jeszcze ciemniejsze
	stone = (blur > thr).astype(np.uint8)
	stone = cv2.morphologyEx(stone, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
	dist = cv2.distanceTransform(stone, cv2.DIST_L2, 5)
	edge = np.clip(dist / bevel, 0.0, 1.0)
	edge = 1.0 - (1.0 - edge) ** 2  # zaokrąglony brzeg
	f = big.astype(np.float32) / 255.0
	relief = (f - cv2.GaussianBlur(f, (0, 0), 6.0)) * detail
	hm = cv2.GaussianBlur(edge + relief, (0, 0), 0.8)
	return hm  # cały kafel 3x3 – przycinamy dopiero po gradientach


def normal_map(hm: np.ndarray, strength: float, h: int, w: int) -> np.ndarray:
	dx = cv2.Sobel(hm, cv2.CV_32F, 1, 0, ksize=3) / 8.0
	dy = cv2.Sobel(hm, cv2.CV_32F, 0, 1, ksize=3) / 8.0
	n = np.dstack([-dx * strength * w / 64.0, dy * strength * w / 64.0, np.ones_like(dx)])
	n /= np.linalg.norm(n, axis=2, keepdims=True)
	n = n[h:2 * h, w:2 * w]
	rgb = ((n * 0.5 + 0.5) * 255).astype(np.uint8)
	return cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)


def preview(bgr: np.ndarray, nmap: np.ndarray) -> np.ndarray:
	n = cv2.cvtColor(nmap, cv2.COLOR_BGR2RGB).astype(np.float32) / 127.5 - 1.0
	light = np.array([-0.5, 0.5, 0.7])  # z lewej-góry
	shade = np.clip((n @ (light / np.linalg.norm(light))), 0, 1)[..., None]
	return np.clip(bgr.astype(np.float32) * (0.35 + 0.9 * shade), 0, 255).astype(np.uint8)


if __name__ == "__main__":
	p = argparse.ArgumentParser()
	p.add_argument("path")
	p.add_argument("--bevel", type=float, default=14.0)
	p.add_argument("--strength", type=float, default=3.0)
	p.add_argument("--detail", type=float, default=0.6)
	p.add_argument("--gap-pct", type=float, default=0.0)
	p.add_argument("--out", default="")
	p.add_argument("--preview", default="")
	a = p.parse_args()
	img = cv2.imread(a.path, cv2.IMREAD_COLOR)
	h, w = img.shape[:2]
	nm = normal_map(height_map(img, a.bevel, a.detail, a.gap_pct), a.strength, h, w)
	out = a.out or a.path.rsplit(".", 1)[0] + "_normal.png"
	cv2.imwrite(out, nm)
	if a.preview:
		cv2.imwrite(a.preview, np.hstack([img, preview(img, nm)]))
	print(out)
