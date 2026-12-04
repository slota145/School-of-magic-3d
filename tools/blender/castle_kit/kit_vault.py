# Sklepienie krzyżowo-żebrowe (gotyckie) na przęsło prostokątne.
# Przęsło: x -w/2..w/2 (w poprzek sali), y 0..d (wzdłuż), wezgłowie na wysokości h.
# Powierzchnia = max(beczka poprzeczna A(x), beczka podłużna B(y)) – szwy (A=B) to żebra przekątne,
# a nad ścianami powstają ostrołukowe lunety.
import math
import bmesh
from mathutils import Vector
import kit_materials as M
from kit_common import _obj, cyl, prism, sphere, transform

SHELL: float = 0.3


class CrossVault:
	def __init__(self, w: float, d: float, h: float, zscale: float) -> None:
		self.w, self.d, self.h = w, d, h
		self.ra, self.ka = w * 0.7, zscale
		self.apex = self.A(0.0)
		self.rb = d * 0.7
		raw_b = math.sqrt(self.rb ** 2 - (self.rb - d / 2) ** 2)
		self.kb = (self.apex - h) / raw_b  # lunety sięgają tej samej wysokości co klucz

	def A(self, x: float) -> float:
		c = self.w / 2 - self.ra
		return self.h + self.ka * math.sqrt(max(self.ra ** 2 - (abs(x) - c) ** 2, 0.0))

	def B(self, y: float) -> float:
		u = abs(y - self.d / 2)
		c = self.d / 2 - self.rb
		return self.h + self.kb * math.sqrt(max(self.rb ** 2 - (u - c) ** 2, 0.0))

	def groin_x(self, y: float) -> float:
		"""|x| szwu przy danym y: A(x) = B(y)."""
		target = self.B(y)
		lo, hi = 0.0, self.w / 2
		if target >= self.A(0.0):
			return 0.0
		for _ in range(40):
			mid = (lo + hi) / 2
			if self.A(mid) > target:
				lo = mid
			else:
				hi = mid
		return (lo + hi) / 2

	def height(self, x: float, y: float) -> float:
		return max(self.A(x), self.B(y))

	def row_xs(self, y: float, nc: int = 24, ns: int = 4) -> list:
		g = self.groin_x(y)
		hw = self.w / 2
		side = [-hw + (hw - g) * i / ns for i in range(ns)]
		mid = [-g + 2 * g * i / nc for i in range(nc + 1)]
		return side + mid + [-x for x in reversed(side)]


def _shell(v: CrossVault, ny: int = 24) -> object:
	bm = bmesh.new()
	rows_in, rows_out = [], []
	for j in range(ny + 1):
		y = v.d * j / ny
		xs = v.row_xs(y)
		rows_in.append([bm.verts.new((x, y, v.height(x, y))) for x in xs])
		rows_out.append([bm.verts.new((x, y, v.height(x, y) + SHELL)) for x in xs])
	n = len(rows_in[0])
	for j in range(ny):
		for i in range(n - 1):
			a, b = rows_in[j], rows_in[j + 1]
			bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
			a, b = rows_out[j], rows_out[j + 1]
			bm.faces.new((a[i + 1], b[i + 1], b[i], a[i]))
	for j in (0, ny):  # boki przęsła (przy żebrach poprzecznych)
		for i in range(n - 1):
			bm.faces.new((rows_in[j][i], rows_in[j][i + 1], rows_out[j][i + 1], rows_out[j][i]))
	for i in (0, n - 1):  # krawędzie nad ścianami
		for j in range(ny):
			bm.faces.new((rows_in[j][i], rows_out[j][i], rows_out[j + 1][i], rows_in[j + 1][i]))
	bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
	return _obj(bm, M.vault(), True)


def _sweep(points: list, width: float, depth: float, mat) -> object:
	"""Żebro: prostokątny profil (szer. width, w dół o depth) wzdłuż krzywej 3D."""
	bm = bmesh.new()
	secs = []
	for k, p in enumerate(points):
		p = Vector(p)
		t = (Vector(points[min(k + 1, len(points) - 1)]) - Vector(points[max(k - 1, 0)])).normalized()
		side = t.cross(Vector((0, 0, 1)))
		side = side.normalized() if side.length > 1e-4 else Vector((1, 0, 0))
		up = Vector((0, 0, 1))
		secs.append([bm.verts.new(p + side * s * width / 2 + up * z) for s, z in ((-1, 0.05), (1, 0.05), (1, -depth), (-1, -depth))])
	for k in range(len(secs) - 1):
		a, b = secs[k], secs[k + 1]
		for i in range(4):
			bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
	bm.faces.new(secs[0][::-1])
	bm.faces.new(secs[-1])
	return _obj(bm, mat, False)


def _diagonals(v: CrossVault, n: int = 40) -> list:
	ribs = []
	for sx in (-1, 1):
		pts = []
		for i in range(n + 1):
			y = v.d * i / n
			x = v.groin_x(y) * (sx if y <= v.d / 2 else -sx)
			pts.append((x, y, v.B(y)))
		ribs.append(_sweep(pts, 0.22, 0.28, M.wood()))
	for sx in (-1, 1):  # żebra przyścienne (formerety) nad lunetami
		pts = [(sx * (v.w / 2 - 0.12), v.d * i / n, v.B(v.d * i / n)) for i in range(n + 1)]
		ribs.append(_sweep(pts, 0.2, 0.2, M.wood()))
	return ribs


def _lunette_walls(v: CrossVault, t: float, n: int = 24) -> list:
	"""Mur nad koroną ściany, pod łukiem lunety (wypełnia przestrzeń do sklepienia)."""
	pts = [(-(v.d * i / n), v.B(v.d * i / n) + SHELL) for i in range(n + 1)]
	walls = []
	for x0 in (v.w / 2, -v.w / 2 - t):
		walls.append(transform(prism(pts, x0, x0 + t, M.stone()), rot_z=-math.pi / 2))
	return walls


def build(w: float, d: float, h: float, zscale: float, wall_t: float) -> list:
	v = CrossVault(w, d, h, zscale)
	parts = [_shell(v)] + _diagonals(v) + _lunette_walls(v, wall_t)
	parts.append(cyl((0, d / 2, v.apex - 0.22), 0.3, 0.3, M.wood_dark(), seg=12))  # zwornik
	parts.append(sphere((0, d / 2, v.apex - 0.4), 0.12, M.gold(), seg=10))
	return parts
