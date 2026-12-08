# Mankiet rękawu siatki AI przy wymianie dłoni (używa swap_hands.py).
# CuffProfile: przekrój rękawu wokół osi przedramienia (kierunki x plasterki 1 cm) -> zewnętrzna
# powłoka rękawu i jej koniec (brzeg) w każdym kierunku. Dzwon rękawu zwisa, więc brzeg jest skośny:
# cięcie dłoni AI omija powłokę aż do brzegu (bez dziur w mankiecie).
# cap(), lining(): ciemna zaślepka w głębi i podszewka od środka (Godot nie rysuje tyłu ścianek).
import math
import bpy
import bmesh
from mathutils import Vector

BINS = 12
SLICE = 0.01
SHELL_FRAC = 0.8  # powłoka: promień >= 0.8 największego promienia w danym kierunku i plasterku
RIM_FRAC = 0.85  # rękaw trwa, dopóki największy promień >= 0.85 promienia rękawu przed nadgarstkiem
SHELL_FLARE = 1.1  # za nadgarstkiem powłoka najwyżej tyle x promień rękawu: szersze to płaska dłoń AI (płaty)
R_OUT_MAX = 1.5  # promień rękawu w danym kierunku najwyżej tyle x mediana kierunków
RIM_MAX = 2  # najdalszy plasterek rękawu (cm za nadgarstkiem): dalej TripoSG lepi pod dłonią "język" w kolorze skóry
CAP_DEPTH = 0.015  # zaślepka: tyle w głąb od najkrótszej strony brzegu
CAP_INSET = 0.92
LINING_OFFSET = 0.001  # podszewka: tyle do środka od powłoki
DARK = (0.06, 0.065, 0.09, 1.0)


class CuffProfile:
	def __init__(self, verts, wrist: Vector, d: Vector, length: float, x_min: float) -> None:
		self.wrist, self.d = wrist, d
		self.u = d.orthogonal().normalized()
		self.w = d.cross(self.u)
		self.sgn = 1.0 if wrist.x > 0 else -1.0
		self.x_min, self.reach = x_min, 1.2 * length
		self.maxr: dict = {}
		for v in verts:
			loc = self.local(v.co)
			if loc and -0.08 <= loc[0] < 0.6 * length:
				key = (loc[2], loc[3])
				self.maxr[key] = max(self.maxr.get(key, 0.0), loc[1])
		self.rim = {}  # kierunek -> ostatni plasterek rękawu
		self.r_out = {}  # kierunek -> promień rękawu przed nadgarstkiem
		for b in range(BINS):
			ref = sorted(self.maxr.get((b, s), 0.0) for s in range(-4, 0))
			self.r_out[b] = ref[len(ref) // 2] if ref[-1] > 0.0 else 0.0
		radii = sorted(r for r in self.r_out.values() if r > 0.0)
		for b in range(BINS):  # fartuch/peleryna tuż obok gołej ręki nie zawyża promienia rękawu
			if radii:
				self.r_out[b] = min(self.r_out[b], R_OUT_MAX * radii[len(radii) // 2])
		for b in range(BINS):
			r_out = self.r_out[b]
			s = -1
			while r_out > 0.0 and s < RIM_MAX and max(self._mr(b, s + 1), self._mr(b, s + 2)) >= RIM_FRAC * r_out:
				s += 1 if self._mr(b, s + 1) >= RIM_FRAC * r_out else 2  # jedna pusta warstwa dozwolona
			self.rim[b] = min(s, RIM_MAX)
		self.t_rim_min = (min(self.rim.values()) + 1) * SLICE

	def _mr(self, b: int, s: int) -> float:
		return self.maxr.get((b, s), 0.0)

	def local(self, co: Vector):
		# (t wzdłuż osi, odległość od osi, kierunek, plasterek) albo None poza rękawem
		if co.x * self.sgn < self.x_min:
			return None
		rel = co - self.wrist
		t = rel.dot(self.d)
		rv = rel - self.d * t
		r = rv.length
		if r > self.reach:
			return None
		ang = (math.atan2(rv.dot(self.w), rv.dot(self.u)) / math.tau) % 1.0
		return t, r, int(ang * BINS) % BINS, math.floor(t / SLICE)

	def shell(self, co: Vector) -> bool:
		loc = self.local(co)
		if loc is None:
			return False
		t, r, b, s = loc
		if s > self.rim[b] or s < -8:
			return False
		if s >= 0 and r > SHELL_FLARE * self.r_out[b]:
			return False
		return r >= SHELL_FRAC * self._mr(b, s)

	def t_cap(self) -> float:
		return self.t_rim_min - CAP_DEPTH


def _dark_material(name: str = "CuffShadow") -> bpy.types.Material:
	mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
	mat.diffuse_color = DARK
	mat.use_nodes = True
	mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = DARK
	return mat


def _finish(me, side: str, name: str, own_weights: bool = True) -> bpy.types.Object:
	if not me.uv_layers:
		me.uv_layers.new()
	if own_weights:  # cała zaślepka za przedramieniem
		for at in [at for at in me.attributes if at.name.startswith("_w_")]:
			me.attributes.remove(at)
		attr = me.attributes.new("_w_%sLowerArm" % side, "FLOAT", "POINT")
		for a in attr.data:
			a.value = 1.0
	else:  # podszewka: wierzchołki bez gotowych wag (poza rękawem z _arm_weights) też za przedramieniem
		ws = [at for at in me.attributes if at.name.startswith("_w_")]
		lower = me.attributes.get("_w_%sLowerArm" % side) or me.attributes.new("_w_%sLowerArm" % side, "FLOAT", "POINT")
		for i in range(len(me.vertices)):
			if sum(at.data[i].value for at in ws) <= 0.0:
				lower.data[i].value = 1.0
	me.materials.clear()
	me.materials.append(_dark_material("CuffCap" if own_weights else "CuffShadow"))  # zaślepka: tylko przedramię
	ob = bpy.data.objects.new(name + side, me)
	bpy.context.scene.collection.objects.link(ob)
	return ob


def cap(prof: CuffProfile, obj, side: str) -> bpy.types.Object:
	# ciemny dysk w kształcie przekroju powłoki, na głębokości najkrótszej strony brzegu
	t_cap = prof.t_cap()
	n = 24
	bins: list = [[] for _i in range(n)]
	for v in obj.data.vertices:
		loc = prof.local(v.co)
		if loc and abs(loc[0] - t_cap) < 0.012 and prof.shell(v.co):
			rel = v.co - prof.wrist
			rv = rel - prof.d * rel.dot(prof.d)
			ang = (math.atan2(rv.dot(prof.w), rv.dot(prof.u)) / math.tau) % 1.0
			bins[int(ang * n) % n].append(loc[1])
	rad = [min(b) * CAP_INSET if b else None for b in bins]
	known = sorted(r for r in rad if r)
	rad = [min(r, R_OUT_MAX * known[len(known) // 2]) if r else None for r in rad]  # bez wchodzenia w fartuch
	safe = min(r for r in rad if r)
	rad = [r if r else safe for r in rad]  # puste kierunki: najmniejszy promień (nie wystaje)
	c = prof.wrist + prof.d * t_cap
	verts = [c] + [c + (prof.u * math.cos(a) + prof.w * math.sin(a)) * rad[i]
		for i, a in enumerate(math.tau * (i + 0.5) / n for i in range(n))]
	me = bpy.data.meshes.new("CuffCap")
	me.from_pydata(verts, [], [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)])
	for p in me.polygons:  # przód dysku w stronę dłoni
		if p.normal.dot(prof.d) < 0.0:
			p.flip()
	print("CAP %s t=%.3f promień %.3f-%.3f" % (side, t_cap, min(rad), max(rad)))
	return _finish(me, side, "CuffCap")


def lining(prof: CuffProfile, obj, side: str) -> bpy.types.Object:
	# odwrócona kopia tego, co zostało z rękawu od zaślepki do brzegu (widoczna tylko od środka),
	# z wagami oryginału, żeby w ruchu nie rozjeżdżała się z rękawem
	bm = bmesh.new()
	bm.from_mesh(obj.data)
	t0 = prof.t_cap() - 0.005
	t1 = (max(prof.rim.values()) + 1) * SLICE
	keep = set()
	for f in bm.faces:
		locs = [prof.local(v.co) for v in f.verts]
		# tylko rękaw: wszystkie wierzchołki nie dalej od osi niż rękaw (peleryna obok dłoni bez podszewki)
		sleeve = all(loc and loc[1] <= SHELL_FLARE * prof.r_out[loc[2]] for loc in locs)
		if sleeve and any(t0 <= loc[0] <= t1 for loc in locs):
			keep.add(f)
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if f not in keep], context="FACES")
	bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
	for v in bm.verts:
		rel = v.co - prof.wrist
		rv = rel - prof.d * rel.dot(prof.d)
		v.co -= rv.normalized() * LINING_OFFSET
	bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
	me = bpy.data.meshes.new("CuffLining")
	bm.to_mesh(me)
	bm.free()
	print("LINING %s %d ścianek" % (side, len(me.polygons)))
	return _finish(me, side, "CuffLining", own_weights=False)
