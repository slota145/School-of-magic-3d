"""Dopasowanie obrazka koncepcyjnego do frontu modelu: thin-plate spline wg par punktów (JSON "points":
[[x,y] na obrazku, [x,y] na renderze frontu]); tło obrazka wypełnione najbliższym kolorem postaci.
Użycie: python3 warp_concept.py <concept.png> <out.png> <points.json>
"""
import json
import sys

import cv2
import numpy as np
P = json.load(open(sys.argv[3]))["points"]
for c in [(0,0),(1253,0),(0,1253),(1253,1253),(626,0),(0,626),(1253,626),(626,1253)]:
    P.append((c,c))
img = np.array([p[0] for p in P], float); mesh = np.array([p[1] for p in P], float)
def U(r2): return np.where(r2 > 0, r2 * np.log(r2 + 1e-12), 0.0)
n = len(P)
K = U(((mesh[:, None] - mesh[None]) ** 2).sum(-1))
Pm = np.hstack([np.ones((n, 1)), mesh])
L = np.zeros((n + 3, n + 3)); L[:n, :n] = K + np.eye(n) * 1.0; L[:n, n:] = Pm; L[n:, :n] = Pm.T
W = np.linalg.solve(L, np.vstack([img, np.zeros((3, 2))]))
src = cv2.imread(sys.argv[1])
m = (src.min(axis=2) < 235).astype(np.uint8)
m = cv2.erode(m, np.ones((5, 5), np.uint8))  # bez białej obwódki
_, lab = cv2.distanceTransformWithLabels(1 - m, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
ys, xs = np.nonzero(m)
lut = np.zeros((lab.max() + 1, 2), int)
zy, zx = np.nonzero(m == 1)
lut[lab[zy, zx]] = np.stack([zy, zx], 1)
yx = lut[lab]
filled = src[yx[..., 0], yx[..., 1]]
H = src.shape[0]
gy, gx = np.mgrid[0:H, 0:H].astype(float)
g = np.stack([gx.ravel(), gy.ravel()], 1)
out = np.zeros_like(g)
for i in range(0, len(g), 200000):
    c = g[i:i + 200000]
    k = U(((c[:, None] - mesh[None]) ** 2).sum(-1))
    out[i:i + 200000] = k @ W[:n] + W[n] + c[:, :1] * W[n + 1] + c[:, 1:] * W[n + 2]
mx = out[:, 0].reshape(H, H).astype(np.float32); my = out[:, 1].reshape(H, H).astype(np.float32)
warped = cv2.remap(filled, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
cv2.imwrite(sys.argv[2], warped)
