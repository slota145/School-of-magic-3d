"""Przemalowanie zakresu odcienia tekstury (np. fioletowych obszyć szaty) na inny kolor.

Użycie: python3 recolor_hue.py <in.png> <out.png> <hue_od> <hue_do> <nowy_hue> <nasycenie> <jasność> [rozmiar]
  hue w stopniach (0..360); nasycenie: mnożnik (0 = szarość/srebro); jasność: mnożnik wartości;
  rozmiar: opcjonalnie bok wyjściowej tekstury w px.
Piksele w zakresie (z miękkim brzegiem 10°) dostają nowy odcień, a ich jasność/cieniowanie zostaje.
"""
import sys

import cv2
import numpy as np


def main() -> None:
	src, dst = sys.argv[1], sys.argv[2]
	h0, h1, hue, sat_k, val_k = (float(a) for a in sys.argv[3:8])
	img = cv2.imread(src)
	if len(sys.argv) > 8:
		n = int(sys.argv[8])
		img = cv2.resize(img, (n, n), interpolation=cv2.INTER_AREA)
	hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV).astype(np.float32)
	h = hsv[..., 0] * 2.0  # opencv: 0..180
	inside = np.clip(np.minimum(h - h0, h1 - h) / 10.0 + 1.0, 0.0, 1.0)
	inside *= np.clip((hsv[..., 1] - 40.0) / 30.0, 0.0, 1.0)  # tylko wyraźnie kolorowe
	out = hsv.copy()
	out[..., 0] = hue / 2.0
	out[..., 1] = np.clip(hsv[..., 1] * sat_k, 0, 255)
	out[..., 2] = np.clip(hsv[..., 2] * val_k, 0, 255)
	rgb = cv2.cvtColor(out.astype(np.uint8), cv2.COLOR_HSV2BGR).astype(np.float32)
	w = inside[..., None]
	cv2.imwrite(dst, np.clip(img * (1 - w) + rgb * w, 0, 255).astype(np.uint8))
	print("RECOLOR_OK", dst)


if __name__ == "__main__":
	main()
