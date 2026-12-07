extends RefCounted
## Ozdoby krużganków: maswerk w łukach arkad, kolumienki z rzeźbionymi głowicami przy filarach,
## wiszące latarnie pod sklepieniem i sztandary domów na tylnych ścianach.

const Meshes: GDScript = preload("res://tools/godot/courtyard_meshes.gd")
const FLICKER: GDScript = preload("res://scripts/castle/flickering_light.gd")
const BAR_W: float = 0.08  # szerokość pręta maswerku
const BAR_D: float = 0.18  # głębokość pręta (w grubości muru)
const PIER_HALF: float = 0.55  # od ościeża do osi filara (filar 1.1 m)

var p: RefCounted  # courtyard_props.gd
var _shaft: ArrayMesh
var _capital: ArrayMesh


func _init(props: RefCounted) -> void:
	p = props


## Maswerk we wszystkich otwartych przęsłach arkady (tych samych parametrów co Meshes.arcade):
## belka na wysokości wezgłowia, dwa małe ostrołuki, koło z czwórliściem i łączniki do łuku.
static func tracery(origin: Vector3, dir: Vector3, out: Vector3, bays: Array, open: Array, thick: float,
		arch: Dictionary) -> ArrayMesh:
	var st: SurfaceTool = Meshes._begin()
	var mid: float = -thick * 0.5
	var u0: float = 0.0
	var h: float = arch.span * 0.5
	var s: float = arch.spring
	for i in bays.size():
		var cx: float = u0 + bays[i] * 0.5
		u0 += bays[i]
		if not open[i]:
			continue
		var lines: Array = [PackedVector2Array([Vector2(cx - h, s), Vector2(cx + h, s)])]
		for side in [-1.0, 1.0]:
			var lancet: PackedVector2Array = Meshes._arch_path(cx + side * h * 0.5, h, s, 0.55)
			lines.append(lancet.slice(1, lancet.size() - 1))
		var c: Vector2 = Vector2(cx, s + 1.0)
		var ring: PackedVector2Array = PackedVector2Array()
		var foil: PackedVector2Array = PackedVector2Array()
		for k in 33:
			var t: float = TAU * k / 32.0
			ring.append(c + Vector2(cos(t), sin(t)) * 0.42)
			foil.append(c + Vector2(cos(t), sin(t)) * 0.3 * (0.7 + 0.3 * absf(cos(2.0 * t + PI * 0.5))))
		lines.append_array([ring, foil, PackedVector2Array([Vector2(cx, s), Vector2(cx, c.y - 0.42)]),
			PackedVector2Array([Vector2(cx, c.y + 0.42), Vector2(cx, s + arch.rise)]),
			PackedVector2Array([c + Vector2(-0.42, 0), c + Vector2(-1.2, 0)]),
			PackedVector2Array([c + Vector2(0.42, 0), c + Vector2(1.2, 0)])])
		for line: PackedVector2Array in lines:
			for k in line.size() - 1:
				_bar(st, origin, dir, out, line[k], line[k + 1], mid)
	return Meshes._end(st)


## Pręt (prostopadłościan) między punktami a, b w płaszczyźnie muru, wydłużony o pół szerokości na złączach.
static func _bar(st: SurfaceTool, origin: Vector3, dir: Vector3, out: Vector3, a: Vector2, b: Vector2, mid: float) -> void:
	var d: Vector2 = (b - a).normalized()
	a -= d * BAR_W * 0.5
	b += d * BAR_W * 0.5
	var n2: Vector2 = Vector2(-d.y, d.x) * BAR_W * 0.5
	var z0: float = mid - BAR_D * 0.5
	var z1: float = mid + BAR_D * 0.5
	var len: float = a.distance_to(b)
	var uv: Array = [Vector2(0, 0), Vector2(len, 0), Vector2(len, 0.1), Vector2(0, 0.1)]
	var side_n: Vector3 = (dir * n2.x + Vector3.UP * n2.y).normalized()
	for z in [[z1, out], [z0, -out]]:  # lica
		Meshes._quad(st, [Meshes._wp(origin, dir, out, a - n2, z[0]), Meshes._wp(origin, dir, out, b - n2, z[0]),
			Meshes._wp(origin, dir, out, b + n2, z[0]), Meshes._wp(origin, dir, out, a + n2, z[0])], z[1], uv)
	for sg in [1.0, -1.0]:  # boki
		var o: Vector2 = n2 * sg
		Meshes._quad(st, [Meshes._wp(origin, dir, out, a + o, z0), Meshes._wp(origin, dir, out, b + o, z0),
			Meshes._wp(origin, dir, out, b + o, z1), Meshes._wp(origin, dir, out, a + o, z1)], side_n * sg, uv)


## Kolumienki przy filarach (od strony dziedzińca): baza, trzon i głowica z płatkami liści.
func colonnettes(parent: Node, origin: Vector3, dir: Vector3, out: Vector3, bays: Array, open: Array, arch: Dictionary,
		m: Material) -> void:
	if _shaft == null:
		_shaft = Meshes.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.14), Vector2(0.19, 0.2),
			Vector2(0.2, 0.27), Vector2(0.12, 0.34), Vector2(0.12, arch.spring - 0.42), Vector2(0.15, arch.spring - 0.38),
			Vector2(0.0, arch.spring - 0.37)]), 14, 0, 0.0, 1.0)
		_capital = Meshes.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.2, 0.12), Vector2(0.27, 0.24),
			Vector2(0.3, 0.27), Vector2(0.3, 0.37), Vector2(0.0, 0.37)]), 24, 8, 0.22, 1.0)
	var seen: Dictionary = {}
	var u0: float = 0.0
	for i in bays.size():
		var cx: float = u0 + bays[i] * 0.5
		u0 += bays[i]
		if not open[i]:
			continue
		for sg in [-1.0, 1.0]:
			var u: float = cx + sg * (arch.span * 0.5 + PIER_HALF)
			var key: int = roundi(u * 10.0)
			if seen.has(key):
				continue
			seen[key] = true
			var at: Vector3 = origin + dir * u + out * 0.08
			p.mesh_node(parent, "Colonnette", _shaft, m, at)
			p.mesh_node(parent, "Capital", _capital, m, at + Vector3(0, arch.spring - 0.37, 0))
			p.body(parent, p.cylinder_shape(0.2, arch.spring), at + Vector3(0, arch.spring * 0.5, 0))


## Latarnia na łańcuchu: łańcuch od `top_y`, klatka (czapa, świecące szkło, spód) i ciepłe światło.
func lantern(parent: Node, at: Vector3, top_y: float) -> void:
	var g: Node3D = p.b.group("HangingLantern", parent)
	g.position = at
	var iron: StandardMaterial3D = p.mat("", Color(0.12, 0.11, 0.13))
	var chain: CylinderMesh = CylinderMesh.new()
	chain.top_radius = 0.02
	chain.bottom_radius = 0.02
	chain.height = top_y - at.y - 0.45
	chain.radial_segments = 6
	p.mesh_node(g, "Chain", chain, iron, Vector3(0, 0.45 + chain.height * 0.5, 0))
	var cap: ArrayMesh = Meshes.lathe(PackedVector2Array([Vector2(0.24, 0.3), Vector2(0.2, 0.36), Vector2(0.08, 0.45),
		Vector2(0.04, 0.5), Vector2(0.0, 0.5)]), 6, 0, 0.0, 1.0)
	p.mesh_node(g, "Cap", cap, iron)
	var foot: ArrayMesh = Meshes.lathe(PackedVector2Array([Vector2(0.0, -0.36), Vector2(0.05, -0.34),
		Vector2(0.18, -0.24), Vector2(0.2, -0.2), Vector2(0.0, -0.2)]), 6, 0, 0.0, 1.0)
	p.mesh_node(g, "Foot", foot, iron)
	var glass: ArrayMesh = Meshes.lathe(PackedVector2Array([Vector2(0.15, -0.2), Vector2(0.19, 0.05), Vector2(0.17, 0.3)]),
		6, 0, 0.0, 1.0)
	var glow: StandardMaterial3D = p.glow_mat(Color(1.0, 0.78, 0.42))
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.35)
	(p.mesh_node(g, "Glass", glass, glow) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 6:  # pręty klatki na krawędziach sześciokąta
		var a: float = TAU * k / 6.0
		var rod: BoxMesh = BoxMesh.new()
		rod.size = Vector3(0.025, 0.52, 0.025)
		p.mesh_node(g, "Rod", rod, iron, Vector3(cos(a) * 0.19, 0.05, sin(a) * 0.19))
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	light.light_color = Color(1.0, 0.72, 0.42)
	light.omni_range = 6.0
	light.set_script(FLICKER)
	light.set("base_energy", 1.3)
	light.set("flicker_amount", 0.08)
	light.light_energy = 1.3
	p.b.add(g, light)


## Sztandar domu (karta z alfą) na ścianie: środek `at`, przód w kierunku `facing`.
func banner(parent: Node, at: Vector3, facing: Vector3, tex: Texture2D, height: float = 2.1) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(height * tex.get_width() / tex.get_height(), height)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 1.0
	var mi: MeshInstance3D = p.mesh_node(parent, "Banner", quad, m, at)
	mi.rotation.y = atan2(facing.x, facing.z)
