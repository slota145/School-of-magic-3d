extends RefCounted
## Wspólne pomocniki dziedzińca (siatka + materiał + kolizja) i rekwizyty: ławki, latarnie, bluszcz.

const Meshes: GDScript = preload("res://tools/godot/courtyard_meshes.gd")
const TEX: String = "res://assets/textures/castle/"

var b: RefCounted  # dorm_builder.gd
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(builder: RefCounted) -> void:
	b = builder
	rng.seed = 2024


func mat(tex: String, col: Color = Color.WHITE) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	if not tex.is_empty():
		m.albedo_texture = load(tex if tex.begins_with("res://") else TEX + tex)
	m.albedo_color = col
	m.roughness = 0.9
	return m


func glow_mat(col: Color, tex: String = "") -> StandardMaterial3D:
	var m: StandardMaterial3D = mat(tex, col)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not tex.is_empty():
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Siatka z materiałem (na powierzchni, żeby ToonMaterialApplier mógł ją podmienić) i opcjonalną kolizją.
func mesh_node(parent: Node, n: String, mesh: Mesh, m: Material, pos: Vector3 = Vector3.ZERO,
		collide: bool = false) -> MeshInstance3D:
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = m
	else:
		for i in mesh.get_surface_count():
			(mesh as ArrayMesh).surface_set_material(i, m)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	b.add(parent, mi)
	mi.position = pos
	if collide:
		body(mi, mesh.create_trimesh_shape())
	return mi


func body(parent: Node3D, shape: Shape3D, pos: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "Body"
	b.add(parent, sb)
	sb.position = pos
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.name = "Shape"
	cs.shape = shape
	b.add(sb, cs)
	return sb


func cylinder_shape(r: float, h: float) -> CylinderShape3D:
	var s: CylinderShape3D = CylinderShape3D.new()
	s.radius = r
	s.height = h
	return s


# --- ławki i latarnie ----------------------------------------------------------------------

## Ławka styczna do okręgu wokół `center` (kąt phi), przodem do środka.
func bench_on_circle(parent: Node, center: Vector3, r: float, phi: float) -> void:
	b.place(parent, "bench", center + Vector3(cos(phi), 0, sin(phi)) * r, rad_to_deg(-(phi + PI * 0.5)))


func lamp_post(parent: Node, pos: Vector3) -> void:
	var g: Node3D = b.group("LampPost", parent)
	g.position = pos
	var prof: PackedVector2Array = PackedVector2Array([Vector2(0.2, 0), Vector2(0.2, 0.14), Vector2(0.12, 0.22),
		Vector2(0.075, 0.34), Vector2(0.06, 2.25), Vector2(0.1, 2.33), Vector2(0.16, 2.42), Vector2(0.0, 2.44)])
	mesh_node(g, "Post", Meshes.lathe(prof, 12, 0, 0.0, 1.0), mat("", Color(0.13, 0.12, 0.14)))
	body(g, cylinder_shape(0.16, 2.4), Vector3(0, 1.2, 0))
	b.place(g, "res://scenes/castle/kit/lantern_short_lit.tscn", Vector3(0, 2.69, 0))


# --- bluszcz -----------------------------------------------------------------------------

## Pnącze na licu ściany: `top` = punkt zaczepienia (środek górnej krawędzi), `out` = normalna lica.
func ivy(parent: Node, top: Vector3, out: Vector3, height: float) -> void:
	var tex: Texture2D = load(TEX + "ivy/ivy_%02d.png" % rng.randi_range(1, 8))
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(height * tex.get_width() / tex.get_height(), height)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var mi: MeshInstance3D = mesh_node(parent, "Ivy", q, m, top + out * (0.04 + rng.randf() * 0.02) + Vector3.DOWN * height * 0.5)
	mi.rotation.y = atan2(out.x, out.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
