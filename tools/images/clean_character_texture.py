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
	return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def main() -> None:
	ap = argparse.ArgumentParser()
	ap.add_argument("src")
	ap.add_argument("dst")
	ap.add_argument("--passes", type=int, default=3)
	ap.add_argument("--flatten", type=float, default=0.4)
	ap.add_argument("--shift", type=int, nargs=2, default=[8, 20])
	a = ap.parse_args()
	img = cv2.imread(a.src, cv2.IMREAD_COLOR)
	cv2.imwrite(a.dst, clean(img, a.passes, a.flatten, tuple(a.shift)))
	print("CLEAN_OK", a.dst)


if __name__ == "__main__":
	main()
