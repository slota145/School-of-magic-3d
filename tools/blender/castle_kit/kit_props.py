# Meble i rekwizyty sali. Przedmioty przyścienne: tył na y=0, wystają w -Y.
# Wolnostojące: środek w (0,0), podłoga z=0; "przód" (strona ucznia) to -Y.
import math
import random
import bmesh
import kit_materials as M
from kit_common import _obj, arch_pts, box, cut, cyl, export, fit_uv, prism, sphere, transform

BOOK_COLORS = [(0.45, 0.12, 0.1), (0.14, 0.28, 0.2), (0.16, 0.2, 0.4), (0.42, 0.3, 0.12), (0.3, 0.14, 0.35), (0.55, 0.45, 0.3)]


def _book_mat(i: int):
	return M.flat(f"Book{i}", BOOK_COLORS[i % len(BOOK_COLORS)])


def desk(out: str) -> None:
	w, d, h = 2.2, 0.75, 0.8
	p = [box((-w / 2, -d / 2, h - 0.07), (w / 2, d / 2, h), M.wood())]
	for sx in (-1, 1):
		for sy in (-1, 1):
			x, y = sx * (w / 2 - 0.12), sy * (d / 2 - 0.1)
			p.append(box((x - 0.05, y - 0.05, 0), (x + 0.05, y + 0.05, h - 0.07), M.wood_dark()))
		p.append(box((sx * (w / 2 - 0.12) - 0.04, -d / 2 + 0.1, 0.12), (sx * (w / 2 - 0.12) + 0.04, d / 2 - 0.1, 0.2), M.wood_dark()))
	p.append(box((-w / 2 + 0.12, -0.03, 0.12), (w / 2 - 0.12, 0.03, 0.2), M.wood_dark()))
	p.append(box((-w / 2 + 0.1, d / 2 - 0.1, h - 0.28), (w / 2 - 0.1, d / 2 - 0.06, h - 0.07), M.wood_dark()))
	export("desk", p, [((-w / 2, -d / 2, 0), (w / 2, d / 2, h))], out)


def bench(out: str) -> None:
	w, d, h = 2.2, 0.38, 0.47
	p = [box((-w / 2, -d / 2, h - 0.06), (w / 2, d / 2, h), M.wood())]
	for sx in (-1, 1):
		x = sx * (w / 2 - 0.2)
		p.append(box((x - 0.04, -d / 2 + 0.03, 0), (x + 0.04, d / 2 - 0.03, h - 0.06), M.wood_dark()))
	p.append(box((-w / 2 + 0.2, -0.03, 0.12), (w / 2 - 0.2, 0.03, 0.2), M.wood_dark()))
	export("bench", p, [((-w / 2, -d / 2, 0), (w / 2, d / 2, h))], out)


def teacher_desk(out: str) -> None:
	w, d, h = 2.4, 1.0, 0.86
	p = [box((-w / 2 - 0.06, -d / 2 - 0.06, h - 0.08), (w / 2 + 0.06, d / 2 + 0.06, h), M.wood_dark()),
		box((-w / 2, -d / 2 + 0.02, 0.1), (w / 2, -d / 2 + 0.08, h - 0.08), M.wood_dark())]
	for sx in (-1, 1):
		x0, x1 = sorted((sx * w / 2, sx * 0.45))
		p.append(box((x0, -d / 2, 0), (x1, d / 2, h - 0.08), M.wood()))
		p.append(box((x0 - 0.03, -d / 2 - 0.03, 0), (x1 + 0.03, d / 2 + 0.03, 0.1), M.wood_dark()))
		for k in range(2):
			z0 = 0.15 + k * 0.32
			p.append(box((x0 + 0.08, -d / 2 - 0.03, z0), (x1 - 0.08, -d / 2 + 0.01, z0 + 0.26), M.wood_dark()))
			p.append(sphere(((x0 + x1) / 2, -d / 2 - 0.05, z0 + 0.13), 0.025, M.gold(), seg=8))
	for x in (-0.3, 0.0, 0.3):
		p.append(box((x - 0.12, -d / 2 - 0.02, 0.2), (x + 0.12, -d / 2 + 0.03, h - 0.15), M.wood()))
	export("teacher_desk", p, [((-w / 2, -d / 2, 0), (w / 2, d / 2, h))], out)


def teacher_chair(out: str) -> None:
	p = [box((-0.3, -0.28, 0.46), (0.3, 0.28, 0.54), M.wood_dark())]
	for sx in (-1, 1):
		for sy in (-1, 1):
			p.append(box((sx * 0.25 - 0.04, sy * 0.23 - 0.04, 0), (sx * 0.25 + 0.04, sy * 0.23 + 0.04, 0.46), M.wood_dark()))
	back = prism(arch_pts(0.6, 0.54, 1.25, 0.4), 0.22, 0.3, M.wood())
	p.append(back)
	p.append(box((-0.08, 0.2, 1.1), (0.08, 0.31, 1.26), M.flat("Velvet", (0.36, 0.12, 0.16))))
	export("teacher_chair", p, [((-0.3, -0.28, 0), (0.3, 0.3, 1.3))], out)


def _books_row(p: list, x0: float, x1: float, z: float, depth: float, rng: random.Random) -> None:
	x = x0
	while x < x1 - 0.06:
		t = rng.uniform(0.04, 0.09)
		hgt = rng.uniform(0.26, 0.42)
		if rng.random() < 0.07:
			x += rng.uniform(0.08, 0.2)
			continue
		b = box((-t / 2, -depth, 0), (t / 2, 0, hgt), _book_mat(rng.randrange(6)))
		tilt = math.radians(rng.uniform(8, 18)) if rng.random() < 0.06 else 0.0
		transform(b, (x + t / 2, -0.03, z), rot_y=tilt)
		p.append(b)
		x += t + 0.004 + (0.05 if tilt else 0.0)


def bookshelf(out: str) -> None:
	w, d, h = 1.8, 0.45, 2.9
	rng = random.Random(3)
	p = [box((-w / 2, -0.05, 0), (w / 2, 0, h), M.wood_dark()),
		box((-w / 2 - 0.08, -d - 0.08, h - 0.12), (w / 2 + 0.08, 0, h), M.wood()),
		box((-w / 2 - 0.04, -d - 0.04, 0), (w / 2 + 0.04, 0, 0.12), M.wood())]
	for sx in (-1, 1):
		p.append(box((sx * w / 2 - 0.05, -d, 0), (sx * w / 2 + 0.05, 0, h - 0.12), M.wood()))
	for i, z in enumerate((0.12, 0.66, 1.2, 1.74, 2.28)):
		if i > 0:
			p.append(box((-w / 2, -d, z - 0.04), (w / 2, 0, z), M.wood()))
		_books_row(p, -w / 2 + 0.05, w / 2 - 0.05, z, 0.3, rng)
	export("bookshelf", p, [((-w / 2, -d, 0), (w / 2, 0, h))], out, ao="wall")


def fireplace(out: str) -> None:
	"""Kominek z kapą do sufitu (6.2 m nad podstawą). Ogień w Godot w (0, 0.25, 0.45)."""
	body = box((-1.3, -0.85, 0), (1.3, 0, 1.6), M.stone_trim())
	opening = arch_pts(1.4, -0.1, 0.8, 0.85)
	cut(body, prism(opening, -1.5, -0.25, None))
	p = [body,
		box((-0.75, -0.3, 0.0), (0.75, -0.2, 1.2), M.soot()),
		box((-1.55, -1.25, 0), (1.55, 0, 0.08), M.stone_trim()),
		box((-1.5, -1.0, 1.6), (1.5, 0, 1.76), M.stone_trim()),
		box((-1.05, -0.65, 1.76), (1.05, 0, 4.2), M.stone()),
		box((-0.85, -0.55, 4.2), (0.85, 0, 6.2), M.stone()),
		box((-1.1, -0.7, 4.05), (1.1, 0, 4.2), M.stone_trim()),
		transform(prism([(0, 2.1), (0.42, 2.85), (0, 3.6), (-0.42, 2.85)], -0.7, -0.64, M.gold()), (0, 0, 0)),
		transform(prism([(0, 2.35), (0.25, 2.85), (0, 3.35), (-0.25, 2.85)], -0.73, -0.69, M.flat("Ember", (0.7, 0.25, 0.1))), (0, 0, 0)),
		box((-0.5, -0.75, 0.08), (0.5, -0.35, 0.12), M.iron())]
	for i, (x, rz) in enumerate(((-0.12, 0.3), (0.15, -0.25), (0.0, 0.05))):
		log = cyl((0, 0, 0), 0.07, 0.75, M.wood_dark(), seg=8, axis="X")
		p.append(transform(log, (x, -0.55, 0.2 + (0.12 if i == 2 else 0)), rot_z=rz))
	export("fireplace", p, [((-1.3, -0.9, 0), (1.3, 0, 1.76)), ((-1.05, -0.65, 1.76), (1.05, 0, 6.2))], out, ao="wall")


def chalkboard(out: str) -> None:
	w, h = 3.0, 1.6
	board = box((-w / 2, -0.04, 0), (w / 2, 0, h), M.chalkboard())
	fit_uv(board, 0, 2)
	p = [board, box((-w / 2 - 0.1, -0.08, -0.1), (w / 2 + 0.1, 0, 0), M.wood()),
		box((-w / 2 - 0.1, -0.08, h), (w / 2 + 0.1, 0, h + 0.1), M.wood()),
		box((-w / 2 - 0.1, -0.08, 0), (-w / 2, 0, h), M.wood()),
		box((w / 2, -0.08, 0), (w / 2 + 0.1, 0, h), M.wood()),
		box((-w / 2, -0.2, -0.13), (w / 2, -0.02, -0.08), M.wood_dark())]
	for x in (-0.9, 0.9):
		p.append(transform(box((-0.01, -0.01, 0), (0.01, 0.01, 0.6), M.iron()), (x, -0.04, h + 0.1), rot_y=math.copysign(0.5, x)))
	export("chalkboard", p, [], out, ao="wall")


def banner(out: str, color: str, mat=None, name: str = "") -> None:
	"""Sztandar: drążek w z=0, płótno w dół do -2.2 z ostrym końcem. mat/name – np. proporzec domu."""
	w, h, nx, nz = 1.0, 2.2, 6, 14
	bm = bmesh.new()
	grid = []
	for j in range(nz + 1):
		row = []
		for i in range(nx + 1):
			u = i / nx
			x = (u - 0.5) * w
			z = -h * j / nz
			if j == nz:
				z -= 0.35 * (1 - abs(u - 0.5) * 2)
			y = -0.05 - 0.04 * math.sin(u * math.pi * 2.0 + j * 0.3) * (j / nz)
			row.append(bm.verts.new((x, y, z)))
		grid.append(row)
	for j in range(nz):
		for i in range(nx):
			bm.faces.new((grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]))
	cloth = _obj(bm, mat if mat else M.banner(color), False)
	if cloth.data.polygons[0].normal.y > 0:
		cloth.data.flip_normals()
	fit_uv(cloth, 0, 2)
	p = [cloth, cyl((0, -0.05, 0.02), 0.025, 1.2, M.wood_dark(), seg=8, axis="X")]
	for x in (-0.62, 0.62):
		p.append(sphere((x, -0.05, 0.02), 0.045, M.gold(), seg=8))
	export(name if name else f"banner_{color}", p, [], out, ao="none")


def torch(out: str) -> None:
	"""Uchwyt pochodni; płomień w Godot w (0, 0.5, 0.3)."""
	p = [box((-0.08, -0.04, -0.2), (0.08, 0, 0.12), M.iron()),
		transform(box((-0.025, -0.3, -0.025), (0.025, 0, 0.025), M.iron()), (0, 0, -0.08), rot_x=-0.45),
		cyl((0, -0.3, 0.05), 0.05, 0.12, M.iron(), seg=8, r2=0.08),
		cyl((0, -0.3, 0.22), 0.035, 0.42, M.wood_dark(), seg=8),
		cyl((0, -0.3, 0.42), 0.055, 0.1, M.soot(), seg=8)]
	export("torch", p, [], out, ao="none")


def candle(out: str) -> None:
	"""Świeca na podstawce; płomień w Godot w (0, 0.2, 0)."""
	p = [cyl((0, 0, 0.01), 0.06, 0.02, M.gold(), seg=12),
		cyl((0, 0, 0.09), 0.025, 0.15, M.flat("Wax", (0.93, 0.88, 0.74)), seg=10)]
	export("candle", p, [], out)


def small_props(out: str) -> None:
	ring = cyl((0, 0, 0), 0.23, 0.02, M.gold(), seg=20, axis="Y")
	cut(ring, cyl((0, 0, 0), 0.2, 0.2, None, seg=20, axis="Y"))
	globe = [cyl((0, 0, 0.015), 0.13, 0.03, M.wood_dark(), seg=12), cyl((0, 0, 0.12), 0.02, 0.2, M.gold(), seg=6),
		sphere((0, 0, 0.42), 0.19, M.flat("GlobeSea", (0.22, 0.42, 0.55)), seg=16),
		sphere((0.06, -0.08, 0.48), 0.12, M.flat("GlobeLand", (0.45, 0.55, 0.3)), seg=10, scale=(1, 0.7, 0.9)),
		transform(ring, (0, 0, 0.42), rot_y=0.4)]
	export("globe", globe, [], out)
	for name, rgb in (("potion_pink", (0.95, 0.3, 0.6)), ("potion_green", (0.3, 0.85, 0.35))):
		export(name, [sphere((0, 0, 0.07), 0.07, M.glow("Liquid_" + name, rgb, 0.6), seg=12),
			cyl((0, 0, 0.17), 0.022, 0.1, M.flat("BottleGlass", (0.75, 0.85, 0.85)), seg=8),
			cyl((0, 0, 0.23), 0.026, 0.03, M.wood(), seg=8)], [], out)
	export("book_closed", [box((-0.11, -0.15, 0), (0.11, 0.15, 0.05), _book_mat(1)),
		box((-0.1, -0.145, 0.006), (0.106, 0.145, 0.044), M.flat("Pages", (0.92, 0.87, 0.72)))], [], out)
	stack = []
	for i in range(3):
		stack.append(transform(box((-0.12, -0.16, 0), (0.12, 0.16, 0.06), _book_mat(i * 2)), (0, 0, i * 0.06), rot_z=0.25 * (i - 1)))
	export("book_stack", stack, [], out)
	pages = M.flat("Pages", (0.92, 0.87, 0.72))
	export("book_open", [box((-0.24, -0.16, 0), (0.24, 0.16, 0.012), _book_mat(0)),
		transform(box((0, -0.15, 0), (0.22, 0.15, 0.02), pages), (0.005, 0, 0.012), rot_y=-0.08),
		transform(box((-0.22, -0.15, 0), (0, 0.15, 0.02), pages), (-0.005, 0, 0.012), rot_y=0.08)], [], out)
	quill = transform(sphere((0, 0, 0), 0.03, M.flat("Feather", (0.95, 0.95, 0.92)), seg=8, scale=(0.3, 1, 5)), (0.04, 0, 0.14), rot_y=0.35)
	export("inkwell", [cyl((0, 0, 0.03), 0.035, 0.06, M.flat("InkGlass", (0.12, 0.16, 0.35)), seg=10), quill], [], out)
	export("side_table", [cyl((0, 0, 0.72), 0.42, 0.05, M.wood(), seg=16), cyl((0, 0, 0.36), 0.05, 0.7, M.wood_dark(), seg=8),
		cyl((0, 0, 0.03), 0.25, 0.06, M.wood_dark(), seg=12)], [((-0.42, -0.42, 0), (0.42, 0.42, 0.75))], out)
	stool = [cyl((0, 0, 0.62), 0.2, 0.05, M.wood(), seg=12)]
	for a in range(3):
		ang = a * math.tau / 3
		stool.append(transform(cyl((0, 0, 0.3), 0.025, 0.62, M.wood_dark(), seg=6), (0.13 * math.cos(ang), 0.13 * math.sin(ang), 0)))
	export("stool", stool, [((-0.2, -0.2, 0), (0.2, 0.2, 0.65))], out)


def training_dummy(out: str) -> None:
	"""Kukła treningowa: słoma na słupku, tarcza na piersi (-Y). Kolizja w scenie Godota."""
	straw = M.flat("Straw", (0.82, 0.66, 0.32))
	burlap = M.flat("Burlap", (0.66, 0.52, 0.36))
	rope = M.flat("Rope", (0.38, 0.27, 0.16))
	p = [box((-0.45, -0.07, 0), (0.45, 0.07, 0.1), M.wood_dark()), box((-0.07, -0.45, 0), (0.07, 0.45, 0.1), M.wood_dark()),
		cyl((0, 0, 0.9), 0.06, 1.7, M.wood(), seg=8),
		cyl((0, 0, 1.1), 0.27, 0.8, straw, seg=12, r2=0.22),
		cyl((0, 0, 1.38), 0.075, 1.3, straw, seg=8, axis="X"),
		sphere((0, 0, 1.7), 0.17, burlap, seg=12)]
	for z in (0.8, 1.12, 1.45):
		r = 0.27 - (z - 0.7) * 0.0625 + 0.012
		p.append(cyl((0, 0, z), r, 0.05, rope, seg=12))
	for x in (-0.55, 0.55):
		p.append(cyl((x, 0, 1.38), 0.085, 0.05, rope, seg=8, axis="X"))
	for r, col, y in ((0.17, "TargetRed", -0.255), (0.11, "TargetWhite", -0.265), (0.05, "TargetRed", -0.275)):
		rgb = (0.75, 0.15, 0.12) if col == "TargetRed" else (0.95, 0.92, 0.85)
		p.append(cyl((0, y, 1.12), r, 0.02, M.flat(col, rgb), seg=16, axis="Y"))
	export("training_dummy", p, [], out)


def build_all(out: str) -> None:
	desk(out)
	bench(out)
	teacher_desk(out)
	teacher_chair(out)
	bookshelf(out)
	fireplace(out)
	chalkboard(out)
	for c in ("green", "red", "purple"):
		banner(out, c)
	torch(out)
	candle(out)
	small_props(out)
	training_dummy(out)
