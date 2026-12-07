"""Tekstura trawnika widziana z góry (bezszwowa): plamy jaśniejszej/ciemniejszej trawy + krótkie źdźbła.

python3 tools/texture/make_lawn_texture.py → assets/textures/castle/grass_lawn.png
Bez kępek w profilu – te dają karty 3D (courtyard_plants.gd).
"""
import math
import random

import cv2
import numpy as np

S = 1024
OUT = "assets/textures/castle/grass_lawn.png"
# RGB
LIGHT = np.array([102, 152, 66], np.float32)
MID = np.array([70, 122, 52], np.float32)
DEEP = np.array([44, 92, 46], np.float32)


def wrap_blur(a: np.ndarray, sigma: float) -> np.ndarray:
	"""Rozmycie z zawinięciem (3×3 kafelki, środek) – zachowuje bezszwowość."""
	big = np.tile(a, (3, 3, 1) if a.ndim == 3 else (3, 3))
	return cv2.GaussianBlur(big, (0, 0), sigma)[S:2 * S, S:2 * S]


def wrap_noise(rnd: np.random.Generator, sigma: float) -> np.ndarray:
	n = wrap_blur(rnd.random((S, S)).astype(np.float32), sigma)
	return (n - n.min()) / (n.max() - n.min())


def stroke(img: np.ndarray, x: float, y: float, ang: float, ln: float, col: tuple, w: int) -> None:
	"""Kreska rysowana z zawinięciem na krawędziach (tekstura bezszwowa)."""
	x2, y2 = x + math.cos(ang) * ln, y + math.sin(ang) * ln
	for dx in (-S, 0, S):
		for dy in (-S, 0, S):
			if -40 < x + dx < S + 40 and -40 < y + dy < S + 40:
				cv2.line(img, (int(x + dx), int(y + dy)), (int(x2 + dx), int(y2 + dy)), col, w, cv2.LINE_AA)


def main() -> None:
	rnd = np.random.default_rng(11)
	pr = random.Random(11)
	big = wrap_noise(rnd, 90)
	small = wrap_noise(rnd, 18)
	t = np.clip(big * 0.7 + small * 0.3, 0, 1)[..., None]
	t = np.round(t * 4) / 4 * 0.6 + t * 0.4  # lekko „posteryzowane” plamy – styl cel
	base = np.where(t < 0.5, DEEP + (MID - DEEP) * (t / 0.5), MID + (LIGHT - MID) * ((t - 0.5) / 0.5))
	img = base[:, :, ::-1].copy()  # BGR
	shade = wrap_blur(img, 6)
	for _ in range(16000):  # źdźbła: jaśniejsze lub ciemniejsze od tła
		x, y = pr.uniform(0, S), pr.uniform(0, S)
		c = shade[int(y) % S, int(x) % S]
		k = pr.choice((0.66, 0.76, 1.2, 1.32))
		col = tuple(float(min(255, v * k)) for v in c)
		stroke(img, x, y, pr.uniform(0, math.tau), pr.uniform(7, 17), col, pr.choice((2, 2, 3)))
	for _ in range(900):  # małe kępki z góry: 3–5 źdźbeł z jednego punktu, ciemniejszy środek
		x, y = pr.uniform(0, S), pr.uniform(0, S)
		c = shade[int(y) % S, int(x) % S]
		cv2.circle(img, (int(x), int(y)), 3, tuple(float(v * 0.7) for v in c), -1, cv2.LINE_AA)
		for _k in range(pr.randint(3, 5)):
			stroke(img, x, y, pr.uniform(0, math.tau), pr.uniform(7, 14), tuple(float(min(255, v * 1.22)) for v in c), 2)
	cv2.imwrite(OUT, img.astype(np.uint8))
	print(OUT)


if __name__ == "__main__":
	main()
