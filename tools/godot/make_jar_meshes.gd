extends SceneTree
## Modele słoja na składniki (promień 0.06, wysokość 0.14): szkło z szyjką i rantem (UV pod teksturę
## brudu), korek (kolory wierzchołków) i etykieta na froncie (+Z).
## Uruchom: godot --headless -s tools/godot/make_jar_meshes.gd

const OUT: String = "res://assets/models/brewing/%s.res"
const SEGMENTS: int = 32

## Profil szkła (promień, wysokość): z zewnątrz od dna do rantu, potem krótko do środka szyjki.
const GLASS_PROFILE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.057, 0.004), Vector2(0.059, 0.014),
	Vector2(0.059, 0.088), Vector2(0.057, 0.1), Vector2(0.05, 0.112), Vector2(0.042, 0.119),
	Vector2(0.04, 0.126), Vector2(0.041, 0.131), Vector2(0.045, 0.133), Vector2(0.046, 0.138),
	Vector2(0.043, 0.14), Vector2(0.039, 0.139), Vector2(0.038, 0.128),
]
const CORK_PROFILE: Array[Vector2] = [
	Vector2(0.0, 0.124), Vector2(0.034, 0.124), Vector2(0.036, 0.139), Vector2(0.037, 0.146),
	Vector2(0.035, 0.149), Vector2(0.0, 0.15),
]

var _noise: FastNoiseLite = FastNoiseLite.new()


func _init() -> void:
	_save("jar_glass", _lathe(GLASS_PROFILE, false))
	_save("jar_cork", _lathe(CORK_PROFILE, true))
	_save("jar_label", _label())
	quit()


func _save(name: String, mesh: ArrayMesh) -> void:
	print(name, " -> ", ResourceSaver.save(mesh, OUT % name))


func _lathe(profile: Array[Vector2], cork: bool) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = profile.size()
	for i in rows:
		for j in SEGMENTS + 1:
			var a: float = TAU * j / SEGMENTS
			var p: Vector2 = profile[i]
			var pos: Vector3 = Vector3(sin(a) * p.x, p.y, cos(a) * p.x)
			st.set_uv(Vector2(float(j) / SEGMENTS, 1.0 - p.y / 0.14))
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


func _label() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 10
	for i in 2:
		for j in cols + 1:
			var a: float = lerpf(-0.65, 0.65, float(j) / cols)
			var y: float = lerpf(0.075, 0.035, float(i))
			st.set_uv(Vector2(float(j) / cols, float(i)))
			st.set_normal(Vector3(sin(a), 0.0, cos(a)))
			st.add_vertex(Vector3(sin(a) * 0.0598, y, cos(a) * 0.0598))
	for j in cols:
		st.add_index(j); st.add_index(j + 1); st.add_index(j + cols + 1)
		st.add_index(j + 1); st.add_index(j + cols + 2); st.add_index(j + cols + 1)
	return st.commit()
