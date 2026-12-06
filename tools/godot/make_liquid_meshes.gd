extends SceneTree
## Modele naczyń na płyny (stanowisko warzenia): fiolka-probówka (r 0.018, h 0.11), butelka z odczynnikiem
## (r 0.042, h 0.2), menzurka z podstawką i dzióbkiem (r 0.026, h 0.23) oraz korki.
## Szkło z UV pod teksturę brudu (jak słoje), korki z kolorów wierzchołków.
## Uruchom: godot --headless -s tools/godot/make_liquid_meshes.gd

const OUT: String = "res://assets/models/brewing/%s.res"
const SEGMENTS: int = 24

## Profile (promień, wysokość) od dna na zewnątrz do rantu, potem krótko do środka.
const VIAL: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.008, 0.002), Vector2(0.014, 0.007), Vector2(0.017, 0.014),
	Vector2(0.018, 0.022), Vector2(0.018, 0.104), Vector2(0.021, 0.107), Vector2(0.021, 0.11),
	Vector2(0.017, 0.11), Vector2(0.016, 0.1),
]
const VIAL_CORK: Array[Vector2] = [
	Vector2(0.0, 0.094), Vector2(0.015, 0.094), Vector2(0.017, 0.11), Vector2(0.018, 0.122),
	Vector2(0.016, 0.125), Vector2(0.0, 0.126),
]
const BOTTLE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.041, 0.005), Vector2(0.042, 0.016),
	Vector2(0.042, 0.112), Vector2(0.039, 0.128), Vector2(0.03, 0.142), Vector2(0.018, 0.152),
	Vector2(0.014, 0.162), Vector2(0.013, 0.19), Vector2(0.017, 0.193), Vector2(0.017, 0.2),
	Vector2(0.012, 0.2), Vector2(0.011, 0.188),
]
const BOTTLE_CORK: Array[Vector2] = [
	Vector2(0.0, 0.18), Vector2(0.011, 0.18), Vector2(0.012, 0.2), Vector2(0.015, 0.212),
	Vector2(0.013, 0.217), Vector2(0.0, 0.218),
]
const MEASURE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.045, 0.004), Vector2(0.044, 0.012),
	Vector2(0.03, 0.014), Vector2(0.026, 0.02), Vector2(0.026, 0.222), Vector2(0.029, 0.226),
	Vector2(0.029, 0.23), Vector2(0.024, 0.23), Vector2(0.023, 0.016),
]

var _noise: FastNoiseLite = FastNoiseLite.new()


func _init() -> void:
	_save("vial_glass", _lathe(VIAL, false))
	_save("vial_cork", _lathe(VIAL_CORK, true))
	_save("bottle_glass", _lathe(BOTTLE, false))
	_save("bottle_cork", _lathe(BOTTLE_CORK, true))
	_save("measure_glass", _lathe(MEASURE, false, 0.226))
	_save("measure_marks", _marks())
	quit()


func _save(name: String, mesh: ArrayMesh) -> void:
	print(name, " -> ", ResourceSaver.save(mesh, OUT % name))


## Bryła obrotowa z profilu; `spout_y` > 0 wyciąga rant w dzióbek po stronie +X.
func _lathe(profile: Array[Vector2], cork: bool, spout_y: float = 0.0) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = profile.size()
	var top: float = profile[rows - 1].y
	for p in profile:
		top = maxf(top, p.y)
	for i in rows:
		for j in SEGMENTS + 1:
			var a: float = TAU * j / SEGMENTS
			var p: Vector2 = profile[i]
			var r: float = p.x
			if spout_y > 0.0 and p.y >= spout_y:
				r += maxf(sin(a), 0.0) ** 6 * 0.012  # dzióbek
			var pos: Vector3 = Vector3(sin(a) * r, p.y, cos(a) * r)
			st.set_uv(Vector2(float(j) / SEGMENTS, 1.0 - p.y / top))
			if cork:
				var k: float = 0.75 + 0.25 * _noise.get_noise_3dv(pos * 2500.0)
				st.set_color(Color(0.62 * k, 0.45 * k, 0.28 * k))
			st.add_vertex(pos)
	for i in rows - 1:
		for j in SEGMENTS:
			var a: int = i * (SEGMENTS + 1) + j
			var c: int = a + SEGMENTS + 1
			st.add_index(a); st.add_index(a + 1); st.add_index(c)
			st.add_index(a + 1); st.add_index(c + 1); st.add_index(c)
	st.generate_normals()
	return st.commit()


## Podziałka menzurki na froncie (+Z): kreska co 5 ml od 0 do 60 ml (dłuższa co 10), wys. 0.02..0.22.
func _marks() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	st.set_color(Color(0.95, 0.95, 0.9))
	var r: float = 0.0265
	for ml in range(0, 65, 5):
		var y: float = 0.02 + 0.2 * ml / 60.0
		var half: float = 0.5 if ml % 10 == 0 else 0.28  # kąt (rad) połowy kreski
		var h: float = 0.0012
		var n: int = 6
		for k in n:
			var a0: float = lerpf(-half, half, float(k) / n)
			var a1: float = lerpf(-half, half, float(k + 1) / n)
			var p0: Vector3 = Vector3(sin(a0) * r, y, cos(a0) * r)
			var p1: Vector3 = Vector3(sin(a1) * r, y, cos(a1) * r)
			var up: Vector3 = Vector3(0, h, 0)
			for v in [p0, p1, p1 + up, p0, p1 + up, p0 + up]:
				st.add_vertex(v)
	return st.commit()
