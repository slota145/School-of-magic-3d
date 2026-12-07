# Dodatkowe meble dormitorium (wypełnienie pokoi). Wolnostojące: środek (0,0), przód -Y;
# przyścienne: tył w y=0, wystają w -Y. Tkaniny "HouseFabric" barwi HouseTint.
import math
import random
import kit_materials as M
from kit_common import box, cyl, export, jitter, prism, sphere, transform
from kit_dorm import fabric, linen


def _legs(p: list, x: float, y: float, h: float, r: float = 0.035) -> None:
	for sx in (-1, 1):
		for sy in (-1, 1):
			p.append(box((sx * x - r, sy * y - r, 0), (sx * x + r, sy * y + r, h), M.wood_dark()))


def wardrobe(out: str) -> None:
	"""Szafa dwudrzwiowa 1.2 × 0.6 × 2.1 m z gzymsem."""
	w, d, h = 1.2, 0.6, 2.1
	x, y = w / 2, d / 2
	p = [box((-x, -y, 0.1), (x, y, h - 0.12), M.wood()),
		box((-x - 0.05, -y - 0.05, h - 0.12), (x + 0.05, y + 0.02, h), M.wood_dark()),
		box((-x + 0.02, -y + 0.02, 0), (x - 0.02, y - 0.02, 0.1), M.wood_dark())]
	for sx in (-1, 1):
		cx = sx * w / 4
		p.append(box((cx - 0.26, -y - 0.02, 0.2), (cx + 0.26, -y, h - 0.22), M.wood_dark()))
		for z0, z1 in ((0.3, 0.95), (1.05, h - 0.32)):  # płyciny
			p.append(box((cx - 0.2, -y - 0.035, z0), (cx + 0.2, -y - 0.015, z1), M.wood()))
		p.append(sphere((sx * 0.06, -y - 0.05, 1.0), 0.03, M.gold(), seg=8))
	export("wardrobe", p, [((-x, -y, 0), (x, y, h))], out)


def dresser(out: str) -> None:
	"""Komoda 1.2 × 0.5 × 0.9 m, trzy szuflady."""
	w, d, h = 1.2, 0.5, 0.9
	x, y = w / 2, d / 2
	p = [box((-x, -y, 0.08), (x, y, h - 0.04), M.wood()), box((-x - 0.03, -y - 0.03, h - 0.04), (x + 0.03, y, h), M.wood_dark())]
	_legs(p, x - 0.05, y - 0.05, 0.08, 0.04)
	for i in range(3):
		z = 0.14 + i * 0.24
		p.append(box((-x + 0.05, -y - 0.02, z), (x - 0.05, -y, z + 0.2), M.wood_dark()))
		for sx in (-1, 1):
			p.append(sphere((sx * 0.3, -y - 0.04, z + 0.1), 0.025, M.gold(), seg=8))
	export("dresser", p, [((-x, -y, 0), (x, y, h))], out)


def washstand(out: str) -> None:
	"""Umywalka: szafka z miską i dzbanem."""
	w, d, h = 0.8, 0.5, 0.8
	x, y = w / 2, d / 2
	p = [box((-x, -y, 0.06), (x, y, h), M.wood()), box((-x + 0.06, -y - 0.02, 0.12), (x - 0.06, -y, h - 0.08), M.wood_dark()),
		box((-x, y - 0.04, h), (x, y, h + 0.3), M.wood_dark())]
	_legs(p, x - 0.04, y - 0.04, 0.06)
	china = M.flat("China", (0.9, 0.92, 0.95))
	p += [cyl((-0.08, 0, h + 0.06), 0.2, 0.12, china, seg=16, r2=0.26), cyl((-0.08, 0, h + 0.11), 0.21, 0.01, M.flat("Water", (0.45, 0.62, 0.75)), seg=16),
		cyl((0.25, 0.05, h + 0.12), 0.07, 0.24, china, seg=12, r2=0.05),
		cyl((0.25, 0.05, h + 0.26), 0.04, 0.06, china, seg=12, r2=0.06)]
	export("washstand", p, [((-x, -y, 0), (x, y, h + 0.3))], out)


def round_table(out: str) -> None:
	"""Okrągły stół ø1.3 m na jednej nodze."""
	p = [cyl((0, 0, 0.74), 0.65, 0.05, M.wood(), seg=24), cyl((0, 0, 0.7), 0.6, 0.04, M.wood_dark(), seg=24),
		cyl((0, 0, 0.37), 0.08, 0.66, M.wood_dark(), seg=10, r2=0.06)]
	for i in range(4):
		a = math.tau * i / 4 + 0.4
		p.append(transform(box((0, -0.04, 0), (0.45, 0.04, 0.08), M.wood_dark()), (0, 0, 0.0), rot_z=a))
	export("round_table", p, [((-0.6, -0.6, 0), (0.6, 0.6, 0.77))], out)


def chair(out: str) -> None:
	"""Krzesło z oparciem szczebelkowym, siedzisko 0.46 m."""
	x, y, s = 0.22, 0.22, 0.46
	p = [box((-x - 0.02, -y - 0.02, s - 0.04), (x + 0.02, y + 0.02, s), M.wood()),
		box((-x + 0.03, -y + 0.03, s), (x - 0.03, y - 0.03, s + 0.04), fabric())]
	_legs(p, x - 0.02, y - 0.02, s - 0.04, 0.025)
	for sx in (-1, 1):
		p.append(box((sx * (x - 0.02) - 0.025, y - 0.045, s), (sx * (x - 0.02) + 0.025, y + 0.005, 1.0), M.wood_dark()))
	for z in (0.62, 0.78, 0.94):
		p.append(box((-x, y - 0.035, z), (x, y - 0.005, z + 0.05), M.wood_dark()))
	export("chair", p, [((-x, -y, 0), (x, y, 1.0))], out)


def game_table(out: str) -> None:
	"""Stolik z szachownicą i rozstawionymi figurami (gra uczniów)."""
	x = 0.45
	p = [box((-x, -x, 0.68), (x, x, 0.74), M.wood_dark())]
	_legs(p, x - 0.06, x - 0.06, 0.68, 0.035)
	light, dark = M.flat("BoardLight", (0.86, 0.78, 0.6)), M.flat("BoardDark", (0.3, 0.2, 0.16))
	c = 0.075
	for i in range(8):
		for j in range(8):
			x0, y0 = -4 * c + i * c, -4 * c + j * c
			p.append(box((x0, y0, 0.74), (x0 + c, y0 + c, 0.75), light if (i + j) % 2 else dark))
	rng = random.Random(5)
	white, black = M.flat("PieceWhite", (0.92, 0.9, 0.84)), M.flat("PieceBlack", (0.12, 0.1, 0.12))
	for mat, rows in ((white, (0, 1)), (black, (6, 7))):
		for j in rows:
			for i in range(8):
				if rng.random() < 0.3:
					continue
				cx, cy = -3.5 * c + i * c, -3.5 * c + j * c
				hgt = 0.04 if j in (1, 6) else rng.choice((0.06, 0.07, 0.08))
				p.append(cyl((cx, cy, 0.75 + hgt / 2), 0.022, hgt, mat, seg=8, r2=0.014))
				p.append(sphere((cx, cy, 0.75 + hgt + 0.012), 0.017, mat, seg=8))
	export("game_table", p, [((-x, -x, 0), (x, x, 0.76))], out)


def pouf(out: str) -> None:
	"""Okrągła pufa ø0.6 m w kolorze domu."""
	p = [cyl((0, 0, 0.2), 0.3, 0.32, fabric(), seg=16), cyl((0, 0, 0.38), 0.27, 0.06, fabric(), seg=16),
		cyl((0, 0, 0.03), 0.28, 0.06, M.wood_dark(), seg=16)]
	export("pouf", p, [((-0.3, -0.3, 0), (0.3, 0.3, 0.42))], out)


def notice_board(out: str) -> None:
	"""Tablica korkowa z przypiętymi kartkami (przyścienna, środek dołu w z=0)."""
	w, h = 1.4, 0.9
	p = [box((-w / 2, -0.03, 0), (w / 2, 0, h), M.flat("Cork", (0.66, 0.46, 0.28)))]
	for a, b in (((-w / 2 - 0.05, -0.05, -0.05), (w / 2 + 0.05, 0, 0)), ((-w / 2 - 0.05, -0.05, h), (w / 2 + 0.05, 0, h + 0.05)),
			((-w / 2 - 0.05, -0.05, 0), (-w / 2, 0, h)), ((w / 2, -0.05, 0), (w / 2 + 0.05, 0, h))):
		p.append(box(a, b, M.wood_dark()))
	rng = random.Random(3)
	paper = M.flat("Paper", (0.95, 0.92, 0.82))
	pins = (M.flat("PinRed", (0.8, 0.15, 0.1)), M.flat("PinBlue", (0.2, 0.3, 0.8)), M.gold())
	for i in range(7):
		cx, cz = rng.uniform(-0.5, 0.5), rng.uniform(0.2, 0.68)
		pw, ph = rng.uniform(0.16, 0.26), rng.uniform(0.2, 0.3)
		sheet = box((-pw / 2, -0.04, -ph / 2), (pw / 2, -0.032, ph / 2), paper)
		p.append(transform(sheet, (cx, 0, cz), rot_y=rng.uniform(-0.15, 0.15)))
		p.append(sphere((cx, -0.045, cz + ph / 2 - 0.03), 0.015, pins[i % 3], seg=6))
	export("notice_board", p, [], out, ao="wall")


def curtains(out: str) -> None:
	"""Zasłony przy małym oknie (przyścienne): karnisz na z=0, płótno w dół do -2.4, okno ~1.6 m szer."""
	p = [cyl((0, -0.12, 0), 0.02, 2.4, M.iron(), axis="X", seg=8)]
	for sx in (-1, 1):
		p.append(sphere((sx * 1.2, -0.12, 0), 0.04, M.gold(), seg=8))
		for k in range(4):  # fałdy
			cx = sx * (0.95 - k * 0.09)
			p.append(cyl((cx, -0.1, -1.2), 0.06, 2.4, fabric(), seg=8))
		p.append(cyl((sx * 0.82, -0.1, -1.3), 0.2, 0.06, M.gold(), seg=10))
	export("curtains", p, [], out, ao="none")


def log_basket(out: str) -> None:
	"""Kosz z polanami przy kominku."""
	p = [cyl((0, 0, 0.18), 0.3, 0.36, M.flat("Wicker", (0.62, 0.46, 0.26)), seg=14, r2=0.34)]
	rng = random.Random(9)
	for i in range(6):
		log = cyl((0, 0, 0), 0.055, 0.6, M.wood_dark(), seg=7, axis="X")
		p.append(transform(log, (rng.uniform(-0.12, 0.12), rng.uniform(-0.15, 0.15), 0.36 + (i // 3) * 0.1), rot_z=rng.uniform(-0.6, 0.6)))
	export("log_basket", p, [((-0.3, -0.3, 0), (0.3, 0.3, 0.45))], out)


def floor_cushions(out: str) -> None:
	"""Kilka poduch na podłodze (kącik przy kominku)."""
	rng = random.Random(2)
	p = []
	for i, (x, y) in enumerate(((-0.35, 0.0), (0.3, 0.15), (0.0, -0.4))):
		p.append(jitter(box((x - 0.3, y - 0.3, 0), (x + 0.3, y + 0.3, 0.16), fabric(), smooth=True), 0.03, i))
	p.append(transform(sphere((0, 0, 0), 0.2, linen(), seg=10, scale=(1, 0.6, 0.45)), (0.25, 0.1, 0.24), rot_z=rng.uniform(0, 3)))
	export("floor_cushions", p, [], out)


def build_all(out: str) -> None:
	for f in (wardrobe, dresser, washstand, round_table, chair, game_table, pouf, notice_board, curtains, log_basket, floor_cushions):
		f(out)
