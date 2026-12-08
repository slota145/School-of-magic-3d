# Wsadowo robi postacie z referencji (przód + tył): TripoSG (siatka) -> Hunyuan3D Paint (tekstura)
# -> Blender merge_front_projection (ostry rzut przodu i tyłu) -> GLB + rendery podglądu.
# Wymaga działającego ComfyUI (127.0.0.1:8188) z TripoSG-Bridge i Hunyuan3DWrapper.
# [TRIPOSG_SEED=42] python batch_characters.py <refs_dir> <paint_api.json> <out_dir> [nazwa ...]
# (inne ziarno = inna siatka, gdy generacja wyszła z dziurami)
# refs_dir: <nazwa>_front.png, <nazwa>_back.png (te same pliki w ComfyUI input/characters/)
import glob
import json
import os
import subprocess
import sys
import time
import urllib.request
import numpy as np
from PIL import Image

URL = "http://127.0.0.1:8188"
COMFY_OUT = r"C:\TOOLDasiwaComfyui_dasiwaComfyui(3)\ComfyUI\output"
BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
SEED = int(os.environ.get("TRIPOSG_SEED", "42"))
TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "blender")


def _post(path: str, data: dict) -> dict:
	req = urllib.request.Request(URL + path, json.dumps(data).encode(), {"Content-Type": "application/json"})
	return json.load(urllib.request.urlopen(req))


def _run(prompt: dict) -> dict:
	pid = _post("/prompt", {"prompt": prompt})["prompt_id"]
	while True:
		time.sleep(5)
		h = json.load(urllib.request.urlopen(URL + "/history/" + pid))
		if pid in h:
			st = h[pid]["status"]
			if st.get("status_str") == "error":
				raise RuntimeError(json.dumps(st)[:2000])
			if st.get("completed"):
				return h[pid]


def _newest(pattern: str, since: float) -> str:
	files = [f for f in glob.glob(pattern, recursive=True) if os.path.getmtime(f) >= since]
	if not files:
		raise RuntimeError("brak pliku " + pattern)
	return max(files, key=os.path.getmtime)


def analyze(path: str) -> dict:
	# bbox postaci (nie-białe piksele) i środek tułowia (mediana X w pasie 35–55% wysokości)
	a = np.asarray(Image.open(path).convert("RGB")).astype(int)
	fg = a.min(2) < 230
	rows = np.nonzero(fg.sum(1) > 2)[0]
	cols = np.nonzero(fg.sum(0) > 2)[0]
	y0, y1, x0, x1 = int(rows.min()), int(rows.max()), int(cols.min()), int(cols.max())
	band = fg[y0 + int(0.35 * (y1 - y0)):y0 + int(0.55 * (y1 - y0))]
	cx = float(np.median(np.nonzero(band)[1]))
	return {"bbox": [x0, y0, x1, y1], "size": [a.shape[1], a.shape[0]], "cx": cx}


def mesh(name: str) -> str:
	t = time.time()
	_run({
		"1": {"class_type": "LoadImage", "inputs": {"image": "characters/%s_front.png" % name}},
		"2": {"class_type": "TripoSGBridge", "inputs": {"image": ["1", 0], "seed": SEED, "steps": 50,
			"guidance_scale": 7.0, "faces": 800000, "octree_depth": 9, "num_tokens": 2048}},
		"3": {"class_type": "Preview3D", "inputs": {"model_file": ["2", 1]}},
	})
	return _newest(os.path.join(COMFY_OUT, "**", "*.glb"), t)


def paint(name: str, glb: str, api: dict) -> str:
	t = time.time()
	p = json.loads(json.dumps(api))
	p["1"]["inputs"]["image"] = "characters/%s_front.png" % name
	p["20"]["inputs"]["glb_path"] = glb
	p["34"]["inputs"]["filename_prefix"] = "3D/chars/%s_painted" % name
	_run(p)
	return _newest(os.path.join(COMFY_OUT, "3D", "chars", name + "_painted*.glb"), t)


def merge(name: str, painted: str, refs: str, out: str) -> str:
	f, b = analyze(os.path.join(refs, name + "_front.png")), analyze(os.path.join(refs, name + "_back.png"))
	params = {"tex_size": 2048, "blend": [0.15, 0.55], "img_bbox": f["bbox"], "img_size": f["size"],
		"back_ref": os.path.join(refs, name + "_back.png"), "back_bbox": b["bbox"], "back_size": b["size"],
		"front_cx": f["cx"], "back_cx": b["cx"]}
	# poprawki na postać, np. {"student_coral_boy": {"back_ref": null}} – tył tylko z Hunyuana
	ov = os.path.join(refs, "overrides.json")
	if os.path.exists(ov):
		params.update(json.load(open(ov, encoding="utf-8")).get(name, {}))
	pp = os.path.join(out, name + "_merge.json")
	json.dump(params, open(pp, "w", encoding="utf-8"))
	dst = os.path.join(out, name + ".glb")
	for script, args in (("merge_front_projection.py", [painted, os.path.join(refs, name + "_front.png"), "auto", dst, pp]),
			("render_views.py", [dst, os.path.join(out, "views", name)])):
		r = subprocess.run([BLENDER, "-b", "-P", os.path.join(TOOLS, script), "--"] + args, capture_output=True, text=True)
		if r.returncode != 0 or ("MERGE_OK" not in r.stdout and "RENDER_OK" not in r.stdout):
			raise RuntimeError(script + "\n" + r.stdout[-1500:] + r.stderr[-1500:])
	return dst


def main() -> None:
	refs, api_path, out = sys.argv[1:4]
	names = sys.argv[4:] or sorted(os.path.basename(p)[:-10] for p in glob.glob(os.path.join(refs, "*_front.png")))
	api = json.load(open(api_path, encoding="utf-8"))
	os.makedirs(os.path.join(out, "views"), exist_ok=True)
	state_path = os.path.join(out, "state.json")
	state = json.load(open(state_path)) if os.path.exists(state_path) else {}
	for name in names:  # 1. etap: wszystkie siatki (TripoSG potrzebuje całego VRAM)
		if "mesh" not in state.get(name, {}):
			print("[mesh]", name, flush=True)
			try:
				state.setdefault(name, {})["mesh"] = mesh(name)
			except Exception as e:  # noqa: BLE001
				print("BŁĄD", name, e, flush=True)
			json.dump(state, open(state_path, "w"), indent=1)
	for name in names:  # 2. etap: malowanie + scalanie
		s = state.get(name, {})
		try:
			if "mesh" in s and "painted" not in s:
				print("[paint]", name, flush=True)
				s["painted"] = paint(name, s["mesh"], api)
			if "painted" in s and "final" not in s:
				print("[merge]", name, flush=True)
				s["final"] = merge(name, s["painted"], refs, out)
		except Exception as e:  # noqa: BLE001
			print("BŁĄD", name, e, flush=True)
		json.dump(state, open(state_path, "w"), indent=1)
	print("DONE", flush=True)


if __name__ == "__main__":
	main()
