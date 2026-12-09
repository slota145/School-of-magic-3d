"""Tekstury klubu pojedynków: krąg pojedynkowy z runami (biały na alfie – barwi materiał), tarcza strzelnicza, siano.

Użycie: python3 tools/texture/make_duel_textures.py [katalog=assets/textures/duel]
"""
import math
import os
import random
import sys

import cv2
import numpy as np


def rune(img: np.ndarray, c: tuple, size: float, ang: float, rng: random.Random, th: int) -> None:
	"""Runa w lokalnym układzie obróconym o ang (pień wzdłuż promienia)."""
	ca, sa = math.cos(ang), math.sin(ang)

	def p(u: float, v: float) -> tuple:
		return (int(c[0] + u * ca - v * sa), int(c[1] + u * sa + v * ca))
	h = size / 2
	lines = [[p(0, -h), p(0, h)]]
	for _ in range(rng.randint(1, 3)):
		v0 = rng.uniform(-h, h * 0.4)
		s = rng.choice([-1, 1])
		lines.append([p(0, v0), p(s * h * 0.6, v0 + rng.choice([-1, 1]) * h * 0.5)])
	if rng.random() < 0.3:
		v = rng.uniform(-h * 0.5, h * 0.5)
		lines.append([p(0, v - h * 0.3), p(h * 0.35, v), p(0, v + h * 0.3)])
	for ln in lines:
		cv2.polylines(img, [np.array(ln, np.int32)], False, 255, th, cv2.LINE_AA)


def duel_circle(path: str) -> None:
	n = 2048
	c = (n // 2, n // 2)
	m = np.zeros((n, n), np.uint8)
	rng = random.Random(11)
	for r, th in [(990, 12), (930, 6), (760, 8), (720, 4), (420, 6), (150, 5)]:
		cv2.circle(m, c, r, 255, th, cv2.LINE_AA)
	for k in range(36):  # pas run między okręgami
		a = k / 36 * math.tau
		rune(m, (c[0] + 845 * math.cos(a), c[1] + 845 * math.sin(a)), 100, a, rng, 9)
	star = [(c[0] + 720 * math.cos(a), c[1] + 720 * math.sin(a)) for a in [-math.pi / 2 + k * math.tau / 5 for k in range(5)]]
	for k in range(5):  # pentagram
		cv2.line(m, tuple(map(int, star[k])), tuple(map(int, star[(k + 2) % 5])), 255, 7, cv2.LINE_AA)
	hexa = [(c[0] + 420 * math.cos(a), c[1] + 420 * math.sin(a)) for a in [k * math.tau / 6 for k in range(6)]]
	for k in range(6):
		cv2.line(m, tuple(map(int, hexa[k])), tuple(map(int, hexa[(k + 2) % 6])), 255, 5, cv2.LINE_AA)
	for k in range(12):  # małe znaki wewnątrz
		a = k / 12 * math.tau + 0.26
		rune(m, (c[0] + 290 * math.cos(a), c[1] + 290 * math.sin(a)), 70, a, rng, 6)
	glow = cv2.GaussianBlur(m, (0, 0), 10)
	alpha = np.clip(m.astype(np.float32) + glow * 0.6, 0, 255).astype(np.uint8)
	out = np.dstack([np.full((n, n), 255, np.uint8)] * 3 + [alpha])
	cv2.imwrite(path, cv2.resize(out, (1024, 1024), interpolation=cv2.INTER_AREA))


def target(path: str) -> None:
	n = 512
	img = np.zeros((n, n, 4), np.uint8)
	c = (n // 2, n // 2)
	rings = [(250, (226, 232, 238)), (205, (60, 60, 196)), (160, (226, 232, 238)), (115, (190, 120, 40)),
		(70, (60, 60, 196)), (30, (60, 200, 240))]  # BGR
	for r, col in rings:
		cv2.circle(img, c, r, (*col, 255), -1, cv2.LINE_AA)
		cv2.circle(img, c, r, (40, 50, 60, 255), 4, cv2.LINE_AA)
	noise = np.random.default_rng(3).normal(0, 9, (n, n, 1))
	img[..., :3] = np.clip(img[..., :3] + noise, 0, 255).astype(np.uint8)
	cv2.imwrite(path, img)


def hay(path: str) -> None:
	n = 512
	rng = np.random.default_rng(5)
	img = np.zeros((n, n, 3), np.float32)
	img[:] = (70, 160, 200)  # BGR słomkowy
	for _ in range(2600):  # źdźbła wzdłuż x (powtarzalne – zawijanie)
		x, y = rng.uniform(0, n), rng.uniform(0, n)
		ln = rng.uniform(30, 110)
		a = rng.normal(0, 0.18)
		col = np.array((60, 150, 190)) * rng.uniform(0.7, 1.25)
		for dx in (-n, 0, n):
			for dy in (-n, 0, n):
				p0 = (int(x + dx), int(y + dy))
				p1 = (int(x + dx + ln * math.cos(a)), int(y + dy + ln * math.sin(a)))
				cv2.line(img, p0, p1, col.tolist(), int(rng.integers(1, 3)), cv2.LINE_AA)
	img = cv2.GaussianBlur(img, (0, 0), 0.6)
	cv2.imwrite(path, np.clip(img, 0, 255).astype(np.uint8))


def main() -> None:
	out = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/duel"
	os.makedirs(out, exist_ok=True)
	duel_circle(os.path.join(out, "duel_circle.png"))
	target(os.path.join(out, "target_face.png"))
	hay(os.path.join(out, "hay.png"))
	print("DUEL_TEX_OK", out)


if __name__ == "__main__":
	main()
