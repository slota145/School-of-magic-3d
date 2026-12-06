# Elementy architektury kitu. Siatka 4 m, ściany 7 m, grubość 0.7 m.
# Ściana: x 0..4, lico wewnętrzne na y=0 (patrzy w -Y = +Z w Godot), mur w y 0..T.
import math
import random
import bmesh
import kit_materials as M
import kit_vault
from kit_common import arch_curve, arch_pts, box, cut, cyl, export, fit_uv, jitter, prism, sphere, sweep, transform, _obj

G: float = 4.0
H: float = 7.0
T: float = 0.7
VAULT_ZSCALE: float = 0.5
WALL_VARIANTS: tuple = ("wall", "wall_b", "wall_c")


def _overlap(a: tuple, b: tuple) -> bool:
	return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def _stones(parts: list, seed: int, avoid: tuple = (), n: int = 8) -> None:
	"""Pojedyncze kamienie wystające z lica – łamią płaską ścianę."""
	rng = random.Random(seed)
	placed: list = []
	for _ in range(300):
		if len(placed) >= n:
			break
		w, h = rng.uniform(0.35, 0.85), rng.uniform(0.22, 0.38)
		x, z = rng.uniform(0.05, G - w - 0.05), rng.uniform(0.55, H - 0.6 - h)
		r = (x - 0.08, z - 0.08, x + w + 0.08, z + h + 0.08)
		if any(_overlap(r, a) for a in tuple(avoid) + tuple(placed)):
			continue
		placed.append(r)
		d = rng.uniform(0.015, 0.04)
		parts.append(jitter(box((x, -d, z), (x + w, 0.02, z + h), M.stone_block(rng.randrange(3))), 0.012, rng.randrange(9999)))


def _plinth(parts: list, y0: float, y1: float, gap: tuple = ()) -> None:
	"""Cokół 0.45 m na całej długości ściany; gap = (x0, x1) – przerwa na przejście."""
	spans = [(0, gap[0]), (gap[1], G)] if gap else [(0, G)]
	for a, b in spans:
		parts.append(box((a, y0, 0), (b, y1, 0.45), M.stone_trim()))


def _wall_base(parts: list, seed: int = 0, avoid: tuple = (), gap: tuple = ()) -> object:
	w = box((0, 0, 0), (G, T, H), M.stone())
	_plinth(parts, -0.12, 0.01, gap)
	parts.append(box((0, -0.18, H - 0.4), (G, 0.01, H), M.stone_trim()))
	_stones(parts, seed, avoid)
	return w


def wall(out: str) -> None:
	"""Trzy warianty pełnej ściany (inny układ wystających kamieni)."""
	for i, name in enumerate(WALL_VARIANTS):
		parts: list = []
		parts.insert(0, _wall_base(parts, 100 + i))
		export(name, parts, [((0, 0, 0), (G, T, H))], out)
	parts = []
	w = box((0, 0, 0), (G / 2, T, H), M.stone())
	parts += [w, box((0, -0.12, 0), (G / 2, 0.01, 0.45), M.stone_trim()), box((0, -0.18, H - 0.4), (G / 2, 0.01, H), M.stone_trim())]
	_stones(parts, 300, ((G / 2 - 0.05, 0, G + 1, H),), 4)
	export("wall_half", parts, [((0, 0, 0), (G / 2, T, H))], out)


def _shift(pts: list, dx: float) -> list:
	return [(x + dx, z) for x, z in pts]


def _shrink(poly: list, k: float = 0.94) -> list:
	cx = sum(p[0] for p in poly) / len(poly)
	cz = sum(p[1] for p in poly) / len(poly)
	return [(cx + (x - cx) * k, cz + (z - cz) * k) for x, z in poly]


def _surround(parts: list, cx: float, w: float, sill: float, zs: float, r: float, seed: int, y0: float = -0.1, y1: float = 0.05) -> None:
	"""Obramienie otworu z osobnych bloków (węgary + kliny łuku), jak w murze (y0..y1 = głębokość bloków)."""
	rng = random.Random(seed)
	n = 5
	inner = arch_curve(w, zs, r, n=n)
	depths = [0.36 if k in (n - 1, n) else (0.24 if k % 2 == 0 else 0.33) for k in range(2 * n)]
	for k in range(2 * n):
		d = depths[k]
		outer = arch_curve(w + 2 * d, zs, r + d, n=n)
		poly = _shift([inner[k], inner[k + 1], outer[k + 1], outer[k]], cx)
		parts.append(jitter(prism(_shrink(poly), y0, y1, M.stone_trim()), 0.008, rng.randrange(9999)))
	z = sill
	k = 0
	while z < zs - 0.05:
		h = min(rng.uniform(0.42, 0.6), zs - z)
		d = 0.24 if k % 2 == 0 else 0.34
		for side in (-1, 1):
			x0 = cx + side * w / 2
			x1 = x0 + side * d
			poly = [(min(x0, x1), z), (max(x0, x1), z), (max(x0, x1), z + h), (min(x0, x1), z + h)]
			parts.append(jitter(prism(_shrink(poly, 0.95), y0, y1, M.stone_trim()), 0.008, rng.randrange(9999)))
		z += h
		k += 1


def wall_corner(out: str) -> None:
	"""Wypełnienie zewnętrznego narożnika między ścianami (T x T)."""
	export("wall_corner", [box((0, 0, 0), (T, T, H), M.stone())], [((0, 0, 0), (T, T, H))], out)


def wall_crown(out: str) -> None:
	"""Pas muru na koronie ściany bocznej: zasłania szczelinę pod murem lunety sklepienia (vault_16).
	Osobny element, bo zmiana siatki sklepienia wymaga ponownego wypalenia lightmapy."""
	export("wall_crown", [box((0, 0, H - 0.05), (G, T, H + kit_vault.SHELL + 0.08), M.stone())], [], out, ao="none")


WIN_SILL: float = 1.15
WIN_SPRING: float = 4.85  # klucz łuku ~6.2 m, tuż pod gzymsem


def wall_window(out: str) -> None:
	_wall_window("wall_window", M.glass(), out)


def wall_window_stained(out: str) -> None:
	"""Okno z witrażem (jeden obraz na całe okno, UV dopasowane do otworu)."""
	_wall_window("wall_window_stained", M.stained_glass(), out)


def _wall_window(name: str, glass_mat, out: str) -> None:
	inner = _shift(arch_pts(2.0, WIN_SILL, WIN_SPRING, 1.4), G / 2)
	apex = max(z for _, z in inner)
	parts: list = []
	w = _wall_base(parts, 7, ((G / 2 - 1.5, 0.9, G / 2 + 1.5, apex + 0.5),))
	_surround(parts, G / 2, 2.0, WIN_SILL, WIN_SPRING, 1.4, 8)
	cut(w, prism(inner, -1, T + 1, None))
	gy = T * 0.6
	glass = prism(inner, gy - 0.02, gy + 0.02, glass_mat)
	if glass_mat.name == "StainedGlass":
		fit_uv(glass, 0, 2)
	parts += [w,
		box((G / 2 - 0.05, gy - 0.07, WIN_SILL), (G / 2 + 0.05, gy + 0.07, apex), M.stone_trim()),
		box((G / 2 - 1.0, gy - 0.07, 3.6), (G / 2 + 1.0, gy + 0.07, 3.7), M.stone_trim()),
		jitter(box((G / 2 - 1.3, -0.3, WIN_SILL - 0.14), (G / 2 + 1.3, 0.05, WIN_SILL), M.stone_trim()), 0.01, 3)]
	export(name, parts, [((0, 0, 0), (G, T, H))], out, separate=(glass,))


def _wall_door(name: str, sill: float, out: str) -> None:
	parts: list = []
	w = _wall_base(parts, int(sill * 10) + 20, ((G / 2 - 1.5, sill - 0.2, G / 2 + 1.5, sill + 3.5),))
	inner = _shift(arch_pts(1.8, sill, sill + 2.2, 1.2), G / 2)
	_surround(parts, G / 2, 1.8, sill, sill + 2.2, 1.2, 21)
	cut(w, prism(inner, -1, 0.3, None))
	parts += [w, prism(inner, 0.25, 0.32, M.wood_dark())]
	for x in (-0.45, 0.0, 0.45):  # deski drzwi
		parts.append(box((G / 2 + x - 0.012, 0.235, sill), (G / 2 + x + 0.012, 0.25, sill + 2.6), M.wood()))
	for z in (sill + 0.45, sill + 1.75):
		parts.append(box((G / 2 - 0.85, 0.2, z), (G / 2 + 0.6, 0.26, z + 0.1), M.iron()))
		for x in (-0.7, -0.3, 0.1, 0.45):
			parts.append(sphere_stud(G / 2 + x, 0.19, z + 0.05))
	parts.append(cyl((G / 2 + 0.55, 0.18, sill + 1.1), 0.09, 0.03, M.iron(), axis="Y", seg=10))
	parts.append(box((G / 2 - 1.0, -0.25, sill - 0.08), (G / 2 + 1.0, 0.25, sill + 0.02), M.stone_trim()))
	export(name, parts, [((0, 0, 0), (G, T, H))], out)


DOOR_W: float = 1.8
DOOR_SPRING: float = 2.2
DOOR_R: float = 1.2


def wall_doorway(out: str) -> None:
	"""Przejście na wylot (ostry łuk), obramienie i gzymsy z obu stron muru; skrzydło osobno (door_leaf)."""
	parts: list = []
	gap = (G / 2 - DOOR_W / 2 - 0.1, G / 2 + DOOR_W / 2 + 0.1)
	w = _wall_base(parts, 41, ((G / 2 - 1.5, -0.2, G / 2 + 1.5, DOOR_SPRING + DOOR_R + 0.4),), gap)
	inner = _shift(arch_pts(DOOR_W, 0.0, DOOR_SPRING, DOOR_R), G / 2)
	apex = max(z for _, z in inner)
	cut(w, prism(inner, -1, T + 1, None))
	_surround(parts, G / 2, DOOR_W, 0.0, DOOR_SPRING, DOOR_R, 21)
	_surround(parts, G / 2, DOOR_W, 0.0, DOOR_SPRING, DOOR_R, 22, T - 0.05, T + 0.1)
	_plinth(parts, T - 0.01, T + 0.12, gap)  # cokół i gzyms od drugiej strony
	parts += [w,
		box((0, T - 0.01, H - 0.4), (G, T + 0.18, H), M.stone_trim()),
		box((G / 2 - 1.0, -0.25, -0.08), (G / 2 + 1.0, T + 0.25, 0.02), M.stone_trim())]  # próg
	h = G / 2 - DOOR_W / 2
	cols = [((0, 0, 0), (h, T, H)), ((G - h, 0, 0), (G, T, H)), ((h, 0, apex), (G - h, T, H)),
		((G / 2 - 1.0, -0.25, -0.4), (G / 2 + 1.0, T + 0.25, 0.02))]  # próg – podłoga przejścia
	export("wall_doorway", parts, cols, out)


def door_leaf(out: str) -> None:
	"""Skrzydło drzwi do wall_doorway: zawias w x=0, szerokość w +X, grubość y -0.04..0.04, dół z=0."""
	w = DOOR_W - 0.04
	shape = _shift(arch_pts(w, 0.01, DOOR_SPRING, DOOR_R - 0.02), w / 2)
	parts: list = [prism(shape, -0.04, 0.04, M.wood_dark())]
	top = max(z for _, z in shape)
	for side in (-1, 1):
		y0, y1 = (0.035, 0.05) if side > 0 else (-0.05, -0.035)
		for k in range(1, 4):  # fugi desek
			x = w * k / 4
			parts.append(box((x - 0.012, y0, 0.05), (x + 0.012, y1, top - 0.35 - abs(x - w / 2) * 0.4), M.wood()))
		for z in (0.45, 1.85):  # okucia
			parts.append(box((0.02, y0 - 0.01 * side, z), (w - 0.15, y1 + 0.01 * side, z + 0.1), M.iron()))
			for x in (0.12, 0.5, 0.9, 1.3):
				parts.append(sphere_stud(x, y1 + 0.005 if side > 0 else y0 - 0.005, z + 0.05))
		parts.append(cyl((w - 0.28, y1 + 0.03 if side > 0 else y0 - 0.03, 1.1), 0.09, 0.03, M.iron(), axis="Y", seg=10))
	export("door_leaf", parts, [], out)


CORRIDOR_SPRING: float = 5.4
CORRIDOR_R: float = 2.4


CORRIDOR_INSET: float = 0.25  # odsunięcie sklepienia od lica ścian (gzyms impostowy) – bez z-fightingu z murem


def _corridor_inner() -> list:
	return arch_curve(G - 2 * CORRIDOR_INSET, CORRIDOR_SPRING, CORRIDOR_R - CORRIDOR_INSET, n=16)


def _corridor_rib(y0: float, y1: float) -> object:
	inner = _corridor_inner()
	rib_in = arch_curve(G - 2 * CORRIDOR_INSET - 0.5, CORRIDOR_SPRING, CORRIDOR_R - CORRIDOR_INSET - 0.25, n=16)
	return prism(inner + list(reversed(rib_in)), y0, y1, M.wood())


def corridor_vault(out: str) -> None:
	"""Przęsło sklepienia korytarza: ostrołuk na rozpiętość 4 m (x -2..2), długość 4 m (y 0..4),
	wezgłowie 5.4 m na gzymsach impostowych (sklepienie 0.25 m od lica ścian), drewniane żebro
	poprzeczne przy y=0, żebro kalenicowe i zwornik."""
	half = G / 2
	inner = _corridor_inner()
	outer = arch_curve(G + 0.8, CORRIDOR_SPRING, CORRIDOR_R + 0.4, n=16)
	parts: list = [prism(inner + list(reversed(outer)), 0.0, G, M.vault())]
	parts.append(_corridor_rib(-0.16, 0.16))
	for sx in (-1, 1):  # gzymsy impostowe wzdłuż obu ścian
		a, b = sorted((sx * half, sx * (half - CORRIDOR_INSET - 0.05)))
		parts.append(box((a, 0.0, CORRIDOR_SPRING - 0.3), (b, G, CORRIDOR_SPRING), M.stone_trim()))
		c, d = sorted((sx * half, sx * (half - CORRIDOR_INSET - 0.12)))
		parts.append(box((c, -0.2, CORRIDOR_SPRING - 0.65), (d, 0.2, CORRIDOR_SPRING - 0.3), M.stone_trim()))  # wspornik
	apex = max(z for _, z in inner)
	parts.append(box((-0.09, 0.16, apex - 0.16), (0.09, G - 0.16, apex + 0.02), M.wood()))  # kalenica
	parts.append(cyl((0, 0, apex - 0.2), 0.2, 0.18, M.wood_dark(), seg=12))  # zwornik nad żebrem
	parts.append(sphere((0, 0, apex - 0.33), 0.08, M.gold(), seg=10))
	export("corridor_vault", parts, [], out, ao="none")


def corridor_vault_end(out: str) -> None:
	"""Tympanony korytarza; lico na y=0, mur w y 0..0.4.
	corridor_vault_end – całe pole łuku nad wezgłowiem (nad przejściem w korytarz poprzeczny);
	corridor_vault_cap – tylko nad koroną ściany (7 m), na końcu korytarza zamkniętym ścianą."""
	half = G / 2
	inner = _corridor_inner()
	full = [(half - CORRIDOR_INSET + 0.05, CORRIDOR_SPRING - 0.3)] + inner + [(-half + CORRIDOR_INSET - 0.05, CORRIDOR_SPRING - 0.3)]
	parts: list = [prism(full, 0.0, 0.4, M.stone()), _corridor_rib(-0.16, 0.05),
		box((-half, -0.3, CORRIDOR_SPRING - 0.3), (half, 0.02, CORRIDOR_SPRING), M.stone_trim())]  # gzyms
	export("corridor_vault_end", parts, [], out, ao="none")
	top: list = []
	for a, b in zip(inner, inner[1:]):
		if a[1] >= H:
			top.append(a)
		if (a[1] - H) * (b[1] - H) < 0:
			t = (H - a[1]) / (b[1] - a[1])
			top.append((a[0] + (b[0] - a[0]) * t, H))
	if inner[-1][1] >= H:
		top.append(inner[-1])
	export("corridor_vault_cap", [prism(top, 0.0, 0.4, M.stone()), _corridor_rib(-0.16, 0.05)], [], out, ao="none")


def sphere_stud(x: float, y: float, z: float) -> object:
	return cyl((x, y, z), 0.025, 0.03, M.iron(), axis="Y", seg=6)


def wall_door(out: str) -> None:
	_wall_door("wall_door", 0.0, out)


def wall_door_raised(out: str) -> None:
	"""Drzwi 2.4 m nad podłogą (gabinet nad podestem i schodami)."""
	_wall_door("wall_door_raised", 2.4, out)


def wainscot(out: str, h: float = 1.0) -> None:
	"""Drewniana boazeria przed licem ściany (przed cokołem 0.12 m): 4 m i połówka 2 m."""
	for name, ln in (("wainscot", G), ("wainscot_half", G / 2)):
		o = -0.12
		p = [box((0, o - 0.04, 0), (ln, o + 0.12, h), M.wood_dark()),
			box((0, o - 0.11, h - 0.08), (ln, o + 0.12, h), M.wood()),
			box((0, o - 0.09, 0), (ln, o + 0.12, 0.16), M.wood())]
		for i in range(int(ln) + 1):
			x = min(max(float(i), 0.05), ln - 0.05)
			p.append(box((x - 0.05, o - 0.08, 0.16), (x + 0.05, o, h - 0.08), M.wood()))
		for i in range(int(ln)):
			p.append(box((i + 0.14, o - 0.07, 0.3), (i + 0.86, o - 0.03, h - 0.2), M.wood()))
		export(name, p, [], out, ao="wall")


def pillar(out: str) -> None:
	"""Filar przyścienny; początek na licu ściany (y=0), wystaje w -Y. Fazowane krawędzie, opaski."""
	c = 0.09
	shaft = [(-0.4, 0.05), (-0.4, -0.5 + c), (-0.4 + c, -0.5), (0.4 - c, -0.5), (0.4, -0.5 + c), (0.4, 0.05)]
	parts = [prism(shaft, 0.6, H - 0.5, M.stone(), plane="XY")]
	for z in (2.3, 4.3):
		parts.append(jitter(box((-0.45, -0.55, z), (0.45, 0.05, z + 0.14), M.stone_trim()), 0.01, int(z * 10)))
	for i, (mn, mx) in enumerate(((( -0.55, -0.65, 0), (0.55, 0.05, 0.6)), ((-0.48, -0.58, 0.6), (0.48, 0.05, 0.75)),
			((-0.48, -0.58, H - 0.65), (0.48, 0.05, H - 0.5)), ((-0.55, -0.65, H - 0.5), (0.55, 0.05, H)))):
		parts.append(jitter(box(mn, mx, M.stone_trim()), 0.012, i))
	export("pillar", parts, [((-0.55, -0.65, 0), (0.55, 0, H))], out)


def floors(out: str) -> None:
	export("floor_stone", [box((0, 0, -0.3), (G, G, 0), M.flagstone())], [((0, 0, -0.3), (G, G, 0))], out, ao="none")
	export("floor_wood", [box((0, 0, -0.3), (G, G, 0), M.planks())], [((0, 0, -0.3), (G, G, 0))], out, ao="none")


def stage(out: str, h: float = 0.8) -> None:
	export("stage_floor", [box((0, 0, 0), (G, G, h), M.planks())], [((0, 0, 0), (G, G, h))], out, ao="none")
	parts = [box((0, -0.14, h - 0.08), (G, 0.02, h + 0.04), M.wood_dark()),
		box((0, -0.1, 0), (G, 0.01, 0.12), M.wood_dark())]
	for i in range(5):
		x = min(max(i * 1.0, 0.06), G - 0.06)
		parts.append(box((x - 0.06, -0.12, 0), (x + 0.06, 0.01, h - 0.08), M.wood_dark()))
	export("stage_edge", parts, [], out)


def stage_stairs(out: str, h: float = 0.8, width: float = 3.2) -> None:
	"""Schody na podest: górna krawędź w y=0, schodzą w -Y."""
	n = 4
	run = 0.4
	parts = []
	for i in range(n):
		parts.append(box((-width / 2, -run * (n - i), 0), (width / 2, 0, h / n * (i + 1)), M.stone_trim()))
	cheek = [(-run * n - 0.15, 0), (0, 0), (0, h + 0.25), (-run * n - 0.15, 0.35)]
	cols = []
	for y0 in (width / 2, -width / 2 - 0.3):
		parts.append(transform(prism(cheek, y0, y0 + 0.3, M.stone_trim()), rot_z=math.pi / 2))
		cols.append(transform(prism(cheek, y0, y0 + 0.3, None), rot_z=math.pi / 2))
	# rampa kolizji kończy się 2 cm nad podestem i wchodzi na niego – bez krawędzi, o którą zahacza kapsuła
	ramp_pts = [(-run * n, 0), (0.4, 0), (0.4, h + 0.02), (0, h + 0.02)]
	ramp = transform(prism(ramp_pts, -width / 2, width / 2, None), rot_z=math.pi / 2)
	export("stage_stairs", parts, [], out, extra_cols=tuple(cols + [ramp]))


def _vault_r(w: float) -> float:
	return w * 0.7


def vault(out: str, w: float = 16.0) -> None:
	"""Sklepienie krzyżowo-żebrowe przęsła (y 0..4, środek w x=0) + żebro poprzeczne + szczyt."""
	r = _vault_r(w)
	export(f"vault_{int(w)}", kit_vault.build(w, G, H, VAULT_ZSCALE, T), [], out)
	rib_in = arch_curve(w - 0.7, H, r - 0.35, VAULT_ZSCALE)
	rib_out = arch_curve(w + 0.2, H, r + 0.1, VAULT_ZSCALE)
	export(f"vault_rib_{int(w)}", [prism(rib_out + rib_in[::-1], -0.2, 0.2, M.wood())], [], out)
	gable = prism(arch_pts(w + 2 * T, H, H, r + T, VAULT_ZSCALE), 0, T, M.stone())
	export(f"vault_end_{int(w)}", [gable], [], out, ao="none")


def _sector(r0: float, r1: float, a0: float, a1: float, n: int = 6) -> list:
	outer = [(r1 * math.cos(a0 + (a1 - a0) * i / n), r1 * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
	inner = [(r0 * math.cos(a1 + (a0 - a1) * i / n), r0 * math.sin(a1 + (a0 - a1) * i / n)) for i in range(n + 1)]
	return outer + inner


def _helix_ramp(r0: float, r1: float, a0: float, a1: float, z0: float, z1: float, n: int = 24) -> object:
	bm = bmesh.new()
	rows = []
	for i in range(n + 1):
		a = a0 + (a1 - a0) * i / n
		z = z0 + (z1 - z0) * i / n
		c, s = math.cos(a), math.sin(a)
		rows.append([bm.verts.new((r0 * c, r0 * s, z)), bm.verts.new((r1 * c, r1 * s, z)),
			bm.verts.new((r1 * c, r1 * s, -0.01)), bm.verts.new((r0 * c, r0 * s, -0.01))])
	for i in range(n):
		a, b = rows[i], rows[i + 1]
		for k in range(4):
			bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
	bm.faces.new(rows[0][::-1])
	bm.faces.new(rows[-1])
	return _obj(bm, None, False)


def _spiral_rail(rise: float, r_out: float, n: int) -> tuple:
	"""Spiralna poręcz po zewnętrznej krawędzi stopni: drewniany pochwyt, kute tralki,
	słupek z wolutą na dole (dwa najniższe stopnie otwarte – wejście z boku)."""
	rr = r_out - 0.1
	step = math.pi / n
	a0 = -step * 6
	ramp = lambda a: rise * (1 + a / math.pi)  # noqa: E731
	top = lambda a: ramp(a) + 0.95  # noqa: E731
	pos = lambda a, z: (rr * math.cos(a), rr * math.sin(a), z)  # noqa: E731
	# woluta: pozioma spirala wokół słupka startowego
	ac = a0 - 0.16
	c = pos(ac, top(a0))
	p0 = pos(a0, top(a0))
	th0 = math.atan2(p0[1] - c[1], p0[0] - c[0])
	r0 = math.dist(p0[:2], c[:2])
	spiral = []
	for k in range(25):
		t = k / 24
		th = th0 + (1 - t) * math.tau * 1.15
		r = 0.05 + (r0 - 0.05) * t
		spiral.append((c[0] + r * math.cos(th), c[1] + r * math.sin(th), c[2]))
	helix = [pos(a0 + (0.1 - a0) * k / 40, top(a0 + (0.1 - a0) * k / 40)) for k in range(1, 41)]
	parts = [sweep(spiral + helix, 0.085, 0.07, M.wood_dark())]
	# słupki: dolny (pod wolutą) i górny na podeście
	for a, base in ((ac, rise / n), (0.12, rise)):
		x, y, _ = pos(a, 0)
		parts.append(cyl((x, y, (base + top(min(a, 0.1)) - 0.06) / 2), 0.06, top(min(a, 0.1)) - 0.06 - base, M.wood(), seg=10))
		parts.append(sphere((x, y, top(min(a, 0.1)) + 0.06), 0.075, M.wood_dark(), seg=10))
	# kute tralki, po dwie na stopień
	for k in range(12):
		a = -(k + 0.5) * step / 2
		i = int(-a / step)
		base = rise - rise / n * (i + 1)
		x, y, _ = pos(a, 0)
		h = top(a) - base
		parts.append(cyl((x, y, base + h / 2), 0.016, h, M.iron(), seg=6))
		parts.append(sphere((x, y, base + h * 0.4), 0.035, M.iron(), seg=8))
		parts.append(cyl((x, y, base + 0.03), 0.035, 0.06, M.iron(), seg=8))
	col = _helix_ramp(rr - 0.06, rr + 0.06, a0, 0.0, top(a0) + 0.05, top(0) + 0.05)
	return parts, col


def tower_stairs(out: str, rise: float = 1.6, r_in: float = 1.1, r_out: float = 1.95, wall_y: float = 2.0) -> None:
	"""Kręcone schody wokół bębna; podest od strony ściany (+Y), dół po lewej (-X)."""
	n = 8
	parts = [cyl((0, 0, rise / 2), r_in, rise, M.stone_trim(), seg=24)]
	half = [(x, min(y, wall_y)) for x, y in _sector(0, r_out, 0, math.pi, 12)]
	parts.append(prism(half, 0, rise, M.stone_trim(), plane="XY"))
	for i in range(n):
		a0 = -math.pi * i / n
		a1 = -math.pi * (i + 1) / n
		parts.append(prism(_sector(r_in * 0.95, r_out, a1, a0, 3), 0, rise - rise / n * (i + 1), M.stone_trim(), plane="XY"))
	par = _sector(r_out - 0.22, r_out, math.radians(105), math.pi, 8)
	parts.append(prism(par, rise, rise + 0.85, M.stone_trim(), plane="XY"))
	parts.append(prism(_sector(r_out - 0.25, r_out + 0.03, math.radians(105), math.pi, 8), rise + 0.85, rise + 0.95, M.wood(), plane="XY"))
	rail_parts, rail_col = _spiral_rail(rise, r_out, n)
	parts += rail_parts
	cols = (rail_col, cyl((0, 0, rise / 2), r_in, rise, None, seg=16, smooth=False),
		prism(half, 0, rise, None, plane="XY"),
		prism(par, rise, rise + 0.95, None, plane="XY"),
		_helix_ramp(r_in * 0.95, r_out, -math.pi, 0.0, 0.0, rise + 0.02),
		_helix_ramp(r_in * 0.95, r_out, 0.0, 0.35, rise + 0.02, rise + 0.02, 3))
	export("tower_stairs", parts, [], out, extra_cols=cols)


def build_all(out: str) -> None:
	wall(out)
	wainscot(out)
	wall_corner(out)
	wall_crown(out)
	wall_window(out)
	wall_window_stained(out)
	wall_door(out)
	wall_door_raised(out)
	wall_doorway(out)
	door_leaf(out)
	corridor_vault(out)
	corridor_vault_end(out)
	pillar(out)
	floors(out)
	stage(out)
	stage_stairs(out)
	vault(out)
	tower_stairs(out)
