"""Tekstura kępki liści dla kart koron drzew (szara – kolor nadaje materiał).

python3 tools/texture/make_foliage_textures.py → assets/textures/castle/plants/leaf_cluster.png
Liście: zaostrzone elipsy z ciemnym obrysem, jaśniejsze u góry kępki; tło przezroczyste.
"""
import math
import random

import cv2
import numpy as np

S = 512
OUT = "assets/textures/castle/plants/leaf_cluster.png"


def leaf(cx: float, cy: float, ang: float, ln: float, wd: float) -> np.ndarray:
	pts = []
	for k in range(24):
		t = k / 24 * math.tau
		x = math.cos(t) * ln
		y = math.sin(t) * wd * (1 - 0.55 * abs(math.cos(t)) ** 3)  # zwężenie przy końcach
		if math.cos(t) > 0.85:
			x *= 1.12  # ostry czubek
		pts.append((cx + x * math.cos(ang) - y * math.sin(ang), cy + x * math.sin(ang) + y * math.cos(ang)))
	return np.array(pts, np.int32)


def main() -> None:
	rnd = random.Random(7)
	img = np.zeros((S, S, 4), np.uint8)
	leaves = []
	for _ in range(230):
		# rozkład w zaokrąglonej kępce, gęściej w środku
		r = (rnd.random() ** 0.7) * S * 0.38
		a = rnd.random() * math.tau
		x, y = S / 2 + math.cos(a) * r, S / 2 + math.sin(a) * r * 0.85
		leaves.append((y, x, a))
	leaves.sort()  # dolne liście rysowane na końcu – nachodzą na górne (cieniowanie kępki)
	for y, x, a in leaves:
		out = math.atan2(y - S / 2, x - S / 2) + rnd.uniform(-0.6, 0.6)  # czubki na zewnątrz
		ln, wd = rnd.uniform(20, 30), rnd.uniform(9, 13)
		poly = leaf(x, y, out, ln, wd)
		top = 1 - (y / S)  # wyżej = jaśniej
		v = int(165 + 80 * top + rnd.uniform(-12, 12))
		cv2.fillPoly(img, [poly], (v, v, v, 255), cv2.LINE_AA)
		hl = min(255, v + 30)  # jaśniejsza plamka na liściu
		cv2.fillPoly(img, [leaf(x - math.cos(out) * 4, y - math.sin(out) * 4 - 3, out, ln * 0.55, wd * 0.4)],
			(hl, hl, hl, 255), cv2.LINE_AA)
		cv2.polylines(img, [poly], True, (45, 48, 45, 255), 2, cv2.LINE_AA)
		e = (int(x + math.cos(out) * ln * 0.6), int(y + math.sin(out) * ln * 0.6))
		cv2.line(img, (int(x), int(y)), e, (110, 110, 110, 255), 1, cv2.LINE_AA)  # nerw
	cv2.imwrite(OUT, img)
	print(OUT)


if __name__ == "__main__":
	main()
