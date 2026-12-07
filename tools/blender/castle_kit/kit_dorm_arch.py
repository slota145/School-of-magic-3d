# Architektura dwupiętrowego dormitorium: ścianki działowe z pruskim murem, strop z belkami,
# schody, drzwi pokoi, okna na dwóch kondygnacjach, niski kominek, balustrada.
# Ścianka: x 0..4, lica y=0 (patrzy w -Y) i y=PT, wysokość WH (od podłogi do spodu stropu).
import math
import kit_materials as M
import kit_decor
from kit_architecture import G, H, T, _shift, _surround, _wall_base
from kit_common import arch_pts, box, cut, cyl, export, jitter, prism, sphere, sweep, transform

FH: float = 3.7  # wysokość piętra (wierzch stropu)
SLAB: float = 0.3
WH: float = FH - SLAB  # wysokość ścianki
PT: float = 0.25  # grubość ścianki
DOOR_X0: float = 1.45
DOOR_X1: float = 2.55
DOOR_H: float = 2.3
BEAM: float = 0.22
STAIR_W: float = 1.2
STAIR_N: int = 19
STAIR_RUN: float = 0.28


def plaster():
	return M.flat("Plaster", (0.97, 0.92, 0.8))


def _beam(mn, mx, seed: int) -> object:
	return jitter(box(mn, mx, M.wood_dark()), 0.008, seed)


def _timber(parts: list, posts: list, braces: list, seed: int, gaps: tuple = ()) -> None:
	"""Szachulec na obu licach: podwalina, oczep, słupki (posts – x środków), zastrzały (x0, x1)."""
	for k, (y0, y1) in enumerate(((-0.04, 0.0), (PT, PT + 0.04))):
		spans = [(0, gaps[0]), (gaps[1], G)] if gaps else [(0, G)]
		for a, b in spans:
			parts.append(_beam((a, y0, 0), (b, y1, 0.2), seed + k))
		parts.append(_beam((0, y0, WH - 0.22), (G, y1, WH), seed + 2 + k))
		for i, x in enumerate(posts):
			parts.append(_beam((x - 0.08, y0, 0.2), (x + 0.08, y1, WH - 0.22), seed + 10 * i + k))
		for i, (x0, x1) in enumerate(braces):  # zastrzał po przekątnej pola
			z0, z1 = 0.2, WH - 0.22
			ln = math.hypot(x1 - x0, z1 - z0)
			b = box((-0.07, y0, 0), (0.07, y1, ln), M.wood_dark())
			parts.append(transform(b, (x0, 0, z0), rot_y=math.atan2(x1 - x0, z1 - z0)))


def dorm_partition(out: str) -> None:
	p = [box((0, 0.01, 0), (G, PT - 0.01, WH), plaster())]
	_timber(p, [0.08, G / 2, G - 0.08], [(0.2, 1.9), (G - 0.2, G / 2 + 0.1)], 1)
	export("dorm_partition", p, [((0, 0, 0), (G, PT, WH))], out, ao="wall")


def dorm_partition_door(out: str) -> None:
	"""Ścianka z prostokątnymi drzwiami (otwór x DOOR_X0..DOOR_X1, wys. DOOR_H); skrzydło: dorm_door_leaf."""
	p = [box((0, 0.01, 0), (DOOR_X0, PT - 0.01, WH), plaster()),
		box((DOOR_X1, 0.01, 0), (G, PT - 0.01, WH), plaster()),
		box((DOOR_X0, 0.01, DOOR_H), (DOOR_X1, PT - 0.01, WH), plaster()),
		box((DOOR_X0 - 0.05, -0.02, 0), (DOOR_X1 + 0.05, PT + 0.02, 0.02), M.wood_dark())]  # próg
	_timber(p, [0.08, DOOR_X0 - 0.09, DOOR_X1 + 0.09, G - 0.08], [(0.2, 1.2)], 3, (DOOR_X0 - 0.17, DOOR_X1 + 0.17))
	for y0, y1 in ((-0.06, 0.0), (PT, PT + 0.06)):  # nadproże i opaski
		p.append(_beam((DOOR_X0 - 0.2, y0, DOOR_H), (DOOR_X1 + 0.2, y1, DOOR_H + 0.2), 7))
	for x in (DOOR_X0, DOOR_X1):
		p.append(box((x - 0.03, -0.01, 0), (x + 0.03, PT + 0.01, DOOR_H), M.wood_dark()))
	cols = [((0, 0, 0), (DOOR_X0, PT, WH)), ((DOOR_X1, 0, 0), (G, PT, WH)), ((DOOR_X0, 0, DOOR_H), (DOOR_X1, PT, WH))]
	export("dorm_partition_door", p, cols, out, ao="wall")


def dorm_partition_arch(out: str) -> None:
	"""Ścianka z szerokim przejściem bez drzwi (x 1..3, wys. 2.6) i zastrzałami w narożach."""
	x0, x1, h = 1.0, 3.0, 2.6
	p = [box((0, 0.01, 0), (x0, PT - 0.01, WH), plaster()), box((x1, 0.01, 0), (G, PT - 0.01, WH), plaster()),
		box((x0, 0.01, h), (x1, PT - 0.01, WH), plaster())]
	_timber(p, [0.08, x0 - 0.08, x1 + 0.08, G - 0.08], [], 5, (x0 - 0.16, x1 + 0.16))
	for y0, y1 in ((-0.07, 0.0), (PT, PT + 0.07)):
		p.append(_beam((x0 - 0.25, y0, h), (x1 + 0.25, y1, h + 0.24), 9))
		for sx, x in ((1, x0), (-1, x1)):  # wsporniki pod nadprożem
			p.append(prism([(x, h), (x + sx * 0.45, h), (x, h - 0.45)], y0, y1, M.wood_dark()))
	cols = [((0, 0, 0), (x0, PT, WH)), ((x1, 0, 0), (G, PT, WH)), ((x0, 0, h), (x1, PT, WH))]
	export("dorm_partition_arch", p, cols, out, ao="wall")


def dorm_door_leaf(out: str) -> None:
	"""Skrzydło do dorm_partition_door: zawias w x=0, szer. +X, grubość y -0.03..0.03, dół z=0."""
	w, h = DOOR_X1 - DOOR_X0 - 0.04, DOOR_H - 0.03
	p = [box((0, -0.03, 0.01), (w, 0.03, h), M.wood())]
	for side in (-1, 1):
		y0, y1 = (0.03, 0.045) if side > 0 else (-0.045, -0.03)
		for x in (0.06, w - 0.06):
			p.append(box((x - 0.05, y0, 0.05), (x + 0.05, y1, h - 0.05), M.wood_dark()))
		for z in (0.05, h / 2 - 0.05, h - 0.15):
			p.append(box((0.06, y0, z), (w - 0.06, y1, z + 0.1), M.wood_dark()))
		for z in (0.35, h - 0.45):  # zawiasy pasowe
			p.append(box((0.0, y0 - 0.005 * side, z), (0.45, y1 + 0.005 * side, z + 0.06), M.iron()))
		yr = y1 + 0.02 if side > 0 else y0 - 0.02
		p.append(cyl((w - 0.15, yr, 1.05), 0.06, 0.02, M.iron(), axis="Y", seg=10))
		p.append(transform(cyl((0, 0, 0), 0.05, 0.012, M.iron(), axis="X", seg=12), (w - 0.15, yr + 0.02 * side, 0.98)))
	export("dorm_door_leaf", p, [], out)


def _slab(beams: bool) -> list:
	p = [box((0, 0, -SLAB), (G, G, 0), M.planks())]
	if beams:
		for i, y in enumerate((1.0, 3.0)):
			p.append(_beam((0, y - BEAM / 2, -SLAB - 0.22), (G, y + BEAM / 2, -SLAB + 0.01), 40 + i))
	return p


def dorm_floor(out: str) -> None:
	"""Strop/podłoga piętra 4 × 4 m: deski od góry (z=0), dwie belki pod spodem wzdłuż X."""
	export("dorm_floor", _slab(True), [((0, 0, -SLAB), (G, G, 0))], out, ao="none")
	export("dorm_floor_plain", _slab(False), [((0, 0, -SLAB), (G, G, 0))], out, ao="none")


def dorm_stairs(out: str) -> None:
	"""Proste drewniane schody: dół w y=0, wchodzą w +Y na wysokość FH; balustrada po stronie -X."""
	rise, run = FH / STAIR_N, (STAIR_N - 1) * STAIR_RUN
	x = STAIR_W / 2
	p = []
	for i in range(STAIR_N - 1):
		y0, z1 = i * STAIR_RUN, (i + 1) * rise
		p.append(box((-x, y0, 0), (x, y0 + STAIR_RUN, z1 - 0.04), M.wood_dark()))
		p.append(jitter(box((-x - 0.02, y0 - 0.03, z1 - 0.045), (x, y0 + STAIR_RUN, z1), M.wood()), 0.004, i))
	panel = [(0, 0), (run, 0), (run, FH - SLAB), (0, rise + 0.06)]
	p.append(transform(prism(panel, x, x + 0.05, M.wood_dark()), rot_z=math.pi / 2))
	for i in range(1, 6):  # listwy płycin na boku
		yy = run * i / 6
		p.append(box((-x - 0.08, yy - 0.04, 0), (-x - 0.05, yy + 0.04, yy / run * (FH - SLAB) + rise * 0.5), M.wood()))
	rx = -x - 0.02
	hr = 0.92
	for i in range(STAIR_N - 1):  # tralki
		y = (i + 0.5) * STAIR_RUN
		zt = (i + 1) * rise
		p.append(cyl((rx, y, zt + (y / run * FH + hr - zt) / 2), 0.022, y / run * FH + hr - zt, M.wood(), seg=6))
	p.append(sweep([(rx, -0.1, hr + 0.1), (rx, run, FH + hr)], 0.09, 0.07, M.wood_dark()))
	for y, z in ((-0.1, 0.0), (run - 0.1, FH - rise)):  # słupki początkowy i końcowy
		p.append(box((rx - 0.07, y - 0.07, z), (rx + 0.07, y + 0.07, z + hr + 0.25), M.wood_dark()))
		p.append(sphere((rx, y, z + hr + 0.33), 0.08, M.wood_dark(), seg=8))
	ramp = transform(prism([(0, 0), (run + 0.4, 0), (run + 0.4, FH + 0.02), (run, FH + 0.02)], -x, x, None), rot_z=math.pi / 2)
	rail = transform(prism([(-0.2, 0), (run, FH), (run, FH + 1.1), (-0.2, 1.1)], x, x + 0.08, None), rot_z=math.pi / 2)
	export("dorm_stairs", p, [], out, extra_cols=(ramp, rail))


def dorm_railing(out: str) -> None:
	"""Balustrada 4 m wzdłuż X (x 0..4), wys. 1 m."""
	p = [box((0, -0.05, 0.92), (G, 0.05, 1.0), M.wood_dark()), box((0, -0.04, 0.0), (G, 0.04, 0.1), M.wood_dark())]
	for x in (0.07, G - 0.07):
		p.append(box((x - 0.07, -0.07, 0), (x + 0.07, 0.07, 1.1), M.wood_dark()))
	for i in range(1, 20):
		p.append(cyl((G * i / 20, 0, 0.51), 0.022, 0.82, M.wood(), seg=6))
	export("dorm_railing", p, [((0, -0.06, 0), (G, 0.06, 1.1))], out)


def _small_window(parts: list, w, sill: float, seed: int) -> object:
	zs = sill + 0.95
	inner = _shift(arch_pts(1.3, sill, zs, 0.9), G / 2)
	_surround(parts, G / 2, 1.3, sill, zs, 0.9, seed)
	cut(w, prism(inner, -1, T + 1, None))
	gy = T * 0.6
	parts.append(box((G / 2 - 0.04, gy - 0.06, sill), (G / 2 + 0.04, gy + 0.06, zs + 0.86), M.stone_trim()))
	parts.append(jitter(box((G / 2 - 0.9, -0.28, sill - 0.12), (G / 2 + 0.9, 0.05, sill), M.stone_trim()), 0.01, seed))
	return prism(inner, gy - 0.02, gy + 0.02, M.glass())


def wall_window_double(out: str) -> None:
	"""Mur 7 m z dwoma małymi oknami – po jednym na kondygnację (parapety 0.9 i FH+0.8)."""
	parts: list = []
	lo, hi = 0.9, FH + 0.8
	w = _wall_base(parts, 61, ((G / 2 - 1.1, lo - 0.3, G / 2 + 1.1, lo + 2.3), (G / 2 - 1.1, hi - 0.3, G / 2 + 1.1, H - 0.5)))
	glass = (_small_window(parts, w, lo, 62), _small_window(parts, w, hi, 63))
	parts.insert(0, w)
	export("wall_window_double", parts, [((0, 0, 0), (G, T, H))], out, separate=glass)


def fireplace_low(out: str) -> None:
	"""Kominek pod strop parteru (kapa do WH). Ogień w Godot jak w fireplace (fireplace_lit)."""
	body = box((-1.3, -0.85, 0), (1.3, 0, 1.6), M.stone_trim())
	cut(body, prism(arch_pts(1.4, -0.1, 0.8, 0.85), -1.5, -0.25, None))
	p = [body, box((-0.75, -0.3, 0.0), (0.75, -0.2, 1.2), M.soot()),
		box((-1.55, -1.25, 0), (1.55, 0, 0.08), M.stone_trim()),
		box((-1.5, -1.0, 1.6), (1.5, 0, 1.76), M.stone_trim()),
		box((-1.05, -0.65, 1.76), (1.05, 0, WH), M.stone()),
		box((-1.12, -0.72, WH - 0.3), (1.12, 0, WH - 0.16), M.stone_trim()),
		prism([(0, 2.0), (0.36, 2.55), (0, 3.1), (-0.36, 2.55)], -0.7, -0.64, M.gold()),
		prism([(0, 2.2), (0.21, 2.55), (0, 2.9), (-0.21, 2.55)], -0.73, -0.69, M.flat("Ember", (0.7, 0.25, 0.1))),
		box((-0.5, -0.75, 0.08), (0.5, -0.35, 0.12), M.iron())]
	for i, (x, rz) in enumerate(((-0.12, 0.3), (0.15, -0.25), (0.0, 0.05))):
		log = cyl((0, 0, 0), 0.07, 0.75, M.wood_dark(), seg=8, axis="X")
		p.append(transform(log, (x, -0.55, 0.2 + (0.12 if i == 2 else 0)), rot_z=rz))
	export("fireplace_low", p, [((-1.3, -0.9, 0), (1.3, 0, 1.76)), ((-1.05, -0.65, 1.76), (1.05, 0, WH))], out, ao="wall")


def short_lights(out: str) -> None:
	"""Latarnia i świecznik na krótkim łańcuchu (pod strop 3.4 m)."""
	kit_decor.lantern_hanging(out, chain=0.5, name="lantern_short")
	kit_decor.chandelier(out, chain=0.8, name="chandelier_short")


def build_all(out: str) -> None:
	dorm_partition(out)
	dorm_partition_door(out)
	dorm_partition_arch(out)
	dorm_door_leaf(out)
	dorm_floor(out)
	dorm_stairs(out)
	dorm_railing(out)
	wall_window_double(out)
	fireplace_low(out)
	short_lights(out)
