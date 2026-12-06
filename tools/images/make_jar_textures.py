"""Tekstury słoja na składniki: brudne szkło (RGBA, zawijane w poziomie) i pergaminowa etykieta.
Uruchom z katalogu projektu: python3 tools/images/make_jar_textures.py"""
import numpy as np, cv2

rng = np.random.default_rng(3)
W, H = 512, 256


def periodic_noise(scale, h=H, w=W):
    n = rng.standard_normal((h, w))
    F = np.fft.fft2(n)
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    F *= np.exp(-((np.sqrt(fx ** 2 + fy ** 2) * scale) ** 2))
    r = np.real(np.fft.ifft2(F))
    return (r - r.min()) / (r.max() - r.min())


def glass():
    v = np.linspace(0, 1, H)[:, None]  # 0 = rant, 1 = dno
    dirt = 0.55 * periodic_noise(40) + 0.3 * periodic_noise(12) + 0.15 * periodic_noise(3)
    dirt = np.clip((dirt - 0.45) * 2.2, 0, 1)
    grad = 0.25 + 0.75 * np.clip((v - 0.55) / 0.45, 0, 1) ** 1.5 + 0.35 * np.clip((0.12 - v) / 0.12, 0, 1)
    a = np.clip(dirt * grad, 0, 1)
    for _ in range(9):  # zacieki
        x = rng.integers(0, W); y0 = rng.integers(5, 60); L = rng.integers(40, 150); w = rng.integers(2, 5)
        for y in range(y0, min(H, y0 + L)):
            xx = (x + int(3 * np.sin(y / 17.0))) % W
            a[y, max(0, xx - w):xx + w] = np.maximum(a[y, max(0, xx - w):xx + w], 0.5 * (1 - (y - y0) / L))
    for _ in range(4):  # odciski palców
        m = np.zeros((H, W), np.float32)
        cv2.ellipse(m, (int(rng.integers(0, W)), int(rng.integers(80, 200))), (10, 14), int(rng.integers(0, 180)), 0, 360, 1, -1)
        a = np.maximum(a, cv2.GaussianBlur(m, (0, 0), 3) * 0.35)
    col = np.zeros((H, W, 4), np.float32)
    base, grime = np.array([0.80, 0.88, 0.90]), np.array([0.42, 0.36, 0.26])
    for c in range(3):
        col[..., c] = base[c] * (1 - a) + grime[c] * a
    col[..., 3] = np.clip(0.12 + a * 0.8, 0, 0.85)
    cv2.imwrite("assets/textures/brewing/jar_glass_dirt.png", (col[..., [2, 1, 0, 3]] * 255).astype(np.uint8))


def label():
    P = periodic_noise(8)[:128, :256]
    yy, xx = np.mgrid[0:128, 0:256]
    edge = np.clip(np.minimum(np.minimum(yy, 127 - yy) / 18, np.minimum(xx, 255 - xx) / 30), 0, 1)
    k = (0.82 + 0.18 * P) * (0.65 + 0.35 * edge)
    lab = np.stack([np.array([0.86, 0.78, 0.6])[c] * k for c in range(3)], -1).astype(np.float32)
    for row in [40, 62, 84]:  # „pismo”
        x = 30
        while x < 220:
            w = rng.integers(8, 30)
            cv2.line(lab, (int(x), row), (int(x + w), int(row + rng.integers(-1, 2))), (0.25, 0.18, 0.12), 2, cv2.LINE_AA)
            x += w + rng.integers(6, 12)
    cv2.imwrite("assets/textures/brewing/jar_label.png", (lab[..., ::-1] * 255).astype(np.uint8))


glass()
label()
