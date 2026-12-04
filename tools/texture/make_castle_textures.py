# Generuje bezszwowe (kafelkowalne) tekstury zamku w stylu malowanym.
# Użycie: python3 tools/texture/make_castle_textures.py [katalog_wyjściowy]
import sys
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/castle"
rng = np.random.default_rng(7)


def blur(a: np.ndarray, sigma: float) -> np.ndarray:
	"""Rozmycie gaussowskie przez FFT – okresowe, więc wynik jest kafelkowalny."""
	h, w = a.shape
	fy = np.fft.fftfreq(h)[:, None]
	fx = np.fft.fftfreq(w)[None, :]
	g = np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))
	return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


def noise(size: int, sigma: float) -> np.ndarray:
	n = blur(rng.standard_normal((size, size)), sigma)
	return (n - n.mean()) / (n.std() + 1e-6)


def save(name: str, rgb: np.ndarray) -> None:
	img = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
	img.save(os.path.join(OUT, name))
	print("saved", name)


def blocks(size: int, rows: list, widths: tuple, mortar: int, base, var: float, edge: float) -> np.ndarray:
	"""Mur/posadzka z bloków. rows: wysokości rzędów (px, suma = size)."""
	img = np.zeros((size, size, 3))
	mask = np.zeros((size, size))  # 1 = kamień
	y = 0
	for rh in rows:
		x0 = int(rng.integers(0, size))
		x = 0
		while x < size:
			bw = int(rng.integers(*widths))
			if size - x - bw < widths[0]:
				bw = size - x
			tint = np.array(base) * (1 + rng.normal(0, var)) + rng.normal(0, var * 0.08, 3)
			ys = np.arange(y + mortar, y + rh - mortar)
			xs = (np.arange(x + mortar, x + bw - mortar) + x0) % size
			if len(ys) and len(xs):
				yy = np.linspace(0, 1, len(ys))[:, None]
				xx = np.linspace(0, 1, len(xs))[None, :]
				# jaśniejsza krawędź górna-lewa, ciemniejsza dolna-prawa (malowany bevel)
				shade = 1 + edge * (np.clip(0.12 - yy, 0, 1) / 0.12 * 0.8 - np.clip(yy - 0.85, 0, 1) / 0.15
					- np.clip(xx - 0.9, 0, 1) / 0.1 * 0.6 + np.clip(0.06 - xx, 0, 1) / 0.06 * 0.4)
				img[np.ix_(ys, xs)] = tint[None, None, :] * shade[..., None]
				mask[np.ix_(ys, xs)] = 1
			x += bw
		y += rh
	return img, mask


def stone_wall() -> None:
	s = 1024
	img, mask = blocks(s, [171, 170, 171, 171, 170, 171], (150, 300), 5, (0.66, 0.6, 0.52), 0.08, 0.35)
	mortar = np.array([0.36, 0.33, 0.29])
	img = np.where(mask[..., None] > 0, img, mortar)
	img *= 1 + 0.06 * noise(s, 3)[..., None] + 0.08 * noise(s, 40)[..., None]
	save("stone_wall.png", img)


def flagstone() -> None:
	s = 1024
	heights = [190, 230, 200, 214, 190]
	img, mask = blocks(s, heights, (180, 330), 6, (0.6, 0.57, 0.52), 0.07, 0.25)
	img = np.where(mask[..., None] > 0, img, np.array([0.3, 0.28, 0.25]))
	img *= 1 + 0.05 * noise(s, 2)[..., None] + 0.1 * noise(s, 60)[..., None]
	save("flagstone.png", img)


def grain(s: int, along_x: bool, scale: float) -> np.ndarray:
	n = noise(s, 1.5)
	streak = rng.standard_normal((s, s))
	# rozciągnięte smugi: mocne rozmycie w jednej osi
	h = np.fft.fftfreq(s)[:, None]
	w = np.fft.fftfreq(s)[None, :]
	sx, sy = (60, 1.2) if along_x else (1.2, 60)
	g = np.exp(-2 * np.pi ** 2 * ((sx * w) ** 2 + (sy * h) ** 2))
	st = np.real(np.fft.ifft2(np.fft.fft2(streak) * g))
	st = st / (st.std() + 1e-6)
	return np.sin(st * scale) * 0.5 + 0.12 * n


def wood_planks() -> None:
	s = 1024
	base = np.array([0.56, 0.37, 0.21])
	img = np.zeros((s, s, 3))
	g = grain(s, True, 2.5)
	pw = 64  # 0.25 m przy 4 m na kafelek
	for r in range(s // pw):
		tint = base * (1 + rng.normal(0, 0.09))
		seam = int(rng.integers(0, s))
		img[r * pw:(r + 1) * pw] = tint
		img[r * pw:r * pw + 3] *= 0.45
		img[r * pw + 3:r * pw + 6] *= 1.12
		for sx in (seam, (seam + s // 2 + int(rng.integers(-100, 100))) % s):
			img[r * pw:(r + 1) * pw, sx:sx + 3] *= 0.5
	img *= (1 + 0.13 * g)[..., None]
	save("wood_planks.png", img)


def wood() -> None:
	s = 512
	img = np.ones((s, s, 3)) * np.array([0.46, 0.29, 0.16])
	img *= (1 + 0.16 * grain(s, True, 3.0) + 0.05 * noise(s, 30))[..., None]
	save("wood.png", img)


def glass() -> None:
	"""Witraż ołowiany: romby w lekko różnych odcieniach (blady błękit/zieleń, kilka bursztynowych)."""
	s = 256
	yy, xx = np.mgrid[0:s, 0:s] / s
	d = np.maximum(np.abs(((xx + yy) * 4) % 1 - 0.5), np.abs(((xx - yy) * 4) % 1 - 0.5))
	lead = d > 0.46
	ca = np.floor((xx + yy) * 4).astype(int) % 8
	cb = np.floor((xx - yy) * 4).astype(int) % 8
	h = (np.sin(ca * 12.9898 + cb * 78.233) * 43758.5453) % 1.0
	palette = np.array([[0.62, 0.76, 0.8], [0.58, 0.72, 0.7], [0.66, 0.78, 0.74], [0.7, 0.74, 0.82], [0.86, 0.7, 0.42]])
	idx = np.where(h > 0.9, 4, (h * 4.4).astype(int) % 4)
	base = palette[idx] * (1 + 0.06 * noise(s, 6)[..., None])
	base *= (0.85 + 0.3 * (1 - np.abs(((xx + yy) * 4) % 1 - 0.5) * 2))[..., None] ** 0.3  # jaśniej w środku rombu
	img = np.where(lead[..., None], np.array([0.1, 0.09, 0.1]), base)
	save("glass_lattice.png", img)


def chalkboard() -> None:
	w, h = 1024, 512
	slate = np.ones((h, w, 3)) * np.array([0.14, 0.2, 0.17])
	cloud = blur(rng.standard_normal((h, w)), 25)
	slate *= 1 + 0.12 * (cloud / cloud.std())[..., None]
	im = Image.fromarray((np.clip(slate, 0, 1) * 255).astype(np.uint8))
	d = ImageDraw.Draw(im)
	c = (215, 222, 210)
	d.ellipse((620, 70, 860, 310), outline=c, width=4)
	d.ellipse((690, 140, 790, 240), outline=c, width=3)
	for a in range(0, 360, 30):
		r = np.radians(a)
		d.line((740 + 100 * np.cos(r), 190 + 100 * np.sin(r), 740 + 120 * np.cos(r), 190 + 120 * np.sin(r)), fill=c, width=3)
	d.polygon([(120, 420), (300, 120), (450, 420)], outline=c, width=4)
	# gesty zaklęć: łamane ze strzałkami
	for pts in ([(80, 80), (200, 150), (320, 60)], [(480, 380), (560, 260), (600, 400), (700, 330)], [(860, 420), (960, 360), (900, 300)]):
		d.line(pts, fill=c, width=4)
		(x0, y0), (x1, y1) = pts[-2], pts[-1]
		a = np.arctan2(y1 - y0, x1 - x0)
		for s in (2.6, -2.6):
			d.line((x1, y1, x1 + 22 * np.cos(a + s), y1 + 22 * np.sin(a + s)), fill=c, width=4)
	for i in range(6):
		y = 200 + i * 30
		d.line((360, y, 360 + int(rng.integers(60, 180)), y), fill=(180, 188, 178), width=3)
	im = im.filter(ImageFilter.GaussianBlur(0.8))
	im.save(os.path.join(OUT, "chalkboard.png"))
	print("saved chalkboard.png")


def banner(name: str, col: tuple, emblem: str) -> None:
	w, h = 256, 512
	im = Image.new("RGB", (w, h), tuple(int(c * 255) for c in col))
	d = ImageDraw.Draw(im)
	gold = (214, 172, 84)
	d.rectangle((10, 10, w - 11, h - 11), outline=gold, width=8)
	cx, cy = w // 2, 230
	d.polygon([(cx - 70, cy - 80), (cx + 70, cy - 80), (cx + 70, cy + 10), (cx, cy + 95), (cx - 70, cy + 10)], outline=gold, width=7)
	if emblem == "star":
		pts = [(cx + (50 if i % 2 == 0 else 20) * np.sin(i * np.pi / 5), cy - 5 - (50 if i % 2 == 0 else 20) * np.cos(i * np.pi / 5)) for i in range(10)]
		d.polygon(pts, fill=gold)
	elif emblem == "moon":
		d.ellipse((cx - 45, cy - 55, cx + 45, cy + 35), fill=gold)
		d.ellipse((cx - 25, cy - 65, cx + 55, cy + 15), fill=tuple(int(c * 255) for c in col))
	else:
		d.polygon([(cx, cy - 60), (cx + 40, cy), (cx, cy + 50), (cx - 40, cy)], fill=gold)
	arr = np.asarray(im) / 255.0
	arr = arr * (1 + 0.07 * np.sin(np.linspace(0, 18 * np.pi, w))[None, :, None])
	save(name, arr)


def vault_brick() -> None:
	"""Drobniejsza, ciemniejsza cegła/kamień sklepienia (2 m na kafelek)."""
	s = 1024
	img, mask = blocks(s, [64] * 16, (90, 170), 4, (0.5, 0.45, 0.4), 0.09, 0.3)
	img = np.where(mask[..., None] > 0, img, np.array([0.26, 0.23, 0.21]))
	img *= 1 + 0.05 * noise(s, 2)[..., None] + 0.1 * noise(s, 50)[..., None]
	save("vault_brick.png", img)


def macro_noise() -> None:
	"""Szum wielkoskalowy do shadera: R jasność, G odcień, B brud (kafelkowalny)."""
	s = 512
	ch = []
	for sig in ((14, 40), (30, 70), (5, 22)):
		n = 0.6 * noise(s, sig[1]) + 0.4 * noise(s, sig[0])
		n = (n - n.min()) / (n.max() - n.min())
		ch.append(n)
	save("macro_noise.png", np.stack(ch, -1))


def stain(name: str, rgb: tuple, streak: bool) -> None:
	"""Plama z kanałem alfa: sadza (smuga w górę) albo zaciek wilgoci (w dół)."""
	w, h = 256, 512
	yy, xx = np.mgrid[0:h, 0:w]
	u = (xx / w - 0.5) * 2
	v = yy / h
	n = blur(rng.standard_normal((h, w)), 8)
	n = n / n.std()
	if streak:  # sadza: najgęstsza na dole, rozszerza się w górę
		a = np.clip(1 - np.abs(u) / (0.25 + 0.6 * (1 - v)), 0, 1) * np.clip(v * 1.4, 0, 1) ** 1.5
	else:  # zaciek: od góry w dół, poszarpane smugi
		cols = blur(rng.standard_normal((1, w)).repeat(h, 0), 6)
		a = np.clip(1 - np.abs(u) * 1.1, 0, 1) * np.clip(1 - v * (1.1 + 0.6 * np.tanh(cols * 3)), 0, 1)
	a = np.clip(a * (0.85 + 0.15 * n), 0, 1) ** 1.2
	img = np.dstack([np.ones((h, w, 3)) * np.array(rgb), a])
	Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))
	print("saved", name)


def stone_plain() -> None:
	"""Powierzchnia pojedynczego kamienia bez spoin (1 m na kafelek)."""
	s = 512
	img = np.ones((s, s, 3)) * np.array([0.62, 0.57, 0.5])
	img *= 1 + (0.07 * noise(s, 2) + 0.1 * noise(s, 18) + 0.06 * noise(s, 60))[..., None]
	save("stone_plain.png", img)


os.makedirs(OUT, exist_ok=True)
stone_wall()
flagstone()
wood_planks()
wood()
glass()
chalkboard()
banner("banner_green.png", (0.16, 0.33, 0.25), "star")
banner("banner_red.png", (0.5, 0.14, 0.12), "moon")
banner("banner_purple.png", (0.32, 0.17, 0.42), "diamond")
vault_brick()
macro_noise()
stain("soot.png", (0.05, 0.04, 0.035), True)
stain("damp.png", (0.22, 0.24, 0.2), False)
stone_plain()
