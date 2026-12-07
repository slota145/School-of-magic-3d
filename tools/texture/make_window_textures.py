# Tekstury okien i pulpitu: szyby (RGBA, przezroczyste), witraż, widok za oknami, strony księgi.
# Użycie: python3 tools/texture/make_window_textures.py [katalog_wyjściowy]
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/castle"
rng = np.random.default_rng(33)


def blur(a: np.ndarray, sigma: float) -> np.ndarray:
	h, w = a.shape
	fy = np.fft.fftfreq(h)[:, None]
	fx = np.fft.fftfreq(w)[None, :]
	return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))))


def noise(h: int, w: int, sigma: float) -> np.ndarray:
	n = blur(rng.standard_normal((h, w)), sigma)
	return (n - n.mean()) / (n.std() + 1e-6)


def save(name: str, a: np.ndarray) -> None:
	mode = "RGBA" if a.shape[-1] == 4 else "RGB"
	Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), mode).save(os.path.join(OUT, name))
	print("saved", name)


def glass() -> None:
	"""Szyby w romby (ołów nieprzezroczysty, szkło półprzezroczyste – widać krajobraz)."""
	s = 256
	yy, xx = np.mgrid[0:s, 0:s] / s
	fa, fb = ((xx + yy) * 4) % 1, ((xx - yy) * 4) % 1
	d = np.maximum(np.abs(fa - 0.5), np.abs(fb - 0.5))
	ca = np.floor((xx + yy) * 4).astype(int) % 8
	cb = np.floor((xx - yy) * 4).astype(int) % 8
	h = (np.sin(ca * 12.9898 + cb * 78.233) * 43758.5453) % 1.0
	pal = np.array([[0.62, 0.76, 0.8], [0.58, 0.72, 0.7], [0.66, 0.78, 0.74], [0.7, 0.74, 0.82], [0.86, 0.7, 0.42]])
	idx = np.where(h > 0.9, 4, (h * 4.4).astype(int) % 4)
	rgb = pal[idx] * (1 + 0.05 * noise(s, s, 6)[..., None])
	lead = d > 0.47
	alpha = np.where(lead, 1.0, np.where(idx == 4, 0.45, 0.14) + 0.3 * np.clip(d - 0.35, 0, 1))  # mocniej przy ołowiu
	rgb = np.where(lead[..., None], np.array([0.1, 0.09, 0.1]), rgb)
	save("glass_lattice.png", np.dstack([rgb, alpha]))


def _voronoi_lead(w: int, h: int, n: int, width: float) -> tuple:
	"""Nieregularne kawałki szkła: (id kawałka, maska ołowiu)."""
	pts = rng.random((n, 2)) * (w, h)
	yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
	d1 = np.full((h, w), 1e9, np.float32)
	d2 = np.full((h, w), 1e9, np.float32)
	ids = np.zeros((h, w), int)
	for i, (px, py) in enumerate(pts):
		d = np.hypot(xx - px, yy - py)
		closer = d < d1
		d2 = np.where(closer, d1, np.minimum(d2, d))
		ids = np.where(closer, i, ids)
		d1 = np.where(closer, d, d1)
	return ids, (d2 - d1) < width


def stained_glass() -> None:
	"""Witraż okna sceny: mozaika, ramka, trzy medaliony (gwiazda, księżyc, oko/płomień)."""
	w, h = 400, 1000
	ids, lead = _voronoi_lead(w, h, 260, 3.0)
	pal = np.array([[0.12, 0.2, 0.55], [0.1, 0.28, 0.6], [0.16, 0.14, 0.45], [0.55, 0.1, 0.12],
		[0.1, 0.42, 0.3], [0.85, 0.62, 0.18], [0.2, 0.32, 0.62]])
	pick = (np.sin(np.arange(ids.max() + 1) * 91.7) * 43758.5) % 1
	cell = np.where(pick > 0.88, 3, np.where(pick > 0.8, 5, np.where(pick > 0.72, 4, (pick * 9).astype(int) % 3)))
	rgb = pal[cell[ids]]
	yy, xx = np.mgrid[0:h, 0:w]
	border = (xx < 28) | (xx > w - 29) | (yy > h - 29)
	band = ((yy // 40) % 2 == 0)
	rgb = np.where(border[..., None], np.where(band[..., None], [0.75, 0.15, 0.14], [0.88, 0.68, 0.22]), rgb)
	lead |= (np.abs(xx - 28) < 2) | (np.abs(xx - (w - 29)) < 2) | (np.abs(yy - (h - 29)) < 2)
	lead |= border & (np.abs((yy % 40) - 0) < 2)
	im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
	dr = ImageDraw.Draw(im)
	L = (24, 20, 26)
	for cy, motif in ((250, "star"), (540, "moon"), (820, "flame")):
		r = 120
		dr.ellipse((w / 2 - r - 10, cy - r - 10, w / 2 + r + 10, cy + r + 10), fill=(224, 176, 60), outline=L, width=6)
		dr.ellipse((w / 2 - r, cy - r, w / 2 + r, cy + r), fill=(44, 70, 150), outline=L, width=6)
		for a in range(0, 360, 45):  # promieniste ołowie medalionu
			t = np.radians(a + 22.5)
			dr.line((w / 2 + 60 * np.cos(t), cy + 60 * np.sin(t), w / 2 + r * np.cos(t), cy + r * np.sin(t)), fill=L, width=4)
		if motif == "star":
			pts = [(w / 2 + (70 if k % 2 == 0 else 30) * np.cos(np.radians(k * 36 - 90)),
				cy + (70 if k % 2 == 0 else 30) * np.sin(np.radians(k * 36 - 90))) for k in range(10)]
			dr.polygon(pts, fill=(250, 214, 96), outline=L, width=5)
		elif motif == "moon":
			dr.ellipse((w / 2 - 65, cy - 65, w / 2 + 65, cy + 65), fill=(236, 232, 200), outline=L, width=5)
			dr.ellipse((w / 2 - 30, cy - 80, w / 2 + 90, cy + 50), fill=(44, 70, 150), outline=L, width=5)
		else:
			dr.polygon([(w / 2, cy - 80), (w / 2 + 50, cy + 10), (w / 2 + 30, cy + 60), (w / 2 - 30, cy + 60), (w / 2 - 50, cy + 10)],
				fill=(232, 110, 40), outline=L, width=5)
			dr.polygon([(w / 2, cy - 30), (w / 2 + 22, cy + 25), (w / 2 - 22, cy + 25)], fill=(255, 220, 100), outline=L, width=4)
	a = np.asarray(im) / 255.0
	a = np.where(lead[..., None], np.array([0.09, 0.08, 0.1]), a)
	a = a * (1 + 0.06 * noise(h, w, 4)[..., None])
	alpha = np.where(np.all(a < 0.12, -1), 1.0, 0.88)
	save("stained_glass.png", np.dstack([a, alpha]))


def _ridge(w: int, base: float, amp: float, sigma: float) -> np.ndarray:
	n = blur(rng.standard_normal((1, w)).repeat(4, 0), sigma)[0]
	return base - amp * (n - n.min()) / (np.ptp(n) + 1e-6)


def backdrop() -> None:
	"""Widok z okien: niebo, chmury, góry, wieże zamku, dolina z lasem i jeziorem (malowane, płaskie)."""
	w, h = 2048, 1024
	hz = int(h * 0.66)  # linia horyzontu
	yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
	t = np.clip(yy / (hz / h), 0, 1)[..., None]
	sky = (1 - t) * np.array([0.42, 0.6, 0.85]) + t * np.array([0.98, 0.88, 0.68])
	sun = np.exp(-((xx - 0.5) ** 2 * 4 + (yy - 0.45) ** 2 * 10) * 18)[..., None]
	sky = sky + sun * np.array([0.5, 0.4, 0.2])
	cn = noise(h, w // 4, 10) + 0.35 * noise(h, w // 4, 3)  # chmury rozciągnięte poziomo
	cn = np.asarray(Image.fromarray(cn.astype(np.float32)).resize((w, h), Image.BICUBIC))
	cl = np.clip((cn - 1.0) * 1.4, 0, 0.9) * np.clip(1 - yy / 0.5, 0, 1)
	cl = cl * (1 - 0.25 * np.clip(cn - 1.5, 0, 1))  # ciemniejsze spody
	img = sky * (1 - cl[..., None]) + cl[..., None] * np.array([1.0, 0.95, 0.88])
	layers = [(_ridge(w, hz - 30, 260, 40), (0.6, 0.66, 0.8)), (_ridge(w, hz - 5, 150, 18), (0.48, 0.55, 0.68)),
		(_ridge(w, hz + 30, 70, 10), (0.34, 0.44, 0.42))]
	py = np.arange(h)[:, None]
	for ridge, col in layers:
		img = np.where((py > ridge[None, :])[..., None], np.array(col), img)
	im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
	dr = ImageDraw.Draw(im)
	for cx, sc in ((420, 1.0), (1600, 0.8), (1780, 0.55)):  # wieże zamku na wzgórzach
		for dx, th, tw in ((-60, 230, 46), (0, 320, 60), (70, 260, 50), (-130, 170, 40)):
			x0, top = cx + dx * sc, hz + 25 - th * sc
			c = (112, 106, 118)
			dr.rectangle((x0 - tw * sc / 2, top, x0 + tw * sc / 2, hz + 40), fill=c)
			dr.polygon([(x0 - tw * sc * 0.65, top), (x0 + tw * sc * 0.65, top), (x0, top - 90 * sc)], fill=(70, 62, 96))
			for wy in range(int(top + 30 * sc), hz, int(60 * sc)):
				dr.rectangle((x0 - 4 * sc, wy, x0 + 4 * sc, wy + 12 * sc), fill=(240, 190, 90))
		dr.rectangle((cx - 140 * sc, hz - 40 * sc, cx + 100 * sc, hz + 40), fill=(118, 112, 122))
	a = np.asarray(im) / 255.0
	lake = ((xx - 0.6) / 0.2) ** 2 + ((py - hz - 115) / 45.0) ** 2 < 1
	a = np.where(lake[..., None], np.array([0.55, 0.68, 0.8]) + 0.04 * noise(h, w, 2)[..., None], a)
	trees = _ridge(w, hz + 120, 60, 3)
	forest = (py > trees[None, :]) & ~lake
	a = np.where(forest[..., None], np.array([0.17, 0.3, 0.22]) * (1 + 0.15 * noise(h, w, 3)[..., None]), a)
	haze = np.clip(1 - np.abs(py / h - 0.66) * 6, 0, 1)[..., None] * 0.25
	a = a * (1 - haze) + np.array([0.95, 0.88, 0.75]) * haze
	fade = np.clip((py / h - 0.28) / 0.16, 0, 1)  # niebo przezroczyste – przechodzi w niebo sceny
	fade = np.repeat(fade * fade * (3 - 2 * fade), w, 1)[..., None]
	save("backdrop_view.png", np.concatenate([a, fade], -1))


def book_pages() -> None:
	"""Rozkładówka księgi: pergamin, „pismo” (bez liter), diagram kresek zaklęcia, krąg runiczny."""
	w, h = 1024, 640
	a = np.ones((h, w, 3)) * np.array([0.93, 0.85, 0.66]) * (1 + 0.05 * noise(h, w, 30)[..., None])
	xx = np.arange(w)[None, :] / w
	a *= (0.75 + 0.25 * np.clip(np.abs(xx - 0.5) * 8, 0, 1))[..., None]  # cień w grzbiecie
	im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
	dr = ImageDraw.Draw(im)
	ink, red = (60, 38, 30), (140, 40, 30)
	for page in (0, 1):
		x0 = 70 + page * 512
		for row in range(14):
			y, x = 70 + row * 36, x0
			if page == 1 and 4 <= row <= 11:
				continue
			while x < x0 + 380:
				lw = int(rng.integers(14, 60))
				pts = [(x + k * lw / 6, y + rng.normal(0, 2.2)) for k in range(7)]
				dr.line(pts, fill=ink, width=2)
				x += lw + int(rng.integers(8, 16))
		dr.rectangle((x0, 60, x0 + 36, 96), fill=red)
	cx, cy = 512 + 250, 330  # diagram: 8 kierunków i sekwencja kresek
	dr.ellipse((cx - 130, cy - 130, cx + 130, cy + 130), outline=ink, width=3)
	dr.ellipse((cx - 110, cy - 110, cx + 110, cy + 110), outline=ink, width=2)
	for k in range(8):
		t = np.radians(k * 45)
		dr.line((cx, cy, cx + 100 * np.cos(t), cy + 100 * np.sin(t)), fill=ink, width=2)
		dr.ellipse((cx + 120 * np.cos(t) - 6, cy + 120 * np.sin(t) - 6, cx + 120 * np.cos(t) + 6, cy + 120 * np.sin(t) + 6), fill=red)
	seq = [(cx - 75, cy + 30), (cx - 25, cy - 40), (cx + 25, cy + 30), (cx + 75, cy - 40)]  # zygzak kresek
	dr.line(seq, fill=red, width=5)
	dr.ellipse((cx - 85, cy + 20, cx - 65, cy + 40), fill=red)
	dr.polygon([(cx + 75, cy - 40), (cx + 52, cy - 32), (cx + 66, cy - 18)], fill=red)  # grot strzałki
	save("book_pages.png", np.asarray(im.filter(ImageFilter.GaussianBlur(0.7))) / 255.0)


os.makedirs(OUT, exist_ok=True)
glass()
stained_glass()
backdrop()
book_pages()
