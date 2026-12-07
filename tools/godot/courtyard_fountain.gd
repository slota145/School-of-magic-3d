extends RefCounted
## Fontanna dziedzińca (ośmiopłatkowa niecka z runami, dwie czasze, kryształ) i wieża ze schodami
## kręconymi z korytarza piętra na dziedziniec. Wg docs/concept/fountain_*.jpg.

const Meshes: GDScript = preload("res://tools/godot/courtyard_meshes.gd")
const SpellFx: GDScript = preload("res://scripts/spells/effects/spell_fx.gd")
const RUNES: String = "res://assets/textures/fx/fountain_runes.png"
const GLOW: Color = Color(0.45, 1.5, 1.9)

var p: RefCounted  # courtyard_props.gd


func _init(props: RefCounted) -> void:
	p = props


func fountain(parent: Node, center: Vector3) -> void:
	var g: Node3D = p.b.group("Fountain", parent)
	g.position = center
	var stone: StandardMaterial3D = p.mat("stone_plain.png", Color(0.98, 0.93, 0.86))
	var rim: PackedVector2Array = PackedVector2Array([Vector2(4.9, 0), Vector2(4.9, 0.55), Vector2(5.12, 0.6),
		Vector2(5.12, 0.76), Vector2(4.48, 0.76), Vector2(4.48, 0.14), Vector2(0.9, 0.14)])
	p.mesh_node(g, "Basin", Meshes.lathe(rim, 96, 8, 0.1, 16.0), stone, Vector3.ZERO, true)
	p.mesh_node(g, "RuneBand", Meshes.lathe(PackedVector2Array([Vector2(4.93, 0.18), Vector2(4.93, 0.5)]), 96, 8, 0.1, 3.0),
		p.glow_mat(GLOW, RUNES))
	_water(g, "Pool", PackedVector2Array([Vector2(4.48, 0.55), Vector2(0.0, 0.55)]), 8, 0.1, 0.82)
	# trzon, dolna czasza, łącznik, górna czasza, iglica
	var parts: Array = [
		["Pedestal", [Vector2(0.95, 0.14), Vector2(0.95, 0.5), Vector2(0.62, 0.72), Vector2(0.46, 1.0), Vector2(0.46, 1.62)], 0],
		["LowerBowl", [Vector2(0.46, 1.58), Vector2(1.3, 1.8), Vector2(2.2, 2.12), Vector2(2.32, 2.36), Vector2(2.06, 2.36),
			Vector2(2.06, 2.24), Vector2(0.4, 2.24)], 8],
		["Stem", [Vector2(0.36, 2.24), Vector2(0.3, 2.85), Vector2(0.26, 3.0)], 0],
		["UpperBowl", [Vector2(0.26, 2.9), Vector2(0.8, 3.05), Vector2(1.24, 3.3), Vector2(1.3, 3.46), Vector2(1.12, 3.46),
			Vector2(1.12, 3.38), Vector2(0.2, 3.38)], 8],
		["Spire", [Vector2(0.3, 3.38), Vector2(0.3, 3.7), Vector2(0.42, 3.85), Vector2(0.2, 4.1), Vector2(0.17, 4.42),
			Vector2(0.26, 4.52), Vector2(0.0, 4.6)], 4],
	]
	for part in parts:
		p.mesh_node(g, part[0], Meshes.lathe(PackedVector2Array(part[1]), 48, part[2], 0.07, 6.0), stone)
	p.body(g, p.cylinder_shape(0.95, 4.6), Vector3(0, 2.3, 0))
	p.mesh_node(g, "BowlRunes", Meshes.lathe(PackedVector2Array([Vector2(2.34, 2.17), Vector2(2.34, 2.33)]), 48, 8, 0.07, 1.5),
		p.glow_mat(GLOW, RUNES))
	_water(g, "LowerWater", PackedVector2Array([Vector2(2.06, 2.31), Vector2(0.0, 2.31)]), 8, 0.07, 0.85)
	_water(g, "UpperWater", PackedVector2Array([Vector2(1.12, 3.42), Vector2(0.0, 3.42)]), 8, 0.07, 0.85)
	# zasłony spadającej wody
	_water(g, "FallUpper", PackedVector2Array([Vector2(1.5, 2.31), Vector2(1.31, 3.44)]), 0, 0.0, 0.22, true)
	_water(g, "FallLower", PackedVector2Array([Vector2(2.7, 0.55), Vector2(2.33, 2.34)]), 0, 0.0, 0.22, true)
	p.mesh_node(g, "Crystal", Meshes.lathe(PackedVector2Array([Vector2(0.0, 4.55), Vector2(0.24, 4.88), Vector2(0.0, 5.4)]), 6),
		p.glow_mat(GLOW * 1.3))
	_splash(g, 2.62, 0.6, 70)
	_splash(g, 1.48, 2.33, 40)
	for k in 9:  # lilie wodne
		var pad: CylinderMesh = CylinderMesh.new()
		pad.top_radius = p.rng.randf_range(0.22, 0.38)
		pad.bottom_radius = pad.top_radius
		pad.height = 0.02
		pad.radial_segments = 12
		var a: float = TAU * k / 9.0 + p.rng.randf_range(-0.2, 0.2)
		var d: float = p.rng.randf_range(3.0, 4.1)
		p.mesh_node(g, "LilyPad", pad, p.mat("", Color(0.35, 0.62, 0.3)), Vector3(cos(a) * d, 0.565, sin(a) * d))
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "FountainGlow"
	light.light_color = Color(0.45, 0.9, 1.0)
	light.light_energy = 1.6
	light.omni_range = 9.0
	p.b.add(g, light)
	light.position = Vector3(0, 3.0, 0)


func _water(g: Node3D, n: String, prof: PackedVector2Array, lobes: int, depth: float, alpha: float, falling: bool = false) -> void:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/water_toon.gdshader")
	m.set_shader_parameter("water_texture", load("res://assets/textures/castle/water_cartoon.png"))
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("tint", Color(0.78, 0.95, 1.0))
	if falling:
		m.set_shader_parameter("uv_scale", Vector2(1.0, 1.0))
		m.set_shader_parameter("flow_a", Vector2(0.0, -0.9))
		m.set_shader_parameter("flow_b", Vector2(0.05, -1.3))
		m.set_shader_parameter("glow", 0.6)
	else:
		m.set_shader_parameter("uv_scale", Vector2(0.6, 2.0))
	var mi: MeshInstance3D = p.mesh_node(g, n, Meshes.lathe(prof, 64, lobes, depth, 6.0 if falling else 1.0), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _splash(g: Node3D, radius: float, y: float, amount: int) -> void:
	var cols: PackedColorArray = PackedColorArray([Color(0.8, 1.0, 1.0, 0.8), Color(0.5, 0.9, 1.0, 0.6)])
	var fx: GPUParticles3D = SpellFx.particles(cols, amount, 0.9, 0.09, Vector2(0.6, 1.5), 25.0, Vector3(0, -4.0, 0), false)
	var pm: ParticleProcessMaterial = fx.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius
	pm.emission_ring_inner_radius = radius - 0.12
	pm.emission_ring_height = 0.02
	fx.name = "Splash"
	fx.local_coords = true
	p.b.add(g, fx)
	fx.position = Vector3(0, y, 0)


# --- wieża ze schodami ---------------------------------------------------------------------

## Wieża schodowa: dół (y0) – drzwi w stronę `bottom_dir`; góra (y0 + rise) – drzwi na północ (-Z)
## do korytarza piętra. Rampa śrubowa (kolizja) + stopnie.
func stair_tower(parent: Node, c: Vector3, bottom_dir: Vector2, rise: float) -> void:
	var g: Node3D = p.b.group("StairTower", parent)
	g.position = c
	var stone: StandardMaterial3D = p.mat("sandstone_bricks_muted.png")
	var r_in: float = 2.1
	var r_out: float = 2.6
	var top: float = rise + 9.0
	var a_bottom: float = atan2(bottom_dir.y, bottom_dir.x)
	var a_top: float = -PI * 0.5
	var openings: Array = [[a_bottom, 0.74, 0.0, 2.6], [a_top, 0.82, rise, rise + 2.9]]
	for k in 4:  # wąskie okienka
		var a: float = a_bottom + PI * 0.5 + k * 1.3
		openings.append([a, 0.16, 1.8 + k * 2.6, 2.9 + k * 2.6])
	p.mesh_node(g, "Wall", Meshes.tower_wall(r_in, r_out, 0.0, top, openings, 64), stone, Vector3.ZERO, true)
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = r_out + 0.45
	cone.height = 5.0
	cone.radial_segments = 24
	p.mesh_node(g, "Roof", cone, p.mat("courtyard_roof.png", Color(0.85, 0.82, 0.92)), Vector3(0, top + 2.5, 0))
	var ceiling: ArrayMesh = Meshes.lathe(PackedVector2Array([Vector2(0.0, top - 0.2), Vector2(r_in + 0.05, top - 0.2)]), 32)
	p.mesh_node(g, "Ceiling", ceiling, p.mat("wood_planks_dark.png"))  # od środka zasłania stożek dachu
	var col: CylinderMesh = CylinderMesh.new()
	col.top_radius = 0.35
	col.bottom_radius = 0.35
	col.height = top
	p.mesh_node(g, "Newel", col, stone, Vector3(0, top * 0.5, 0))
	p.body(g, p.cylinder_shape(0.35, top), Vector3(0, top * 0.5, 0))
	# stopnie: od progu dolnych drzwi do górnych, ponad dwa obroty
	var a0: float = a_bottom + 0.35
	var sweep: float = fposmod(a_top - a0, TAU) + 2.0 * TAU
	var n: int = 39
	var h: float = rise / n
	p.mesh_node(g, "Steps", Meshes.spiral_steps(0.35, r_in, a0, sweep, 0.0, n, h), p.mat("stone_plain.png"))
	var ramp: StaticBody3D = p.body(g, Meshes.helix_ramp(0.35, r_in, a0, sweep, h * 0.5, rise))
	ramp.name = "StairRamp"
	# podest i próg do korytarza
	var landing: ArrayMesh = Meshes.spiral_steps(0.35, r_in, a_top - 0.05, 0.9, rise, 1, 0.0, 0.25)  # krótki: pod nim przechodzi niższy zwój
	p.mesh_node(g, "Landing", landing, p.mat("stone_plain.png"), Vector3.ZERO, true)
	var sill: BoxMesh = BoxMesh.new()
	sill.size = Vector3(2.0, 0.3, 1.5)
	p.mesh_node(g, "Threshold", sill, p.mat("stone_plain.png"), Vector3(0, rise - 0.15, -r_in - 0.45), true)
	var floor_pts: PackedVector2Array = PackedVector2Array()
	for k in 24:
		floor_pts.append(Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0)) * r_in)
	p.mesh_node(g, "Floor", Meshes.flat(floor_pts, 0.03), p.mat("stone_floor_rounded.png"))
	for l in [[Vector3(0.9, 2.2, 0.9), 1.6], [Vector3(-0.9, 5.0, -0.6), 1.5], [Vector3(0.6, rise + 2.2, 0.8), 1.3]]:
		var o: OmniLight3D = OmniLight3D.new()
		o.name = "StairLight"
		o.light_color = Color(1.0, 0.72, 0.42)
		o.light_energy = l[1]
		o.omni_range = 6.0
		p.b.add(g, o)
		o.position = l[0]
