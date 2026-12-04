# Tekstury widoku na dziedziniec (malowane światło, materiały unshaded):
# fasada skrzydła (1 przęsło 4×14 m), dachówka (2×2 m), bruk (4×4 m), korona drzewa.
# Użycie: python3 tools/texture/make_courtyard_textures.py [katalog_wyjściowy]
import os
import sys
import numpy as np
from PIL import Image, ImageDraw

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/castle"
PX = 64  # pikseli na metr (fasada)
rng = np.random.default_rng(57)


def blur(a: np.ndarray, sigma: float) -> np.ndarray:
	h, w = a.shape
	fy = np.fft.fftfreq(h)[:, None]
	fx = np.fft.fftfreq(w)[None, :]
	return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))))


def noise(h: int, w: int, sigma: float) -> np.ndarray:
	n = blur(rng.standard_normal((h, w)), sigma)
	return n / (n.std() + 1e-6)


def save(name: str, a: np.ndarray) -> None:
	mode = "RGBA" if a.shape[-1] == 4 else "RGB"
	Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), mode).save(os.path.join(OUT, name))
	print("saved", name)


def blocks(w: int, h: int, bw: int, bh: int, base: tuple, var: float) -> np.ndarray:
	"""Mur z ciosów: przesunięte rzędy, losowy odcień każdego bloku, ciemne spoiny."""
	yy, xx = np.mgrid[0:h, 0:w]
	row = yy // bh
	col = (xx + (row % 2) * bw // 2) // bw
	tone = (np.sin(row * 12.99 + col * 78.23) * 43758.5) % 1.0
	rgb = np.array(base) * (1 + var * (tone[..., None] - 0.5)) * (1 + 0.05 * noise(h, w, 2)[..., None])
	joint = ((yy % bh) < 2) | (((xx + (row % 2) * bw // 2) % bw) < 2)
	return np.where(joint[..., None], np.array(base) * 0.55, rgb)


def facade() -> None:
	"""Przęsło skrzydła od dziedzińca: krużganek na parterze, okno piętra, gzymsy. Góra = y 7 m."""
	w, h = 4 * PX, 14 * PX
	a = blocks(w, h, 40, 20, (0.78, 0.68, 0.54), 0.22)
	im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
	dr = ImageDraw.Draw(im)
	cx = w // 2

	def y(m: float) -> int:  # metry od podłogi piętra (0) -> piksel; góra tekstury = +7 m
		return int((7.0 - m) * PX)

	# arkada krużganka na parterze (-7..-2 m), ciemne wnętrze
	aw = int(1.5 * PX)
	dr.rectangle((cx - aw, y(-3.2), cx + aw, h), fill=(48, 38, 40))
	dr.ellipse((cx - aw, y(-1.7), cx + aw, y(-4.7)), fill=(48, 38, 40))
	dr.rectangle((cx - aw - 10, h - int(0.5 * PX), cx + aw + 10, h), fill=(150, 132, 108))  # cokół
	# gzyms między kondygnacjami i pod dachem
	for m0, m1 in ((-0.6, 0.0), (6.4, 7.0)):
		dr.rectangle((0, y(m1), w, y(m0)), fill=(170, 150, 120))
		dr.line((0, y(m0), w, y(m0)), fill=(90, 74, 64), width=4)
	# okno piętra: parapet 1.15 m, łuk do 6.2 m
	ow = int(0.8 * PX)
	glass = (86, 104, 128)
	dr.rectangle((cx - ow - 8, y(5.4), cx + ow + 8, y(1.0)), fill=(150, 130, 104))
	dr.ellipse((cx - ow - 8, y(6.3), cx + ow + 8, y(4.6)), fill=(150, 130, 104))
	mask = Image.new("L", (w, h), 0)
	md = ImageDraw.Draw(mask)
	md.rectangle((cx - ow, y(5.4), cx + ow, y(1.15)), fill=255)
	md.ellipse((cx - ow, y(6.2), cx + ow, y(4.6)), fill=255)
	pane = Image.new("RGB", (w, h), glass)
	pd = ImageDraw.Draw(pane)
	for k in range(-30, 30):  # ołowiane romby
		x0 = k * 22
		pd.line((x0, 0, x0 + h, h), fill=(50, 52, 62), width=2)
		pd.line((x0 + h, 0, x0, h), fill=(50, 52, 62), width=2)
	im.paste(pane, (0, 0), mask)
	dr.rectangle((cx - ow - 8, y(1.15), cx + ow + 8, y(0.95)), fill=(180, 160, 130))  # parapet
	a = np.asarray(im) / 255.0
	yy = np.arange(h)[:, None, None] / h
	a = a * (0.78 + 0.22 * np.clip(yy * 3, 0, 1)) * (1 - 0.3 * np.clip(yy - 0.85, 0, 1) / 0.15)  # zacieki, AO u dołu
	save("courtyard_facade.png", a)


def roof() -> None:
	"""Łupkowa dachówka w łuski, 2×2 m."""
	s = 256
	yy, xx = np.mgrid[0:s, 0:s]
	rh, rw = 32, 32
	row = yy // rh
	lx = (xx + (row % 2) * rw // 2) % rw - rw / 2
	ly = yy % rh
	edge = ly > rh - 3 - 6 * (1 - (2 * lx / rw) ** 2) ** 0.5
	tone = (np.sin(row * 7.1 + ((xx + (row % 2) * rw // 2) // rw) * 31.7) * 9631.3) % 1
	base = np.array([0.36, 0.38, 0.48]) * (0.85 + 0.3 * tone[..., None]) * (0.8 + 0.2 * (ly / rh)[..., None])
	a = np.where(edge[..., None], np.array([0.16, 0.16, 0.22]), base) * (1 + 0.06 * noise(s, s, 2)[..., None])
	save("courtyard_roof.png", a)


def cobbles() -> None:
	"""Bruk z kamieni polnych, 4×4 m (512 px), z kępkami mchu w szczelinach."""
	s = 512
	n = 380
	pts = rng.random((n, 2)) * s
	yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
	d1 = np.full((s, s), 1e9, np.float32)
	d2 = np.full((s, s), 1e9, np.float32)
	ids = np.zeros((s, s), int)
	for i, (px, py) in enumerate(pts):
		for ox in (-s, 0, s):  # zawijanie – kafel bez szwów
			for oy in (-s, 0, s):
				d = np.hypot(xx - px - ox, yy - py - oy)
				closer = d < d1
				d2 = np.where(closer, d1, np.minimum(d2, d))
				ids = np.where(closer, i, ids)
				d1 = np.where(closer, d, d1)
	gap = (d2 - d1) < 2.2
	tone = (np.sin(ids * 17.3) * 9631.7) % 1
	stone = np.array([0.74, 0.63, 0.5]) * (0.8 + 0.35 * tone[..., None])
	stone = stone * (1 - 0.25 * np.clip(1 - (d2 - d1) / 14, 0, 1))[..., None]  # zaokrąglone brzegi
	moss = noise(s, s, 12) > 1.1
	gap_col = np.where(moss[..., None], np.array([0.3, 0.4, 0.2]), np.array([0.28, 0.24, 0.22]))
	save("courtyard_cobbles.png", np.where(gap[..., None], gap_col, stone))


def foliage() -> None:
	"""Korona drzewa: plamy liści (kafel 512)."""
	s = 512
	n1 = noise(s, s, 6) + 0.5 * noise(s, s, 2)
	t = np.clip((n1 + 1.5) / 3, 0, 1)[..., None]
	a = (1 - t) * np.array([0.16, 0.3, 0.14]) + t * np.array([0.45, 0.62, 0.26])
	save("courtyard_foliage.png", a)


os.makedirs(OUT, exist_ok=True)
facade()
roof()
cobbles()
foliage()
