"""Herby domów (tarcza + motyw nieba) jako PNG z alfą, rysowane proceduralnie.

Użycie: python3 -I make_house_emblems.py <folder_wyjściowy> [rozmiar]
Tworzy emblem_{zmierzch,pelnia,now,jutrzenka}.png.
"""
import math
import sys

import cv2
import numpy as np

SS = 4  # supersampling
GOLD = (90, 190, 230)  # BGR
LINE = cv2.LINE_AA


def shield(n: int) -> np.ndarray:
	w, h = n * 0.80, n * 0.92
	x0, y0 = (n - w) / 2, (n - h) / 2
	pts = [(x0, y0), (x0 + w, y0), (x0 + w, y0 + h * 0.55)]
	for i in range(1, 20):  # dolne łuki do czubka
		t = i / 20
		pts.append((x0 + w - w / 2 * t, y0 + h * 0.55 + h * 0.45 * math.sin(t * math.pi / 2)))
	pts.append((n / 2, y0 + h))
	for i in range(19, 0, -1):
		t = i / 20
		pts.append((x0 + w / 2 * t, y0 + h * 0.55 + h * 0.45 * math.sin(t * math.pi / 2)))
	pts.append((x0, y0 + h * 0.55))
	return np.array(pts, np.int32)


def star(img, c, r, col) -> None:
	pts = []
	for i in range(8):
		a = i * math.pi / 4 - math.pi / 2
		rr = r if i % 2 == 0 else r * 0.3
		pts.append((c[0] + rr * math.cos(a), c[1] + rr * math.sin(a)))
	cv2.fillPoly(img, [np.array(pts, np.int32)], col, LINE)


def crescent(img, c, r, off, col, bg) -> None:
	cv2.circle(img, c, r, col, -1, LINE)
	cv2.circle(img, (c[0] + off[0], c[1] + off[1]), r, bg, -1, LINE)


def draw(house: str, fill, n: int) -> np.ndarray:
	img = np.zeros((n, n, 4), np.uint8)
	sh = shield(n)
	cv2.fillPoly(img, [sh], fill + (255,), LINE)
	m = n // 2
	pale = (225, 235, 245, 255)
	bg = fill + (255,)
	gold = GOLD + (255,)
	if house == "zmierzch":  # zachodzący sierp nad horyzontem
		crescent(img, (m, int(n * 0.47)), int(n * 0.2), (int(n * 0.09), -int(n * 0.05)), pale, bg)
		cv2.rectangle(img, (0, int(n * 0.6)), (n, n), (60, 30, 50, 255), -1)
		cv2.line(img, (int(n * 0.12), int(n * 0.6)), (int(n * 0.88), int(n * 0.6)), gold, n // 60, LINE)
		star(img, (int(n * 0.3), int(n * 0.25)), n * 0.045, gold)
	elif house == "pelnia":  # pełny księżyc z kraterami
		cv2.circle(img, (m, int(n * 0.45)), int(n * 0.24), pale, -1, LINE)
		for cx, cy, r in [(-0.07, -0.06, 0.05), (0.08, 0.04, 0.04), (-0.02, 0.1, 0.03)]:
			cv2.circle(img, (m + int(n * cx), int(n * (0.45 + cy))), int(n * r), (190, 200, 210, 255), -1, LINE)
		star(img, (int(n * 0.26), int(n * 0.68)), n * 0.035, gold)
		star(img, (int(n * 0.74), int(n * 0.68)), n * 0.035, gold)
	elif house == "now":  # nów: ciemna tarcza z cienkim rąbkiem i gwiazdy
		cv2.circle(img, (m, int(n * 0.45)), int(n * 0.23), pale, n // 40, LINE)
		cv2.circle(img, (m, int(n * 0.45)), int(n * 0.21), (40, 20, 15, 255), -1, LINE)
		for sx, sy, r in [(0.25, 0.2, 0.04), (0.76, 0.27, 0.03), (0.3, 0.74, 0.03), (0.7, 0.72, 0.045)]:
			star(img, (int(n * sx), int(n * sy)), n * r, gold)
	else:  # jutrzenka: wschodzące słońce i gwiazda poranna
		c = (m, int(n * 0.62))
		for i in range(9):
			a = math.pi + i * math.pi / 8
			p1 = (int(c[0] + n * 0.2 * math.cos(a)), int(c[1] + n * 0.2 * math.sin(a)))
			p2 = (int(c[0] + n * 0.33 * math.cos(a)), int(c[1] + n * 0.33 * math.sin(a)))
			cv2.line(img, p1, p2, gold, n // 45, LINE)
		cv2.circle(img, c, int(n * 0.16), (150, 215, 255, 255), -1, LINE)
		cv2.rectangle(img, (0, c[1]), (n, n), (70, 60, 120, 255), -1)
		star(img, (int(n * 0.72), int(n * 0.2)), n * 0.05, pale)
	# przytnij do tarczy, obwódka
	mask = np.zeros((n, n), np.uint8)
	cv2.fillPoly(mask, [sh], 255, LINE)
	img[..., 3] = np.minimum(img[..., 3], mask)
	cv2.polylines(img, [sh], True, gold, n // 28, LINE)
	return img


def main() -> None:
	out = sys.argv[1]
	size = int(sys.argv[2]) if len(sys.argv) > 2 else 256
	houses = {"zmierzch": (110, 45, 85), "pelnia": (120, 110, 100), "now": (80, 35, 20), "jutrzenka": (90, 95, 200)}
	for h, fill in houses.items():
		big = draw(h, fill, size * SS)
		cv2.imwrite(f"{out}/emblem_{h}.png", cv2.resize(big, (size, size), interpolation=cv2.INTER_AREA))
	print("EMBLEMS_OK")


if __name__ == "__main__":
	main()
