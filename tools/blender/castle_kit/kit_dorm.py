# Meble dormitorium: łóżko z baldachimem, fotel, sofa, dywan, proporzec domu.
# Tkaniny mają materiał "HouseFabric"/"HouseBanner" (szare) – Godot barwi je kolorem domu (HouseTint).
# Wolnostojące: środek w (0,0), podłoga z=0, przód -Y (wezgłowie łóżka i oparcia z tyłu, +Y).
import bmesh
import kit_materials as M
import kit_props
from kit_common import box, cyl, export, fit_uv, material, sphere, transform


def fabric():
	return material("HouseFabric", tex="house_fabric.png", tile=0.7)


def linen():
	return M.flat("Linen", (0.93, 0.91, 0.86))


def _pillow(x: float, y: float, z: float) -> object:
	return sphere((x, y, z), 0.22, linen(), seg=10, scale=(1.0, 0.55, 0.32))


def bed_canopy(out: str) -> None:
	"""Łóżko z baldachimem 1.2 × 2.2 m; materac na 0.62 m, baldachim na 2.3 m."""
	w, l, top, mh = 1.2, 2.2, 2.3, 0.62
	x, y = w / 2, l / 2
	p = [box((-x + 0.05, -y + 0.05, 0.28), (x - 0.05, y - 0.05, 0.4), M.wood_dark()),  # rama
		box((-x + 0.08, -y + 0.08, 0.4), (x - 0.08, y - 0.1, mh), linen(), smooth=False),  # materac
		box((-x + 0.04, -y + 0.02, mh - 0.18), (x - 0.04, y - 0.6, mh + 0.05), fabric()),  # koc z nawisem
		box((-x + 0.06, y - 0.62, mh), (x - 0.06, y - 0.5, mh + 0.06), linen()),  # wywinięte prześcieradło
		_pillow(-0.26, y - 0.3, mh + 0.08), _pillow(0.26, y - 0.3, mh + 0.08),
		box((-x + 0.05, y - 0.1, 0.2), (x - 0.05, y - 0.02, 1.35), M.wood()),  # wezgłowie
		box((-x + 0.05, -y + 0.02, 0.2), (x - 0.05, -y + 0.1, 0.75), M.wood()),  # przy nogach
		box((-x, -y, top), (x, y, top + 0.08), M.wood_dark()),  # rama baldachimu
		box((-x + 0.06, -y + 0.06, top + 0.08), (x - 0.06, y - 0.06, top + 0.12), fabric())]  # dach
	for sx in (-1, 1):
		for sy in (-1, 1):
			px, py = sx * (x - 0.05), sy * (y - 0.05)
			p.append(box((px - 0.05, py - 0.05, 0), (px + 0.05, py + 0.05, top), M.wood_dark()))
			p.append(sphere((px, py, top + 0.14), 0.06, M.gold(), seg=8))
			# zebrana zasłona przy słupku (zwężona w środku – przewiązana)
			cx, cy = px - sx * 0.12, py - sy * 0.12
			p.append(cyl((cx, cy, 1.35), 0.16, 1.8, fabric(), seg=10, r2=0.1))
			p.append(cyl((cx, cy, 1.15), 0.075, 0.06, M.gold(), seg=10))
	for sy in (-1, 1):  # lambrekiny
		p.append(box((-x - 0.02, sy * y - 0.02, top - 0.28), (x + 0.02, sy * y + 0.02, top), fabric()))
	for sx in (-1, 1):
		p.append(box((sx * x - 0.02, -y - 0.02, top - 0.28), (sx * x + 0.02, y + 0.02, top), fabric()))
	p.append(box((-x + 0.08, y - 0.03, 0.4), (x - 0.08, y + 0.0, top - 0.1), fabric()))  # zasłona za wezgłowiem
	export("bed_canopy", p, [((-x, -y, 0), (x, y, mh + 0.05)), ((-x, y - 0.12, 0), (x, y, top))], out)


def armchair(out: str) -> None:
	"""Fotel uszak: siedzisko 0.45 m, oparcie z „uszami”."""
	w, d = 0.86, 0.8
	x, y = w / 2, d / 2
	p = [box((-x + 0.1, -y + 0.04, 0.16), (x - 0.1, y - 0.16, 0.4), fabric()),
		box((-x + 0.12, -y + 0.02, 0.4), (x - 0.12, y - 0.2, 0.5), fabric()),  # poduszka
		box((-x + 0.06, y - 0.2, 0.16), (x - 0.06, y, 1.15), fabric()),  # oparcie
		box((-x + 0.02, y - 0.24, 0.75), (-x + 0.14, y, 1.1), fabric()),  # uszy
		box((x - 0.14, y - 0.24, 0.75), (x - 0.02, y, 1.1), fabric())]
	for sx in (-1, 1):
		p.append(box((sx * x - (0.14 if sx > 0 else 0), -y, 0.16), (sx * x + (0 if sx > 0 else 0.14), y - 0.15, 0.66), fabric()))
		p.append(cyl((sx * (x - 0.07), -y + 0.02, 0.66), 0.07, 0.03, fabric(), seg=10, axis="Y"))
		for sy in (-1, 1):
			p.append(box((sx * (x - 0.08) - 0.03, sy * (y - 0.08) - 0.03, 0), (sx * (x - 0.08) + 0.03, sy * (y - 0.08) + 0.03, 0.16), M.wood_dark()))
	export("armchair", p, [((-x, -y, 0), (x, y, 1.15))], out)


def sofa(out: str) -> None:
	"""Sofa dwuosobowa 1.9 m."""
	w, d = 1.9, 0.85
	x, y = w / 2, d / 2
	p = [box((-x + 0.14, -y + 0.04, 0.16), (x - 0.14, y - 0.2, 0.4), fabric()),
		box((-x + 0.14, y - 0.22, 0.16), (x - 0.14, y, 0.95), fabric())]
	for i in (-1, 1):
		cx = i * (x - 0.14) / 2
		p.append(box((cx - (x - 0.16) / 2, -y + 0.02, 0.4), (cx + (x - 0.16) / 2, y - 0.24, 0.5), fabric()))
		p.append(box((cx - 0.4, y - 0.36, 0.5), (cx + 0.4, y - 0.2, 0.85), fabric()))
	for sx in (-1, 1):
		x0, x1 = sorted((sx * x, sx * (x - 0.16)))
		p.append(box((x0, -y, 0.16), (x1, y, 0.68), fabric()))
		for sy in (-1, 1):
			p.append(box((sx * (x - 0.1) - 0.03, sy * (y - 0.08) - 0.03, 0), (sx * (x - 0.1) + 0.03, sy * (y - 0.08) + 0.03, 0.16), M.wood_dark()))
	export("sofa", p, [((-x, -y, 0), (x, y, 0.95))], out)


def rug_square(out: str) -> None:
	"""Dywan 3 × 2.2 m (tekstura na całość)."""
	r = box((-1.5, -1.1, 0), (1.5, 1.1, 0.015), M.material_tex("CarpetRedGold", "carpet_red_gold.png"))
	fit_uv(r, 0, 1)
	export("rug_square", [r], [], out, ao="none")


def house_banner(out: str) -> None:
	kit_props.banner(out, "", material("HouseBanner", tex="house_banner.png", tile=1.0), "banner_house")


def build_all(out: str) -> None:
	bed_canopy(out)
	armchair(out)
	sofa(out)
	rug_square(out)
	house_banner(out)
