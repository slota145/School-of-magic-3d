# Tekstury dekoracji: portrety, mapa nieba, mapa, chodnik, tarcza zegara.
# Użycie: python3 tools/texture/make_decor_textures.py [katalog_wyjściowy]
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/castle"
rng = np.random.default_rng(21)
GOLD = (214, 172, 84)


def blur(a: np.ndarray, sigma: float) -> np.ndarray:
	h, w = a.shape
	fy = np.fft.fftfreq(h)[:, None]
	fx = np.fft.fftfreq(w)[None, :]
	return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))))


def noise(h: int, w: int, sigma: float) -> np.ndarray:
	n = blur(rng.standard_normal((h, w)), sigma)
	return n / (n.std() + 1e-6)


def brushed(im: Image.Image, amount: float = 0.08) -> Image.Image:
	"""Malarska faktura: szum + lekkie rozmycie."""
	a = np.asarray(im.convert("RGB")) / 255.0
	h, w, _ = a.shape
	a = a * (1 + amount * noise(h, w, 3)[..., None] + amount * 0.7 * noise(h, w, 20)[..., None])
	return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0))


def save(name: str, im: Image.Image) -> None:
	im.save(os.path.join(OUT, name))
	print("saved", name)


def portrait(name: str, bg: tuple, robe: tuple, hat: bool, beard: bool, skin=(222, 180, 150)) -> None:
	w, h = 384, 512
	im = Image.new("RGB", (w, h), bg)
	d = ImageDraw.Draw(im)
	for i in range(h):  # winieta pionowa
		c = tuple(int(v * (0.65 + 0.35 * (1 - abs(i / h - 0.4)))) for v in bg)
		d.line((0, i, w, i), fill=c)
	cx = w // 2
	d.ellipse((cx - 150, 330, cx + 150, 600), fill=robe)                      # ramiona
	d.polygon([(cx - 30, 330), (cx + 30, 330), (cx, 420)], fill=(235, 228, 210))  # kołnierz
	d.ellipse((cx - 62, 170, cx + 62, 330), fill=skin)                        # głowa
	if beard:
		d.polygon([(cx - 55, 270), (cx + 55, 270), (cx + 25, 400), (cx, 430), (cx - 25, 400)], fill=(205, 205, 200))
	if hat:
		d.polygon([(cx - 110, 200), (cx + 110, 200), (cx + 20, 20), (cx - 5, 40)], fill=tuple(int(v * 0.8) for v in robe))
		d.ellipse((cx - 115, 185, cx + 115, 215), fill=tuple(int(v * 0.7) for v in robe))
	else:
		d.ellipse((cx - 70, 150, cx + 70, 240), fill=(70, 45, 30))           # włosy
		d.rectangle((cx - 66, 195, cx + 66, 215), fill=skin)
	for ex in (-25, 25):
		d.ellipse((cx + ex - 6, 245, cx + ex + 6, 255), fill=(40, 30, 30))
	save(name, brushed(im))


def star_chart() -> None:
	w, h = 512, 640
	im = Image.new("RGB", (w, h), (24, 32, 58))
	d = ImageDraw.Draw(im)
	d.rectangle((12, 12, w - 13, h - 13), outline=GOLD, width=6)
	d.ellipse((60, 110, w - 60, h - 110), outline=GOLD, width=3)
	d.ellipse((110, 160, w - 110, h - 160), outline=(150, 130, 90), width=2)
	for a in range(0, 360, 15):
		r = np.radians(a)
		d.line((w / 2 + 196 * np.cos(r), h / 2 + 196 * np.sin(r), w / 2 + 210 * np.cos(r), h / 2 + 210 * np.sin(r)), fill=GOLD, width=2)
	for _ in range(5):  # konstelacje
		pts = [(float(rng.uniform(100, w - 100)), float(rng.uniform(150, h - 150)))]
		for _ in range(int(rng.integers(3, 6))):
			pts.append((pts[-1][0] + float(rng.uniform(-60, 60)), pts[-1][1] + float(rng.uniform(-60, 60))))
		d.line(pts, fill=(170, 170, 200), width=1)
		for p in pts:
			d.ellipse((p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4), fill=(250, 240, 200))
	for _ in range(160):
		x, y = rng.uniform(20, w - 20), rng.uniform(20, h - 20)
		d.point((x, y), fill=(220, 220, 240))
	d.ellipse((w / 2 - 24, 40, w / 2 + 24, 88), fill=GOLD)
	save("star_chart.png", brushed(im, 0.05))


def world_map() -> None:
	w, h = 640, 448
	n = noise(h, w, 28)
	parch = np.ones((h, w, 3)) * np.array([0.86, 0.77, 0.58])
	parch *= 1 + 0.06 * noise(h, w, 40)[..., None]
	land = n > 0.55
	edge = (n > 0.45) & ~land
	img = np.where(land[..., None], np.array([0.62, 0.62, 0.42]), parch)
	img = np.where(edge[..., None], img * 0.75, img)
	im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
	d = ImageDraw.Draw(im)
	d.rectangle((8, 8, w - 9, h - 9), outline=(90, 60, 35), width=5)
	cx, cy = w - 90, h - 90
	for a in range(0, 360, 45):
		r = np.radians(a)
		ln = 50 if a % 90 == 0 else 28
		d.polygon([(cx, cy), (cx + ln * np.cos(r) - 6 * np.sin(r), cy + ln * np.sin(r) + 6 * np.cos(r)), (cx + ln * np.cos(r), cy + ln * np.sin(r))], fill=(90, 60, 35))
	save("world_map.png", brushed(im, 0.05))


def rug() -> None:
	"""Chodnik: kafelkuje wzdłuż (v), wzór w poprzek (u)."""
	w, h = 256, 512
	im = Image.new("RGB", (w, h), (120, 30, 32))
	d = ImageDraw.Draw(im)
	d.rectangle((0, 0, 26, h), fill=(60, 30, 50))
	d.rectangle((w - 27, 0, w, h), fill=(60, 30, 50))
	d.rectangle((30, 0, 38, h), fill=GOLD)
	d.rectangle((w - 39, 0, w - 31, h), fill=GOLD)
	for y in range(0, h, 128):
		cx, cy = w // 2, y + 64
		d.polygon([(cx, cy - 54), (cx + 60, cy), (cx, cy + 54), (cx - 60, cy)], outline=GOLD, width=6)
		d.polygon([(cx, cy - 22), (cx + 24, cy), (cx, cy + 22), (cx - 24, cy)], fill=(200, 140, 60))
		for s in (-1, 1):
			d.ellipse((cx + s * 80 - 8, cy - 8, cx + s * 80 + 8, cy + 8), fill=(200, 140, 60))
	painted = os.path.join(OUT, "rug_runner_ornament.png")  # chodnik malowany (AI) ma pierwszeństwo
	gen = brushed(im, 0.07)  # liczone zawsze – losowość kolejnych tekstur bez zmian
	save("rug_runner.png", Image.open(painted).convert("RGB") if os.path.exists(painted) else gen)


def clock_face() -> None:
	s = 256
	im = Image.new("RGB", (s, s), (60, 38, 24))
	d = ImageDraw.Draw(im)
	d.ellipse((8, 8, s - 8, s - 8), fill=(236, 226, 200), outline=GOLD, width=8)
	c = s / 2
	for i in range(12):
		r = np.radians(i * 30)
		d.line((c + 100 * np.sin(r), c - 100 * np.cos(r), c + 86 * np.sin(r), c - 86 * np.cos(r)), fill=(40, 30, 25), width=6 if i % 3 == 0 else 3)
	d.line((c, c, c + 40, c - 50), fill=(30, 25, 20), width=7)
	d.line((c, c, c - 20, c + 85), fill=(30, 25, 20), width=4)
	d.ellipse((c - 8, c - 8, c + 8, c + 8), fill=GOLD)
	save("clock_face.png", brushed(im, 0.04))


def house_fabric() -> None:
	"""Jasna tkanina domu (szara, barwiona w Godot kolorem domu): splot + adamaszek w romby."""
	s = 512
	y, x = np.mgrid[0:s, 0:s] / s
	weave = 0.03 * np.sin(x * np.pi * 2 * 128) * np.sin(y * np.pi * 2 * 128)
	u, v = (x * 4) % 1 - 0.5, (y * 4) % 1 - 0.5
	diamond = (np.abs(u) + np.abs(v) < 0.3) & (np.abs(u) + np.abs(v) > 0.24)
	dot = u ** 2 + v ** 2 < 0.004
	a = 0.82 + weave + 0.08 * diamond + 0.1 * dot + 0.03 * noise(s, s, 12)
	im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).convert("RGB")
	save("house_fabric.png", im.filter(ImageFilter.GaussianBlur(0.6)))


def house_banner() -> None:
	"""Proporzec domu (szary – barwiony w Godot): obszycie, sierp księżyca i gwiazda."""
	w, h = 256, 512
	im = Image.new("L", (w, h), 200)
	d = ImageDraw.Draw(im)
	d.rectangle((0, 0, w, 40), fill=140)
	for e in (0, w - 22):
		d.rectangle((e, 0, e + 22, h), fill=140)
	d.ellipse((58, 150, 198, 290), fill=255)
	d.ellipse((92, 132, 222, 262), fill=200)  # wycięcie = sierp
	cx, cy, r = 150, 330, 26
	pts = [(cx + (r if i % 2 == 0 else r * 0.42) * np.sin(i * np.pi / 5), cy - (r if i % 2 == 0 else r * 0.42) * np.cos(i * np.pi / 5)) for i in range(10)]
	d.polygon(pts, fill=255)
	save("house_banner.png", brushed(im.convert("RGB"), 0.05))


os.makedirs(OUT, exist_ok=True)
portrait("portrait_a.png", (60, 50, 70), (90, 40, 110), True, True)
portrait("portrait_b.png", (45, 60, 55), (30, 80, 60), False, False, (230, 195, 165))
portrait("portrait_c.png", (70, 45, 40), (120, 35, 30), True, False, (200, 160, 130))
star_chart()
world_map()
rug()
clock_face()
house_fabric()
house_banner()
