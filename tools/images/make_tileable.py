"""Robi z tekstury AI teksturę powtarzalną (seamless).

1. Zszywa krawędzie: przenika pas przy krawędzi z treścią z drugiej strony.
2. Wyrównuje oświetlenie (jaśniejszy środek / ciemne rogi): dzieli jasność przez jej rozmycie
   liczone z zawijaniem, więc styki kafli wychodzą tak samo jasne jak środek.
3. Skaluje do potęgi dwójki.
Użycie: python3 tools/images/make_tileable.py plik.png [--size 1024] [--band 0.12] [--sigma 0.08] [--out x.png]
"""
import argparse

import cv2
import numpy as np


def _wrap_blur(ch: np.ndarray, sigma: float) -> np.ndarray:
	h, w = ch.shape
	pad = int(sigma * 3)
	big = cv2.copyMakeBorder(ch, pad, pad, pad, pad, cv2.BORDER_WRAP)
	return cv2.GaussianBlur(big, (0, 0), sigma)[pad:pad + h, pad:pad + w]


def flatten_light(img: np.ndarray, sigma_frac: float) -> np.ndarray:
	lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
	sigma = max(img.shape[:2]) * sigma_frac
	l = lab[..., 0]
	low = _wrap_blur(l, sigma)
	lab[..., 0] = l / np.maximum(low, 1.0) * low.mean()
	for c in (1, 2):  # wyrównaj też odcień (rogi bywają bardziej nasycone)
		lab[..., c] = lab[..., c] - _wrap_blur(lab[..., c], sigma) + lab[..., c].mean()
	return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def _seam_axis(img: np.ndarray, band: int, axis: int) -> np.ndarray:
	a = np.moveaxis(img.astype(np.float32), axis, 0)
	m = a.shape[0] - band
	out = a[:m].copy()
	t = (np.arange(band, dtype=np.float32) / band).reshape(-1, *([1] * (a.ndim - 1)))
	out[:band] = a[:band] * t + a[m:] * (1.0 - t)
	return np.moveaxis(out, 0, axis)


def make_tileable(img: np.ndarray, band_frac: float, size: int, sigma_frac: float) -> np.ndarray:
	band = int(min(img.shape[:2]) * band_frac)
	img = np.clip(_seam_axis(_seam_axis(img, band, 1), band, 0), 0, 255).astype(np.uint8)
	img = cv2.resize(img, (size, size), interpolation=cv2.INTER_AREA)
	return flatten_light(img, sigma_frac)


if __name__ == "__main__":
	p = argparse.ArgumentParser()
	p.add_argument("path")
	p.add_argument("--size", type=int, default=1024)
	p.add_argument("--band", type=float, default=0.12)
	p.add_argument("--sigma", type=float, default=0.08, help="rozmycie światła jako ułamek rozmiaru")
	p.add_argument("--out", default="")
	a = p.parse_args()
	res = make_tileable(cv2.imread(a.path, cv2.IMREAD_COLOR), a.band, a.size, a.sigma)
	cv2.imwrite(a.out or a.path, res)
	print(f"{a.path}: {a.size}x{a.size}")
