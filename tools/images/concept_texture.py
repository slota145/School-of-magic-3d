"""Tekstura postaci z obrazka koncepcyjnego (przód) rzutowanego na model.

Wejście: mapy pozycji/normalnych w UV (pos.npy, nrm.npy, obok mask.npy z tools/blender/prep_concept_model.py),
obrazek koncepcyjny już dopasowany do frontu modelu (tools/images/warp_concept.py) i plik JSON z rzutem:
  {"px_per_m": .., "cx": .., "z0": .., "head_z": .., "body_x": .., "hem_z": .., "hair": [b,g,r], "robe": [b,g,r]}
piksel obrazka = (cx + px_per_m * x, z0 - px_per_m * z) we współrzędnych Blendera (przód modelu = -Y).
Ściany z tyłu dostają jednolity kolor włosów (głowa) albo szaty (tułów), boki i ręce – rzut z przodu.
Użycie: python3 concept_texture.py <pos.npy> <nrm.npy> <front.png> <proj.json> <out.png>
"""
import json
import os
import sys

import cv2
import numpy as np


def smoothstep(a: float, b: float, x: np.ndarray) -> np.ndarray:
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3 - 2 * t)


def main() -> None:
	pos_p, nrm_p, front_p, proj_p, out_p = sys.argv[1:6]
	pos = np.load(pos_p)  # xyz
	nrm = np.load(nrm_p)
	front = cv2.imread(front_p)
	pr = json.load(open(proj_p))
	pr = pr.get("projection", pr)
	x, z = pos[..., 0], pos[..., 2]
	u = (pr["cx"] + pr["px_per_m"] * x).astype(np.float32)
	v = (pr["z0"] - pr["px_per_m"] * z).astype(np.float32)
	col = cv2.remap(front, u, v, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
	back = np.zeros_like(col)
	head = (z > pr["head_z"])[..., None]
	body = ((np.abs(x) < pr["body_x"]) & (z > pr["hem_z"]))[..., None]
	back[:] = col
	back = np.where(body, np.array(pr["robe"], np.float32), back)
	back = np.where(head, np.array(pr["hair"], np.float32), back)
	mask = np.load(os.path.join(os.path.dirname(pos_p), "mask.npy"))
	# środek przekroju (y) na danej wysokości – kolor tyłu tylko za nim (nie na odwróconych płatach z przodu)
	zb = np.clip(((z + 1.2) * 50).astype(int), 0, 119)
	ymin = np.full(120, 9.0); ymax = np.full(120, -9.0)
	sel = (mask > 0) & (np.abs(x) < pr["body_x"])
	np.minimum.at(ymin, zb[sel], pos[..., 1][sel])
	np.maximum.at(ymax, zb[sel], pos[..., 1][sel])
	ymid = ((ymin + ymax) * 0.5)[zb]
	# za środkiem przekroju zawsze kolor tyłu (też wewnętrzne warstwy szaty z odwróconymi normalnymi)
	w = np.maximum(smoothstep(0.0, 0.04, pos[..., 1] - ymid), smoothstep(0.05, 0.45, nrm[..., 1]) * smoothstep(-0.03, 0.0, pos[..., 1] - ymid))
	w = w[..., None]
	out = col * (1 - w) + back * w
	# podeszwy: ściany w dół przy ziemi (rzut z przodu trafia tam w cień pod butami)
	# oraz jasne miejsca przy stopach (cień między butami na obrazku)
	lum = out.mean(-1)
	sole = np.maximum(smoothstep(-0.3, -0.6, nrm[..., 2]), smoothstep(70.0, 110.0, lum)) * (z < pr["sole_z"])
	sole = sole[..., None]
	out = out * (1 - sole) + np.array(pr["sole"], np.float32) * sole
	# poza wyspami UV: najbliższy kolor
	_, lab = cv2.distanceTransformWithLabels(1 - mask, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
	lut = np.zeros((lab.max() + 1, 2), int)
	zy, zx = np.nonzero(mask)
	lut[lab[zy, zx]] = np.stack([zy, zx], 1)
	yx = lut[lab]
	out = out[yx[..., 0], yx[..., 1]]
	cv2.imwrite(out_p, np.clip(out, 0, 255).astype(np.uint8))
	print("TEXTURE_OK", out_p)


if __name__ == "__main__":
	main()
