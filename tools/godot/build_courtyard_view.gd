extends SceneTree
## Buduje scenes/castle/kit/courtyard_view.tscn – dziedziniec widziany z okien sali zaklęć i korytarzy
## (współrzędne sali: zachodnia ściana zewn. x = -8.7, podłoga piętra y = 0, dziedziniec y = -7).
## Od północy i południa piętro tworzą prawdziwe korytarze (build_courtyard_corridors.gd) – tu tylko
## parter pod nimi; zachodnie skrzydło (antresola Wielkiej sali) wciąż malowane na całą wysokość.
## Materiały unshaded z malowanym światłem (słońce z zachodu, jak Sun w sali), bez mgły i GI.
## Tekstury: python3 tools/texture/make_courtyard_textures.py
## Użycie: godot --headless -s tools/godot/build_courtyard_view.gd

const OUT: String = "res://scenes/castle/kit/courtyard_view.tscn"
const TEX: String = "res://assets/textures/castle/"
const GROUND: float = -7.0
const EAVE: float = 7.0
const X_EAST: float = -8.7  # ściana sali
const X_WEST: float = -62.6  # lico skrzydła zachodniego (korytarz zachodni)
const Z_NORTH: float = -41.4  # lico korytarza północnego (za salą eliksirów)
const Z_SOUTH: float = 12.0  # lico korytarza południowego
const WING: float = 8.0  # głębokość skrzydła
const SHADOW_X: float = -57.6  # granica cienia skrzydła zachodniego na bruku
const SHADE: Color = Color(0.66, 0.68, 0.8)  # fasady w cieniu
const LIT: Color = Color(1.0, 0.92, 0.8)  # fasady w słońcu

var _root: Node3D


func _init() -> void:
	_root = Node3D.new()
	_root.name = "CourtyardView"
	_build_ground()
	_build_wings()
	_build_towers()
	_build_props()
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("courtyard_view: ", "OK" if err == OK else "błąd %d" % err)
	_root.free()
	quit(err)


func _build_ground() -> void:
	var cob: String = "courtyard_cobbles.png"
	var shade: Color = Color(0.62, 0.62, 0.74)
	_ground("GroundShadow", X_WEST, SHADOW_X, Z_NORTH, Z_SOUTH, cob, shade)
	_ground("GroundShadowNorth", SHADOW_X, X_EAST, Z_NORTH, Z_NORTH + 3.0, cob, shade)
	_ground("GroundLit", SHADOW_X, X_EAST, Z_NORTH + 3.0, Z_SOUTH, cob, Color(1.0, 0.95, 0.84))


func _build_wings() -> void:
	var fac: String = "courtyard_facade.png"
	var lo: float = GROUND
	# fasady od dziedzińca (u = przęsła po 4 m)
	_quad("WestFacade", [Vector3(X_WEST, EAVE, Z_SOUTH), Vector3(X_WEST, EAVE, Z_NORTH),
		Vector3(X_WEST, lo, Z_NORTH), Vector3(X_WEST, lo, Z_SOUTH)], (Z_SOUTH - Z_NORTH) / 4.0, 1.0, fac, SHADE)
	# parter pod korytarzami i salą (dolna połowa tekstury fasady)
	_lower("NorthFacade", [Vector3(X_WEST, 0, Z_NORTH), Vector3(X_EAST, 0, Z_NORTH),
		Vector3(X_EAST, lo, Z_NORTH), Vector3(X_WEST, lo, Z_NORTH)], (X_EAST - X_WEST) / 4.0, fac, SHADE * 0.95)
	_lower("SouthFacade", [Vector3(X_EAST, 0, Z_SOUTH), Vector3(X_WEST, 0, Z_SOUTH),
		Vector3(X_WEST, lo, Z_SOUTH), Vector3(X_EAST, lo, Z_SOUTH)], (X_EAST - X_WEST) / 4.0, fac, LIT)
	_lower("EastFacade", [Vector3(X_EAST, 0, Z_NORTH), Vector3(X_EAST, 0, Z_SOUTH),
		Vector3(X_EAST, lo, Z_SOUTH), Vector3(X_EAST, lo, Z_NORTH)], (Z_SOUTH - Z_NORTH) / 4.0, fac, LIT)
	# wewnętrzne połacie dachów (kalenica WING/2 za licem, nachylenie 45°)
	var r: float = WING / 2.0
	var top: float = EAVE + r
	var roof_col: Color = Color(0.85, 0.85, 0.95)
	_roof("WestRoof", [Vector3(X_WEST - r, top, Z_SOUTH + r), Vector3(X_WEST - r, top, Z_NORTH - r),
		Vector3(X_WEST, EAVE, Z_NORTH - r), Vector3(X_WEST, EAVE, Z_SOUTH + r)], roof_col * 0.8)
	_roof("NorthRoof", [Vector3(X_WEST - r, top, Z_NORTH - r), Vector3(X_EAST + r, top, Z_NORTH - r),
		Vector3(X_EAST + r, EAVE, Z_NORTH), Vector3(X_WEST - r, EAVE, Z_NORTH)], roof_col * 0.75)
	_roof("SouthRoof", [Vector3(X_EAST + r, top, Z_SOUTH + r), Vector3(X_WEST - r, top, Z_SOUTH + r),
		Vector3(X_WEST - r, EAVE, Z_SOUTH), Vector3(X_EAST + r, EAVE, Z_SOUTH)], roof_col)
	# dach nad salą zaklęć: okap nad attyką i lunetami (sklepienie sali sięga ~13 m), nachylenie 50°, kalenica nad osią sali
	var eave_e: float = EAVE + 5.0  # ponad lunety sklepienia
	_quad("EastAttic", [Vector3(X_EAST, eave_e, Z_NORTH - r), Vector3(X_EAST, eave_e, Z_SOUTH + r),
		Vector3(X_EAST, EAVE, Z_SOUTH + r), Vector3(X_EAST, EAVE, Z_NORTH - r)], (Z_SOUTH - Z_NORTH + 2.0 * r) / 4.0, 1.25,
		"stone_wall.png", SHADE * 0.7)
	_roof("EastRoof", [Vector3(X_EAST, eave_e, Z_NORTH - r), Vector3(X_EAST, eave_e, Z_SOUTH + r),
		Vector3(0.0, eave_e + 10.4, Z_SOUTH + r), Vector3(0.0, eave_e + 10.4, Z_NORTH - r)], roof_col * 0.9)
	# Wielka sala za skrzydłem zachodnim: wyższy, stromy dach
	var hx: float = X_WEST - WING
	_roof("GreatHallRoof", [Vector3(hx - 9.0, EAVE + 11.0, Z_SOUTH), Vector3(hx - 9.0, EAVE + 11.0, Z_NORTH + 6.0),
		Vector3(hx, EAVE, Z_NORTH + 6.0), Vector3(hx, EAVE, Z_SOUTH)], roof_col * 0.85)


func _build_towers() -> void:
	for t in [[Vector3(X_WEST - 14.0, 0, Z_NORTH - 10.0), "TowerNW"], [Vector3(X_WEST - 14.0, 0, Z_SOUTH + 10.0), "TowerSW"]]:
		var body: CylinderMesh = CylinderMesh.new()
		body.top_radius = 4.0
		body.bottom_radius = 4.0
		body.height = 30.0
		body.radial_segments = 20
		var b: MeshInstance3D = _mesh(t[1], body, _mat("stone_wall.png", SHADE, Vector3(6.0, 7.0, 1.0)))
		b.position = t[0] + Vector3(0, GROUND + 15.0, 0)
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 5.0
		cone.height = 9.0
		cone.radial_segments = 20
		var c: MeshInstance3D = _mesh(t[1] + "Roof", cone, _mat("courtyard_roof.png", Color(0.8, 0.8, 0.92), Vector3(8.0, 3.0, 1.0)))
		c.position = t[0] + Vector3(0, GROUND + 34.5, 0)


func _build_props() -> void:
	_tree("A", Vector3(-44.0, GROUND, -24.0), 1.15)
	_tree("B", Vector3(-24.0, GROUND, -6.0), 0.9)
	var well: CylinderMesh = CylinderMesh.new()
	well.top_radius = 1.3
	well.bottom_radius = 1.4
	well.height = 1.1
	var wp: Vector3 = Vector3(-33.0, GROUND, -12.0)
	_mesh("Well", well, _mat("stone_wall.png", LIT, Vector3(3, 0.5, 1))).position = wp + Vector3(0, 0.55, 0)
	var hole: CylinderMesh = CylinderMesh.new()
	hole.top_radius = 1.0
	hole.bottom_radius = 1.0
	hole.height = 0.02
	_mesh("WellHole", hole, _mat("", Color(0.08, 0.07, 0.09))).position = wp + Vector3(0, 1.11, 0)


func _tree(id: String, base: Vector3, sc: float) -> void:
	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.top_radius = 0.3 * sc
	trunk.bottom_radius = 0.5 * sc
	trunk.height = 4.5 * sc
	_mesh("TreeTrunk" + id, trunk, _mat("", Color(0.32, 0.22, 0.16))).position = base + Vector3(0, 2.25 * sc, 0)
	var leaves: Array = [[Vector3(0, 5.0, 0), 3.2, 1.0], [Vector3(1.8, 4.0, 1.2), 2.4, 0.85], [Vector3(-1.6, 4.3, -0.8), 2.6, 0.9],
		[Vector3(0.4, 6.6, 0.3), 2.2, 1.15]]
	for i in leaves.size():
		var l: Array = leaves[i]
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = l[1] * sc
		sp.height = l[1] * 1.8 * sc
		var m: MeshInstance3D = _mesh("Foliage%s%d" % [id, i], sp, _mat("courtyard_foliage.png", Color.WHITE * l[2], Vector3(2, 2, 1)))
		m.position = base + l[0] * sc


func _ground(n: String, x0: float, x1: float, z0: float, z1: float, tex: String, col: Color) -> void:
	var pts: Array = [Vector3(x0, GROUND, z0), Vector3(x1, GROUND, z0), Vector3(x1, GROUND, z1), Vector3(x0, GROUND, z1)]
	var uvs: Array = pts.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z) / 4.0)
	_add_quad(n, pts, uvs, _mat(tex, col))


## Dolna połowa fasady (parter): v tekstury 0.5..1.
func _lower(n: String, pts: Array, u: float, tex: String, col: Color) -> void:
	_add_quad(n, pts, [Vector2(0, 0.5), Vector2(u, 0.5), Vector2(u, 1.0), Vector2(0, 1.0)], _mat(tex, col))


func _roof(n: String, pts: Array, col: Color) -> void:
	var u: float = pts[0].distance_to(pts[1]) / 2.0
	var v: float = pts[1].distance_to(pts[2]) / 2.0
	_add_quad(n, pts, [Vector2(0, 0), Vector2(u, 0), Vector2(u, v), Vector2(0, v)], _mat("courtyard_roof.png", col))


func _quad(n: String, pts: Array, u: float, v: float, tex: String, col: Color) -> void:
	_add_quad(n, pts, [Vector2(0, 0), Vector2(u, 0), Vector2(u, v), Vector2(0, v)], _mat(tex, col))


## Czworokąt p0..p3 (kolejność dowolna – materiał bez cullingu).
func _add_quad(n: String, pts: Array, uvs: Array, mat: Material) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])
	_mesh(n, st.commit(), mat)


func _mesh(n: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_root.add_child(mi)
	mi.owner = _root
	return mi


func _mat(tex: String, col: Color, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if tex != "":
		m.albedo_texture = load(TEX + tex)
	m.uv1_scale = uv_scale
	return m
