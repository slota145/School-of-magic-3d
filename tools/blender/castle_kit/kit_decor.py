# Dekoracje sali: obrazy, mapy, półki, zegar, wieszak, żyrandol, latarnia, chodnik, kufer, kocioł,
# rośliny, teleskop, kosz zwojów. Przyścienne: tył na y=0, wystają w -Y.
import math
import random
import bmesh
import kit_materials as M
from kit_common import _obj, box, cut, cyl, export, prism, fit_uv, jitter, sphere, transform

PARCH = (0.88, 0.8, 0.62)


def _rod(x0: float, x1: float, y: float, z: float, r: float, mat) -> object:
	return cyl(((x0 + x1) / 2, y, z), r, x1 - x0, mat, seg=8, axis="X")


def _frame(p: list, w: float, h: float, t: float, mat, depth: float = 0.07) -> None:
	for mn, mx in (((-w / 2 - t, -depth, -t), (w / 2 + t, 0, 0)), ((-w / 2 - t, -depth, h), (w / 2 + t, 0, h + t)),
			((-w / 2 - t, -depth, 0), (-w / 2, 0, h)), ((w / 2, -depth, 0), (w / 2 + t, 0, h))):
		p.append(box(mn, mx, mat))


def framed(out: str, name: str, tex: str, w: float, h: float, gold_frame: bool) -> None:
	"""Obraz w ramie; początek na dole środka płótna."""
	canvas = box((-w / 2, -0.03, 0), (w / 2, 0, h), M.material_tex(name, tex))
	fit_uv(canvas, 0, 2)
	p = [canvas]
	_frame(p, w, h, 0.1, M.gold() if gold_frame else M.wood_dark())
	_frame(p, w + 0.08, h + 0.08, 0.03, M.wood_dark(), 0.09)
	export(name, p, [], out, ao="wall")


def star_chart(out: str) -> None:
	"""Wiszący zwój z mapą nieba (drążki u góry i dołu)."""
	w, h = 1.1, 1.5
	canvas = box((-w / 2, -0.02, 0), (w / 2, 0, h), M.material_tex("star_chart", "star_chart.png"))
	fit_uv(canvas, 0, 2)
	p = [canvas]
	for z in (0.0, h):
		p.append(_rod(-w / 2 - 0.06, w / 2 + 0.06, -0.03, z, 0.035, M.wood_dark()))
		for x in (-w / 2 - 0.08, w / 2 + 0.08):
			p.append(sphere((x, -0.03, z), 0.045, M.gold(), seg=8))
	p.append(transform(box((-0.006, -0.01, 0), (0.006, 0.0, 0.42), M.flat("Cord", (0.3, 0.2, 0.12))), (-w / 2, -0.03, h), rot_y=-0.95))
	p.append(transform(box((-0.006, -0.01, 0), (0.006, 0.0, 0.42), M.flat("Cord", (0.3, 0.2, 0.12))), (w / 2, -0.03, h), rot_y=0.95))
	export("star_chart", p, [], out, ao="none")


def wall_shelf(out: str) -> None:
	"""Dwie półki z słojami, butelkami i zwojami; początek: dolna półka (wierzch z=0)."""
	rng = random.Random(5)
	w = 1.6
	p = []
	jar_cols = [(0.4, 0.7, 0.45), (0.75, 0.55, 0.3), (0.5, 0.45, 0.8), (0.85, 0.35, 0.35), (0.6, 0.75, 0.8)]
	for z in (0.0, 0.55):
		p.append(box((-w / 2, -0.32, z - 0.05), (w / 2, 0, z), M.wood()))
		for x in (-w / 2 + 0.15, w / 2 - 0.15):
			p.append(box((x - 0.03, -0.28, z - 0.25), (x + 0.03, 0, z - 0.05), M.wood_dark()))
		x = -w / 2 + 0.1
		while x < w / 2 - 0.15:
			kind = rng.random()
			if kind < 0.45:
				r = rng.uniform(0.05, 0.08)
				hgt = rng.uniform(0.14, 0.24)
				col = jar_cols[rng.randrange(len(jar_cols))]
				p.append(cyl((x + r, -0.16, z + hgt / 2), r, hgt, M.glow(f"Jar{col}", col, 0.15), seg=10))
				p.append(cyl((x + r, -0.16, z + hgt + 0.015), r * 0.85, 0.03, M.wood_dark(), seg=10))
				x += 2 * r + 0.04
			elif kind < 0.7:
				p.append(sphere((x + 0.05, -0.16, z + 0.06), 0.06, M.glow("Liquid_violet", (0.6, 0.3, 0.9), 0.4), seg=8))
				p.append(cyl((x + 0.05, -0.16, z + 0.15), 0.018, 0.08, M.flat("BottleGlass", (0.75, 0.85, 0.85)), seg=6))
				x += 0.14
			else:
				for k in range(rng.randrange(1, 4)):
					p.append(_rod(x, x + 0.3, -0.12 - k * 0.07, z + 0.035, 0.032, M.flat("Parchment", PARCH)))
				x += 0.36
	export("wall_shelf", p, [], out, ao="wall")


def grandfather_clock(out: str) -> None:
	p = [box((-0.3, -0.4, 0), (0.3, 0, 0.15), M.wood_dark()),
		box((-0.25, -0.35, 0.15), (0.25, 0, 1.55), M.wood()),
		box((-0.31, -0.42, 1.55), (0.31, 0, 2.2), M.wood_dark()),
		transform(cyl((0, 0, 0), 0.31, 0.42, M.wood_dark(), seg=16, axis="Y"), (0, -0.21, 2.2)),
		box((-0.12, -0.36, 0.45), (0.12, -0.34, 1.35), M.flat("DarkGlass", (0.1, 0.09, 0.12))),
		cyl((0, -0.37, 0.65), 0.08, 0.02, M.gold(), seg=12, axis="Y"),
		box((-0.008, -0.37, 0.7), (0.008, -0.36, 1.3), M.gold())]
	face = box((-0.24, -0.44, 1.64), (0.24, -0.42, 2.12), M.material_tex("ClockFace", "clock_face.png"))
	fit_uv(face, 0, 2)
	p.append(face)
	export("grandfather_clock", p, [((-0.3, -0.42, 0), (0.3, 0, 2.5))], out, ao="wall")


def coat_rack(out: str) -> None:
	"""Listwa z kołkami i trzy wiszące peleryny; początek: środek listwy."""
	p = [box((-0.8, -0.04, -0.07), (0.8, 0, 0.07), M.wood())]
	cols = [(0.3, 0.17, 0.42), (0.16, 0.33, 0.25), (0.5, 0.14, 0.12)]
	for i, x in enumerate((-0.55, -0.05, 0.45, 0.7)):
		p.append(cyl((x, -0.09, 0), 0.02, 0.1, M.wood_dark(), seg=6, axis="Y"))
		if i < 3:
			cloth = M.flat(f"Cloak{i}", cols[i])
			cloak = box((-0.22, -0.16, -1.25), (0.22, -0.06, -0.05), cloth)
			for v in cloak.data.vertices:  # rozszerzenie ku dołowi, lekko pofałdowana
				f = -v.co.z / 1.25
				v.co.x *= 0.5 + f * 0.9
				v.co.y -= f * 0.05
			p.append(transform(cloak, (x, 0, 0)))
			p.append(sphere((x, -0.12, -0.12), 0.13, cloth, seg=8, scale=(1, 0.7, 0.9)))
	export("coat_rack", p, [], out, ao="wall")


def chandelier(out: str, chain: float = 6.8, name: str = "chandelier") -> None:
	"""Żelazny pierścień z 8 świecami; początek w środku pierścienia. Płomienie w Godot (r=0.8, z=0.27)."""
	p = []
	n = 16
	for i in range(n):
		a = math.tau * i / n
		seg = box((-0.17, -0.025, -0.03), (0.17, 0.025, 0.03), M.iron())
		p.append(transform(seg, (0.8 * math.cos(a), 0.8 * math.sin(a), 0), rot_z=a + math.pi / 2))
	for i in range(8):
		a = math.tau * i / 8
		x, y = 0.8 * math.cos(a), 0.8 * math.sin(a)
		p.append(cyl((x, y, 0.04), 0.05, 0.03, M.iron(), seg=8))
		p.append(cyl((x, y, 0.13), 0.025, 0.16, M.flat("Wax", (0.93, 0.88, 0.74)), seg=8))
	for i in range(3):
		a = math.tau * i / 3
		x, y = 0.8 * math.cos(a), 0.8 * math.sin(a)
		ln = math.sqrt(0.64 + 0.81)
		ch = cyl((0, 0, ln / 2), 0.012, ln, M.iron(), seg=4)
		p.append(transform(ch, (x, y, 0), rot_z=a, rot_y=-math.atan2(0.8, 0.9)))
	p.append(sphere((0, 0, 0.9), 0.07, M.iron(), seg=8))
	p.append(cyl((0, 0, 0.9 + (chain - 0.9) / 2), 0.015, chain - 0.9, M.iron(), seg=4))
	export(name, p, [], out, ao="none")


def lantern_hanging(out: str, chain: float = 6.7, name: str = "lantern_hanging") -> None:
	"""Latarnia na łańcuchu; początek w środku latarni. Szybki świecą (emisja)."""
	p = [box((-0.16, -0.16, -0.25), (0.16, 0.16, -0.21), M.iron()),
		box((-0.18, -0.18, 0.2), (0.18, 0.18, 0.24), M.iron()),
		cyl((0, 0, 0.32), 0.17, 0.16, M.iron(), seg=4, r2=0.02),
		cyl((0, 0, 0.06), 0.03, 0.12, M.flat("Wax", (0.93, 0.88, 0.74)), seg=8)]
	for sx in (-1, 1):
		for sy in (-1, 1):
			p.append(box((sx * 0.15 - 0.02, sy * 0.15 - 0.02, -0.21), (sx * 0.15 + 0.02, sy * 0.15 + 0.02, 0.2), M.iron()))
	glass = box((-0.14, -0.14, -0.21), (0.14, 0.14, 0.2), M.glow("LanternGlass", (1.0, 0.78, 0.45), 1.6))
	p.append(cyl((0, 0, 0.4 + chain / 2), 0.012, chain, M.iron(), seg=4))
	export(name, p, [], out, separate=(glass,), ao="none")


def rug_runner(out: str, length: float = 13.0, w: float = 1.4) -> None:
	"""Chodnik: y 0..length, środek w x=0."""
	r = box((-w / 2, 0, 0), (w / 2, length, 0.012), M.material_tex("Rug", "rug_runner.png"))
	uv = r.data.uv_layers[0]
	for lp in r.data.loops:
		v = r.data.vertices[lp.vertex_index].co
		uv.data[lp.index].uv = ((v.x + w / 2) / w, v.y / (w * 2))
	export("rug_runner", [r], [], out, ao="none")


def chest(out: str) -> None:
	p = [box((-0.45, -0.28, 0), (0.45, 0.28, 0.42), M.wood()),
		transform(cyl((0, 0, 0), 0.28, 0.9, M.wood(), seg=12, axis="X"), (0, 0, 0.42))]
	for v in p[1].data.vertices:  # spłaszczone wieko
		v.co.z = 0.42 + (v.co.z - 0.42) * 0.55
	for x in (-0.3, 0.3):
		p.append(box((x - 0.04, -0.29, 0), (x + 0.04, 0.29, 0.42), M.iron()))
	p.append(box((-0.06, -0.3, 0.3), (0.06, -0.28, 0.42), M.gold()))
	export("chest", p, [((-0.45, -0.28, 0), (0.45, 0.28, 0.58))], out)


def cauldron(out: str) -> None:
	"""Kocioł z zieloną miksturą; początek na podłodze."""
	pot = sphere((0, 0, 0.45), 0.45, M.iron(), seg=16, scale=(1, 1, 0.8))
	cut(pot, box((-1, -1, 0.72), (1, 1, 2), None))
	p = [pot, cyl((0, 0, 0.72), 0.4, 0.05, M.iron(), seg=16),
		cyl((0, 0, 0.69), 0.37, 0.02, M.glow("Brew", (0.35, 0.9, 0.35), 1.2), seg=16)]
	for i in range(3):
		a = math.tau * i / 3
		p.append(transform(cyl((0, 0, 0.15), 0.04, 0.3, M.iron(), seg=6), (0.3 * math.cos(a), 0.3 * math.sin(a), 0)))
	for i, (x, y, r) in enumerate(((0.1, 0.05, 0.05), (-0.12, -0.1, 0.035), (0.05, -0.18, 0.03))):
		p.append(sphere((x, y, 0.7), r, M.glow("Brew", (0.35, 0.9, 0.35), 1.2), seg=8))
	export("cauldron", p, [((-0.45, -0.45, 0), (0.45, 0.45, 0.75))], out)


def _lathe(profile: list, mat, seg: int = 24) -> object:
	"""Bryła obrotowa wokół osi Z z profilu [(r, z), ...]; punkty z r=0 zamykają biegun."""
	bm = bmesh.new()
	rings = []
	for r, z in profile:
		if r <= 1e-6:
			rings.append([bm.verts.new((0, 0, z))])
		else:
			rings.append([bm.verts.new((r * math.cos(math.tau * k / seg), r * math.sin(math.tau * k / seg), z)) for k in range(seg)])
	for a, b in zip(rings, rings[1:]):
		for k in range(seg):
			k2 = (k + 1) % seg
			if len(a) == 1:
				bm.faces.new((a[0], b[k2], b[k]))
			elif len(b) == 1:
				bm.faces.new((a[k], a[k2], b[0]))
			else:
				bm.faces.new((a[k], a[k2], b[k2], b[k]))
	return _obj(bm, mat, True)


def cauldron_open(out: str) -> None:
	"""Kociołek pusty w środku, z otwartym wylotem (stanowisko warzenia: ciecz dodaje gra)."""
	prof = [(0.45 * math.cos(math.radians(a)), 0.45 + 0.36 * math.sin(math.radians(a))) for a in range(-90, 49, 12)]
	prof += [(0.33, 0.725), (0.335, 0.75), (0.30, 0.762), (0.27, 0.745), (0.27, 0.705)]
	prof += [(0.42 * math.cos(math.radians(a)), 0.45 + 0.33 * math.sin(math.radians(a))) for a in range(48, -91, -12)]
	prof[0] = (0.0, prof[0][1])
	prof[-1] = (0.0, prof[-1][1])
	p = [_lathe(prof, M.iron())]
	for i in range(3):
		a = math.tau * i / 3
		p.append(transform(cyl((0, 0, 0.15), 0.04, 0.3, M.iron(), seg=6), (0.3 * math.cos(a), 0.3 * math.sin(a), 0)))
	export("cauldron_open", p, [((-0.45, -0.45, 0), (0.45, 0.45, 0.76))], out)


def mortar(out: str) -> None:
	"""Kamienny moździerz (misa otwarta, wnętrze do z≈0.025) i tłuczek (początek na końcu tłukącym)."""
	stone = M.flat("MortarStone", (0.58, 0.55, 0.52))
	prof = [(0.0, 0.0), (0.06, 0.0), (0.07, 0.01), (0.075, 0.04), (0.073, 0.066), (0.068, 0.076),
		(0.058, 0.074), (0.053, 0.055), (0.04, 0.033), (0.02, 0.026), (0.0, 0.025)]
	export("mortar", [_lathe(prof, stone, 20)], [((-0.075, -0.075, 0), (0.075, 0.075, 0.03))], out)
	pest = [(0.0, 0.0), (0.017, 0.004), (0.021, 0.018), (0.016, 0.045), (0.011, 0.1), (0.012, 0.12), (0.0, 0.13)]
	export("pestle", [_lathe(pest, stone, 12)], [], out)


def cutting_board(out: str) -> None:
	"""Deska do krojenia (blat na z=0.016) i nóż (początek na środku ostrza, ostrze wzdłuż X, rękojeść w -X)."""
	wood = M.flat("BoardWood", (0.55, 0.38, 0.22))
	board = [box((-0.14, -0.085, 0), (0.14, 0.085, 0.016), wood), box((0.14, -0.025, 0), (0.185, 0.025, 0.016), wood)]
	export("cutting_board", board, [((-0.14, -0.085, 0), (0.14, 0.085, 0.016))], out)
	blade = prism([(-0.05, 0.0), (0.04, 0.0), (0.062, 0.007), (0.078, 0.028), (-0.05, 0.03)], -0.001, 0.001, M.iron())
	handle = cyl((-0.1, 0, 0.019), 0.009, 0.1, M.wood_dark(), seg=10, axis="X")
	export("knife", [blade, handle], [], out)


def ladle(out: str) -> None:
	"""Drewniana chochla: początek na dnie czerpaka, trzonek wzdłuż +Z."""
	wood = M.wood_dark()
	bowl = _lathe([(0.0, 0.0), (0.016, 0.003), (0.024, 0.013), (0.025, 0.022), (0.021, 0.022), (0.018, 0.012),
		(0.0, 0.007)], wood, 14)
	handle = cyl((0, 0, 0.17), 0.0055, 0.3, wood, seg=8, r2=0.0045)
	export("ladle", [bowl, handle], [], out)


def plant(out: str, name: str = "plant_pot", leaves: int = 11, scale: float = 1.0, seed: int = 4) -> None:
	rng = random.Random(seed)
	s = scale
	p = [cyl((0, 0, 0.17 * s), 0.21 * s, 0.34 * s, M.flat("Terracotta", (0.72, 0.38, 0.22)), seg=12, r2=0.16 * s),
		cyl((0, 0, 0.35 * s), 0.235 * s, 0.05 * s, M.flat("Terracotta", (0.72, 0.38, 0.22)), seg=12)]
	for i in range(leaves):
		a = math.tau * i / leaves + rng.uniform(-0.2, 0.2)
		tilt = rng.uniform(0.25, 0.9)
		ln = rng.uniform(0.35, 0.6) * s
		col = ("LeafA", (0.3, 0.55, 0.25)) if i % 2 else ("LeafB", (0.2, 0.42, 0.2))
		leaf = sphere((0, 0, ln / 2), ln / 2, M.flat(*col), seg=8, scale=(0.32, 0.08, 1))
		p.append(transform(leaf, (0, 0, 0.33 * s), rot_z=a, rot_x=tilt))
	export(name, p, [], out)


def telescope(out: str) -> None:
	brass = M.flat("Brass", (0.78, 0.6, 0.3))
	p = []
	for i in range(3):
		a = math.tau * i / 3
		leg = cyl((0, 0, -0.55), 0.025, 1.1, M.wood_dark(), seg=6)
		p.append(transform(leg, (0, 0, 1.05), rot_z=a, rot_x=0.3))
	tube = cyl((0, 0, 0), 0.07, 1.3, brass, seg=12, r2=0.05, axis="Y")
	p.append(transform(tube, (0, 0, 1.15), rot_x=0.55))
	p.append(sphere((0, 0, 1.12), 0.07, M.wood_dark(), seg=8))
	export("telescope", p, [((-0.4, -0.4, 0), (0.4, 0.4, 1.4))], out)


def scroll_basket(out: str) -> None:
	rng = random.Random(9)
	p = [cyl((0, 0, 0.22), 0.25, 0.44, M.flat("Wicker", (0.6, 0.45, 0.25)), seg=12, r2=0.28)]
	for i in range(7):
		sc = cyl((0, 0, 0.3), 0.035, 0.6, M.flat("Parchment", PARCH), seg=8)
		p.append(transform(sc, (rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 0.15), rot_x=rng.uniform(-0.3, 0.3), rot_y=rng.uniform(-0.3, 0.3)))
	export("scroll_basket", p, [], out)


def scroll(out: str) -> None:
	export("scroll", [cyl((0, 0, 0.035), 0.035, 0.35, M.flat("Parchment", PARCH), seg=8, axis="X"),
		cyl((0, 0, 0.035), 0.038, 0.03, M.flat("Ribbon", (0.6, 0.15, 0.15)), seg=8, axis="X")], [], out)


def build_all(out: str) -> None:
	framed(out, "portrait_a", "portrait_a.png", 0.9, 1.2, True)
	framed(out, "portrait_b", "portrait_b.png", 0.9, 1.2, False)
	framed(out, "portrait_c", "portrait_c.png", 0.9, 1.2, True)
	framed(out, "world_map", "world_map.png", 1.6, 1.12, False)
	star_chart(out)
	wall_shelf(out)
	grandfather_clock(out)
	coat_rack(out)
	chandelier(out)
	lantern_hanging(out)
	rug_runner(out)
	chest(out)
	cauldron(out)
	cauldron_open(out)
	mortar(out)
	cutting_board(out)
	ladle(out)
	plant(out)
	plant(out, "plant_small", 7, 0.55, 8)
	telescope(out)
	scroll_basket(out)
	scroll(out)
