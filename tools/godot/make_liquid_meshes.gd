extends SceneTree
## Modele naczyń na płyny (stanowisko warzenia): fiolka-probówka (r 0.018, h 0.11), mała kwadratowa butelka
## z odczynnikiem (bok 0.056, h 0.114, zaokrąglone rogi), menzurka z podstawką i dzióbkiem (r 0.026, h 0.23),
## korki, płyn w butelce oraz etykiety (UV pod jar_label.png) na froncie fiolki/butelki i boku menzurki.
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
## Butelka: korpus kwadratowy (superelipsa) do y = SQUARE_TOP, szyjka okrągła od NECK_Y.
const BOTTLE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.027, 0.003), Vector2(0.028, 0.01),
	Vector2(0.028, 0.07), Vector2(0.027, 0.078), Vector2(0.022, 0.086), Vector2(0.014, 0.091),
	Vector2(0.012, 0.096), Vector2(0.015, 0.099), Vector2(0.017, 0.104), Vector2(0.017, 0.11),
	Vector2(0.015, 0.114), Vector2(0.011, 0.114), Vector2(0.01, 0.104),
]
const BOTTLE_LIQUID: Array[Vector2] = [
	Vector2(0.0, 0.004), Vector2(0.025, 0.004), Vector2(0.026, 0.01), Vector2(0.026, 0.068),
	Vector2(0.0, 0.068),
]
const BOTTLE_CORK: Array[Vector2] = [
	Vector2(0.0, 0.098), Vector2(0.0105, 0.098), Vector2(0.0115, 0.114), Vector2(0.0135, 0.128),
	Vector2(0.0125, 0.133), Vector2(0.0, 0.134),
]
const SQUARE_N: float = 4.0
const SQUARE_TOP: float = 0.072
const NECK_Y: float = 0.091
const MEASURE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.045, 0.004), Vector2(0.044, 0.012),
	Vector2(0.03, 0.014), Vector2(0.026, 0.02), Vector2(0.026, 0.222), Vector2(0.029, 0.226),
	Vector2(0.029, 0.23), Vector2(0.024, 0.23), Vector2(0.023, 0.016),
]

var _noise: FastNoiseLite = FastNoiseLite.new()


func _init() -> void:
	_save("vial_glass", _lathe(VIAL, false))
	_save("vial_cork", _lathe(VIAL_CORK, true))
	_save("bottle_glass", _lathe(BOTTLE, false, 0.0, true))
	_save("bottle_liquid", _lathe(BOTTLE_LIQUID, false, 0.0, true))
	_save("bottle_cork", _lathe(BOTTLE_CORK, true))
	_save("vial_label", _label(0.0184, false, 0.75, 0.035, 0.08))
	_save("bottle_label", _label(0.0283, true, 0.55, 0.018, 0.058))
	_save("measure_label", _label(0.0268, false, 0.6, 0.045, 0.1, -PI * 0.5))
	_save("measure_glass", _lathe(MEASURE, false, 0.226))
	_save("measure_marks", _marks())
	quit()


func _save(name: String, mesh: ArrayMesh) -> void:
	print(name, " -> ", ResourceSaver.save(mesh, OUT % name))


## Bryła obrotowa z profilu; `spout_y` > 0 wyciąga rant w dzióbek po stronie +X;
## `square` spłaszcza korpus w zaokrąglony kwadrat (płynnie przechodzi w okrągłą szyjkę).
func _lathe(profile: Array[Vector2], cork: bool, spout_y: float = 0.0, square: bool = false) -> ArrayMesh:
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
			if square:
				r *= lerpf(_square(a), 1.0, smoothstep(SQUARE_TOP, NECK_Y, p.y))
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


## Współczynnik promienia zaokrąglonego kwadratu (ściany na osiach X/Z).
func _square(a: float) -> float:
	return 1.0 / pow(pow(absf(sin(a)), SQUARE_N) + pow(absf(cos(a)), SQUARE_N), 1.0 / SQUARE_N)


## Etykieta: pasek na powierzchni (promień r, ew. kwadrat) w kątach ±half wokół `center` (0 = front +Z).
func _label(r: float, square: bool, half: float, y0: float, y1: float, center: float = 0.0) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 12
	for i in 2:
		for j in cols + 1:
			var a: float = center + lerpf(-half, half, float(j) / cols)
			var rr: float = r * (_square(a) if square else 1.0)
			st.set_uv(Vector2(float(j) / cols, float(i)))
			st.set_normal(Vector3(sin(a), 0.0, cos(a)))
			st.add_vertex(Vector3(sin(a) * rr, lerpf(y1, y0, float(i)), cos(a) * rr))
	for j in cols:
		st.add_index(j); st.add_index(j + 1); st.add_index(j + cols + 1)
		st.add_index(j + 1); st.add_index(j + cols + 2); st.add_index(j + cols + 1)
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
