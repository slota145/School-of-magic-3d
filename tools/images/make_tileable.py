"""Robi z tekstury AI teksturę powtarzalną (seamless).

1. Wyrównuje oświetlenie: usuwa jaśniejszy środek / ciemne rogi (dzielenie przez mocno rozmytą jasność).
2. Zszywa krawędzie: przenika pas przy krawędzi z treścią z drugiej strony.
3. Skaluje do potęgi dwójki.
Użycie: python3 tools/images/make_tileable.py plik.png [--size 1024] [--band 0.12] [--out x.png]
"""
import argparse

import cv2
import numpy as np


def flatten_light(img: np.ndarray) -> np.ndarray:
	lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
	l = lab[..., 0]
	sigma = max(img.shape[:2]) / 6.0
	low = cv2.GaussianBlur(l, (0, 0), sigma)
	lab[..., 0] = np.clip(l / np.maximum(low, 1.0) * low.mean(), 0, 255)
	return cv2.cvtColor(lab.astype(np.uint8), cv2.COLOR_LAB2BGR)


def _seam_axis(img: np.ndarray, band: int, axis: int) -> np.ndarray:
	a = np.moveaxis(img.astype(np.float32), axis, 0)
	m = a.shape[0] - band
	out = a[:m].copy()
	t = (np.arange(band, dtype=np.float32) / band).reshape(-1, *([1] * (a.ndim - 1)))
	out[:band] = a[:band] * t + a[m:] * (1.0 - t)
	return np.moveaxis(out, 0, axis)


def make_tileable(img: np.ndarray, band_frac: float, size: int) -> np.ndarray:
	img = flatten_light(img)
	band = int(min(img.shape[:2]) * band_frac)
	img = _seam_axis(_seam_axis(img, band, 1), band, 0)
	return cv2.resize(np.clip(img, 0, 255).astype(np.uint8), (size, size), interpolation=cv2.INTER_AREA)


if __name__ == "__main__":
	p = argparse.ArgumentParser()
	p.add_argument("path")
	p.add_argument("--size", type=int, default=1024)
	p.add_argument("--band", type=float, default=0.12)
	p.add_argument("--out", default="")
	a = p.parse_args()
	res = make_tileable(cv2.imread(a.path, cv2.IMREAD_COLOR), a.band, a.size)
	cv2.imwrite(a.out or a.path, res)
	print(f"{a.path}: {a.size}x{a.size}")
