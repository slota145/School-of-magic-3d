"""Czyści teksturę postaci z AI (Hunyuan + rzut referencji) pod cel shading.

1. Filtr bilateralny (kilka przejść): zmywa drobny szum i plamy, zostawia krawędzie wzorów.
2. Mean shift: spłaszcza kolory w jednolite plamy (jak malowane farbą).
3. Wygładzenie koloru (a, b w LAB): znika tęczowy połysk wmalowany przez Hunyuana.
4. Wyrównanie jasności na dużą skalę (brudne zacieki, ciemne łaty, wmalowane odblaski): jasność
   częściowo ściągnięta do jej mocnego rozmycia (ostre kontury zostają).
Potem: blender -b -P tools/blender/replace_texture.py -- model.glb <nazwa>_basecolor out.png
Użycie: python3 tools/images/clean_character_texture.py in.png out.png [--passes 3] [--flatten 0.4] [--shift 8 20]
"""
import argparse

import cv2
import numpy as np

SIDE_FRONT = (0.35, 0.7)  # |normalna przód| od - do: poniżej pełna "boczność" (mocne czyszczenie)
OUTLIER = (14.0, 28.0)  # odległość (LAB) od najbliższego koloru referencji: od - do pełnego przyciągnięcia


def clean(img: np.ndarray, passes: int, flatten: float, shift: tuple) -> np.ndarray:
	out = img
	for _i in range(passes):
		out = cv2.bilateralFilter(out, 9, 28, 6)
	out = cv2.pyrMeanShiftFiltering(out, shift[0], shift[1])
	lab = cv2.cvtColor(out, cv2.COLOR_BGR2LAB).astype(np.float32)
	l_ch = lab[:, :, 0]
	# tęczowe przebarwienia (wmalowane odblaski): wygładzony kolor przy zachowanych granicach jasności
	for c in (1, 2):
		lab[:, :, c] = cv2.ximgproc.jointBilateralFilter(l_ch, lab[:, :, c], 15, 18, 10) \
			if hasattr(cv2, "ximgproc") else cv2.bilateralFilter(lab[:, :, c], 15, 12, 10)
	if flatten > 0.0:
		big = cv2.GaussianBlur(l_ch, (0, 0), 24)
		dev = big - l_ch
		# ciemne zacieki rozjaśnione, wmalowane odblaski przygaszone; ostre kontury (duże różnice) zostają
		lab[:, :, 0] = np.clip(l_ch + dev * flatten * (np.abs(dev) < 40), 0, 255)
	out = cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)
	return out


def ref_palette(paths: list, k: int) -> np.ndarray:
	"""Kolory czystego rysunku (referencje na białym tle) -> k środków w LAB."""
	px = []
	for path in paths:
		lab = cv2.cvtColor(cv2.imread(path, cv2.IMREAD_COLOR), cv2.COLOR_BGR2LAB).reshape(-1, 3).astype(np.float32)
		chroma = np.abs(lab[:, 1:] - 128.0).sum(1)
		px.append(lab[(lab[:, 0] < 235) | (chroma > 12)])
	px = np.concatenate(px)
	px = px[np.random.default_rng(0).choice(len(px), min(len(px), 200000), replace=False)]
	crit = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 40, 0.3)
	return cv2.kmeans(px, k, None, crit, 3, cv2.KMEANS_PP_CENTERS)[2]


def snap_to_palette(img: np.ndarray, centers: np.ndarray, sigma: float, strength: float, l_weight: float) -> np.ndarray:
	"""Miękkie przyciąganie do kolorów referencji: plamy jasności w obrębie materiału znikają,
	wzory w innych kolorach zostają (jasność liczy się w odległości słabiej niż barwa)."""
	lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
	out = np.empty_like(lab)
	far = np.empty(lab.shape[:2], np.float32)
	wl = np.array([l_weight, 1.0, 1.0], np.float32)
	for y in range(0, lab.shape[0], 256):
		blk = lab[y:y + 256]
		d2 = np.stack([(((blk - c) * wl) ** 2).sum(2) for c in centers])
		w = np.exp(-(d2 - d2.min(0)) / (2.0 * sigma * sigma))
		out[y:y + 256] = np.tensordot(w, centers, (0, 0)) / w.sum(0)[:, :, None]
		far[y:y + 256] = np.sqrt(d2.min(0))
	# kolory spoza rysunku (rude/czerwone śmieci Hunyuana) przyciągane w pełni
	k = strength + (1.0 - strength) * np.clip((far - OUTLIER[0]) / (OUTLIER[1] - OUTLIER[0]), 0.0, 1.0)
	res = lab + (out - lab) * k[:, :, None]
	return cv2.cvtColor(np.clip(res, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def even_material_light(img: np.ndarray, ref_paths: list, k: int, radius: float, strength: float, l_weight: float) -> np.ndarray:
	"""Wyrównuje jasność w obrębie obszarów tej samej barwy (wmalowane cienie i odblaski Hunyuana),
	drobne detale (linie, wzory) zostają: L = średnia jasność materiału + (L - lekkie rozmycie L)."""
	centers = ref_palette(ref_paths, k)
	lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
	l_ch = lab[:, :, 0]
	wl = np.array([l_weight, 1.0, 1.0], np.float32)  # biel i szarość to różne materiały
	d2 = np.stack([(((lab - c) * wl) ** 2).sum(2) for c in centers])
	m = np.exp(-(d2 - d2.min(0)) / (2.0 * 6.0 ** 2))
	m /= m.sum(0)
	l_mat = np.zeros_like(l_ch)
	for mk in m:
		num = cv2.GaussianBlur(l_ch * mk, (0, 0), radius)
		den = cv2.GaussianBlur(mk, (0, 0), radius)
		l_mat += mk * num / np.maximum(den, 1e-4)
	detail = l_ch - cv2.GaussianBlur(l_ch, (0, 0), 2.0)
	lab[:, :, 0] = l_ch + (l_mat + detail - l_ch) * strength
	return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def side_mask(npz_path: str, shape: tuple) -> np.ndarray:
	"""Maska tekseli patrzących w bok (1) - tam tylko malowanie Hunyuana, bez rzutu referencji."""
	data = np.load(npz_path)
	h, w = shape
	mask = np.zeros((h, w), np.float32)
	side = np.clip((SIDE_FRONT[1] - data["front"]) / (SIDE_FRONT[1] - SIDE_FRONT[0]), 0.0, 1.0)
	for tri, val in zip(data["uv"], side):
		pts = np.round(np.stack([tri[:, 0] * w, (1.0 - tri[:, 1]) * h], 1)).astype(np.int32)
		cv2.fillConvexPoly(mask, pts, float(val))
	return cv2.GaussianBlur(cv2.dilate(mask, np.ones((5, 5), np.uint8)), (0, 0), 3.0)


def clean_sides(out: np.ndarray, mask: np.ndarray, refs: list, a) -> np.ndarray:
	# drobne plamki (mediana), miękkie wygładzenie z zachowaniem granic, mocniej do kolorów rysunku
	strong = cv2.medianBlur(out, 7)
	for _i in range(2):
		strong = cv2.bilateralFilter(strong, 9, 40, 9)
	strong = snap_to_palette(strong, ref_palette(refs, a.colors), 6.0, 0.75, a.l_weight)
	strong = even_material_light(strong, refs, a.hues, 30.0, 0.8, a.even_l_weight)
	m = mask[:, :, None]
	return (out * (1.0 - m) + strong * m).astype(np.uint8)


def main() -> None:
	ap = argparse.ArgumentParser()
	ap.add_argument("src")
	ap.add_argument("dst")
	ap.add_argument("--passes", type=int, default=3)
	ap.add_argument("--flatten", type=float, default=0.5)
	ap.add_argument("--shift", type=int, nargs=2, default=[8, 20])
	ap.add_argument("--ref", nargs="*", default=[], help="referencje (paleta czystych kolorów)")
	ap.add_argument("--colors", type=int, default=32)
	ap.add_argument("--sigma", type=float, default=5.0)
	ap.add_argument("--snap", type=float, default=0.5)
	ap.add_argument("--even", type=float, default=1.0, help="wyrównanie jasności materiałów (0 = wył.)")
	ap.add_argument("--even-radius", type=float, default=50.0)
	ap.add_argument("--hues", type=int, default=16)
	ap.add_argument("--even-l-weight", type=float, default=0.35)
	ap.add_argument("--facing", help="trójkąty UV z tools/blender/uv_facing.py: boki czyszczone mocniej")
	ap.add_argument("--l-weight", type=float, default=0.25, help="waga jasności w doborze koloru (mniej = mocniej znika brud)")
	a = ap.parse_args()
	img = cv2.imread(a.src, cv2.IMREAD_COLOR)
	out = clean(img, a.passes, a.flatten, tuple(a.shift))
	if a.ref:
		out = snap_to_palette(out, ref_palette(a.ref, a.colors), a.sigma, a.snap, a.l_weight)
		if a.even > 0.0:
			out = even_material_light(out, a.ref, a.hues, a.even_radius, a.even, a.even_l_weight)
		if a.facing:
			mask = side_mask(a.facing, out.shape[:2])
			cv2.imwrite(a.dst.rsplit(".", 1)[0] + "_side.png", (mask * 255).astype(np.uint8))
			out = clean_sides(out, mask, a.ref, a)
	cv2.imwrite(a.dst, out)
	print("CLEAN_OK", a.dst)


if __name__ == "__main__":
	main()
