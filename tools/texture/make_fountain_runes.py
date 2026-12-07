"""Pas świecących run do fontanny dziedzińca: białe znaki na przezroczystym tle (barwi materiał).

Użycie: python3 tools/texture/make_fountain_runes.py [wyjście.png]
"""
import random
import sys

import cv2
import numpy as np

W, H, N = 2048, 128, 22  # rozmiar pasa i liczba znaków


def glyph(img: np.ndarray, cx: int, rng: random.Random) -> None:
    top, bot = 22, H - 22
    half = 20
    pts = [(cx, top), (cx, bot)]
    lines = [pts]  # pień runy
    for _ in range(rng.randint(1, 3)):  # gałęzie ukośne
        y0 = rng.randint(top, bot - 30)
        side = rng.choice([-1, 1])
        y1 = y0 + rng.choice([-1, 1]) * rng.randint(18, 34)
        lines.append([(cx, y0), (cx + side * half, int(np.clip(y1, top, bot)))])
    if rng.random() < 0.35:  # drugi pień
        lines.append([(cx + half, top + 10), (cx + half, bot - 10)])
    if rng.random() < 0.3:  # oczko
        y = rng.randint(top + 20, bot - 20)
        lines.append([(cx, y - 14), (cx + 14, y), (cx, y + 14)])
    for ln in lines:
        cv2.polylines(img, [np.array(ln, np.int32)], False, 255, 7, cv2.LINE_AA)


def main() -> None:
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/fx/fountain_runes.png"
    rng = random.Random(7)
    mask = np.zeros((H, W), np.uint8)
    step = W / N
    for i in range(N):
        glyph(mask, int(step * (i + 0.5)), rng)
    glow = cv2.GaussianBlur(mask, (0, 0), 6)
    alpha = np.maximum(mask, (glow.astype(np.float32) * 0.8).astype(np.uint8))
    img = np.dstack([np.full_like(mask, 255)] * 3 + [alpha])
    cv2.imwrite(out, img)
    print(out)


if __name__ == "__main__":
    main()
