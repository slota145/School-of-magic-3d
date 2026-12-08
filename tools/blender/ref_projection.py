# Mapowanie piksel referencji <-> współrzędne Blendera dla siatki AI (TripoSG).
# Siatka jest dopasowana do bboxa postaci na obrazku (widok z przodu, ortho).
# Blender po imporcie glTF: X = prawo, Z = góra, -Y = przód.
import json


class RefProjection:
	def __init__(self, img_bbox: list, img_size: list, lo: list, hi: list) -> None:
		self.img_bbox = img_bbox  # [x0, y0, x1, y1] w pikselach
		self.img_size = img_size  # [W, H]
		self.lo = lo  # [x, y, z] min siatki (Blender)
		self.hi = hi
		self.sx = (img_bbox[2] - img_bbox[0]) / (hi[0] - lo[0])
		self.sz = (img_bbox[3] - img_bbox[1]) / (hi[2] - lo[2])

	def px_to_xz(self, px: float, py: float) -> tuple:
		x = self.lo[0] + (px - self.img_bbox[0]) / self.sx
		z = self.lo[2] + (self.img_bbox[3] - py) / self.sz
		return x, z

	def px_len(self, length_px: float) -> float:
		return length_px / ((self.sx + self.sz) * 0.5)

	def uv_mapping(self) -> tuple:
		# u = X * su + ou, v = Z * sv + ov (v liczone od dołu obrazka)
		w, h = self.img_size
		su = self.sx / w
		ou = (self.img_bbox[0] - self.lo[0] * self.sx) / w
		sv = self.sz / h
		ov = 1.0 - (self.img_bbox[3] + self.lo[2] * self.sz) / h
		return su, ou, sv, ov

	def back_uv_mapping(self, bbox: list, size: list, front_cx_px: float, back_cx_px: float) -> tuple:
		# Widok z tyłu: X odbity, skala z wysokości (szerokość zależy od rąk), środek = środek tułowia.
		w, h = size
		sz = (bbox[3] - bbox[1]) / (self.hi[2] - self.lo[2])
		sx = sz * self.sx / self.sz
		xc = self.px_to_xz(front_cx_px, 0)[0]
		return -sx / w, (back_cx_px + xc * sx) / w, sz / h, 1.0 - (bbox[3] + self.lo[2] * sz) / h

	def save(self, path: str) -> None:
		with open(path, "w", encoding="utf-8") as f:
			json.dump({"img_bbox": self.img_bbox, "img_size": self.img_size, "lo": self.lo, "hi": self.hi}, f)

	@staticmethod
	def load(path: str) -> "RefProjection":
		with open(path, encoding="utf-8") as f:
			d = json.load(f)
		return RefProjection(d["img_bbox"], d["img_size"], d["lo"], d["hi"])
