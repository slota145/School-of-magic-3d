# Pulpit (mównica) z ogromną otwartą księgą zaklęć. Czytający stoi po stronie -Y (w Godot +Z),
# blat wznosi się w +Y. Środek podstawy w (0, 0, 0).
import math
import bmesh
import kit_materials as M
from kit_common import _obj, box, cyl, export, material, sphere, transform

TILT: float = math.radians(24)
TOP_Z: float = 1.12
BOOK_W, BOOK_D = 0.92, 0.62


def _pages(nx: int = 24, ny: int = 6) -> object:
	"""Wierzch bloku kartek: dwie wypukłe połówki z zagłębieniem w grzbiecie, UV = cała rozkładówka."""
	bm = bmesh.new()
	hw, hd = BOOK_W / 2 - 0.02, BOOK_D / 2 - 0.02
	grid = []
	for j in range(ny + 1):
		y = -hd + 2 * hd * j / ny
		row = []
		for i in range(nx + 1):
			x = -hw + 2 * hw * i / nx
			u = abs(x) / hw
			z = 0.075 + 0.035 * math.sin(math.pi * min(u * 1.2, 1.0)) ** 0.6 - 0.02 * (1 - u) ** 6
			row.append(bm.verts.new((x, y, z)))
		grid.append(row)
	for j in range(ny):
		for i in range(nx):
			bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
	o = _obj(bm, M.book_pages(), True)
	uv = o.data.uv_layers[0]
	for lp in o.data.loops:
		v = o.data.vertices[lp.vertex_index].co
		uv.data[lp.index].uv = ((v.x + hw) / (2 * hw), (v.y + hd) / (2 * hd))
	return o


def _book() -> list:
	leather = material("Leather", color=(0.42, 0.12, 0.1))
	parch = material("Parchment", color=(0.9, 0.82, 0.62))
	hw, hd = BOOK_W / 2, BOOK_D / 2
	p = [box((-hw, -hd, 0), (hw, hd, 0.02), leather),  # okładka
		box((-hw + 0.02, -hd + 0.02, 0.02), (-0.01, hd - 0.02, 0.08), parch),
		box((0.01, -hd + 0.02, 0.02), (hw - 0.02, hd - 0.02, 0.08), parch),
		_pages()]
	for sx in (-1, 1):  # złote narożniki
		for sy in (-1, 1):
			p.append(box((sx * hw - 0.05 * (sx > 0), sy * hd - 0.05 * (sy > 0), -0.004),
				(sx * hw + 0.05 * (sx < 0), sy * hd + 0.05 * (sy < 0), 0.024), M.gold()))
	for x, mat in ((-0.08, material("RibbonRed", color=(0.6, 0.08, 0.1))), (0.06, M.gold())):  # zakładki
		p.append(box((x - 0.015, -hd - 0.003, -0.25), (x + 0.015, -hd + 0.004, 0.09), mat))
	return p


def lectern(out: str) -> None:
	p = [cyl((0, 0, 0.04), 0.36, 0.08, M.wood_dark(), seg=8, smooth=False),
		cyl((0, 0, 0.11), 0.27, 0.06, M.wood(), seg=8, smooth=False),
		cyl((0, 0, 0.6), 0.075, 0.95, M.wood(), seg=10),
		sphere((0, 0, 0.38), 0.12, M.wood_dark(), seg=10, scale=(1, 1, 0.7)),
		sphere((0, 0, 0.8), 0.1, M.wood_dark(), seg=10, scale=(1, 1, 0.6)),
		cyl((0, 0, 0.6), 0.085, 0.04, M.gold(), seg=10),
		cyl((0, 0, 1.03), 0.16, 0.06, M.wood_dark(), seg=8, smooth=False)]
	for a in range(4):  # nóżki (lwie łapy w uproszczeniu)
		t = a * math.pi / 2 + math.pi / 4
		p.append(sphere((0.33 * math.cos(t), 0.33 * math.sin(t), 0.04), 0.07, M.wood_dark(), seg=8, scale=(1, 1, 0.7)))
	top = [box((-0.55, -0.38, -0.03), (0.55, 0.38, 0.0), M.wood_dark()),
		box((-0.55, -0.42, -0.03), (0.55, -0.38, 0.05), M.wood())]  # listwa, na której opiera się księga
	top += [transform(o, (0, 0.02, 0.0)) for o in _book()]
	for o in top:
		transform(o, (0, 0, TOP_Z), rot_x=TILT)
	p += top
	p.append(transform(box((-0.12, -0.08, -0.12), (0.12, 0.08, 0.0), M.wood()), (0, 0, TOP_Z), rot_x=TILT))
	export("lectern", p, [((-0.3, -0.3, 0), (0.3, 0.3, 1.0)), ((-0.55, -0.42, 0.98), (0.55, 0.38, 1.3))], out)
