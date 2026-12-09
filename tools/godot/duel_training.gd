extends RefCounted
## Wyposażenie sali treningowej obok klubu pojedynków (build_duel_club.gd): kukły z działkiem na piłki,
## tarcze na sztalugach, bele siana, rama z wahadłami, kółka na łańcuchach, stojak na różdżki, krąg runiczny.
## Sala: wnętrze x -10..10, z Z0..Z0+16, wys. 7.

const Batch: GDScript = preload("res://tools/godot/box_batch.gd")
const DUMMY: String = "res://scenes/training/training_dummy.tscn"

var b: RefCounted
var p: RefCounted
var batch: RefCounted
var z0: float


func _init(builder: RefCounted, props: RefCounted, start_z: float) -> void:
	b = builder
	p = props
	z0 = start_z
	batch = Batch.new()
	batch.material("wood", p.mat("wood_planks_dark.png", Color(0.85, 0.7, 0.55)), 1.2)
	batch.material("hay", p.mat("res://assets/textures/duel/hay.png"), 1.6)
	batch.material("iron", p.mat("", Color(0.16, 0.15, 0.17)), 1.0)
	batch.material("leather", p.mat("", Color(0.42, 0.26, 0.16)), 1.0)


func build(g: Node3D) -> void:
	for x in [-5.0, 0.0, 5.0]:  # kukły z działkiem (E włącza strzelanie)
		b.place(g, DUMMY, Vector3(x, 0, z0 + 13.2), 180.0)
	var circle: PlaneMesh = PlaneMesh.new()  # krąg runiczny do ćwiczeń
	circle.size = Vector2(5.5, 5.5)
	var glow: StandardMaterial3D = p.glow_mat(Color(1.0, 0.78, 0.4, 0.75), "res://assets/textures/duel/duel_circle.png")
	p.mesh_node(g, "RuneCircle", circle, glow, Vector3(0, 0.01, z0 + 7.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hay(Vector3(-8.6, 0, z0 + 1.6), 0.0)
	_hay(Vector3(-8.6, 0, z0 + 14.4), 0.0)
	_hay(Vector3(8.6, 0, z0 + 14.4), PI)
	for z in [z0 + 4.0, z0 + 7.5]:
		_target(g, Vector3(9.0, 0, z), -PI * 0.5)
	_pendulums(g, Vector3(4.5, 0, z0 + 9.5))
	for z in [z0 + 5.0, z0 + 6.5, z0 + 8.0, z0 + 9.5]:
		_ring(g, Vector3(-8.3, 0, z))
	_rack(Vector3(-3.0, 0, z0 + 0.45))
	for e in [["bench", Vector3(6.5, 0, z0 + 0.5), 0.0], ["chest", Vector3(9.2, 0, z0 + 11.5), -90.0],
			["training_dummy", Vector3(-9.0, 0, z0 + 11.0), 90.0], ["training_dummy", Vector3(-9.1, 0, z0 + 3.4), 80.0]]:
		b.place(g, e[0], e[1], e[2])
	batch.commit(b, g, "Training")


## Stos bel siana (2 + 1) przy ścianie.
func _hay(at: Vector3, rot: float) -> void:
	var bale: Vector3 = Vector3(1.2, 0.55, 0.7)
	var dir: Vector3 = Vector3(0, 0, 1).rotated(Vector3.UP, rot)
	for e in [[-0.75, 0.0], [0.75, 0.0], [0.0, 1.0], [-0.75, 0.0, 0.8]]:
		var off: Vector3 = dir * e[0] + Vector3(0.8 if e.size() > 2 else 0.0, bale.y * (e[1] + 0.5), 0)
		batch.box("hay", at + off, Vector3(bale.z, bale.y, bale.x), rot)


## Tarcza na sztaludze, lico w kierunku `rot` (0 = +Z).
func _target(g: Node3D, at: Vector3, rot: float) -> void:
	var fwd: Vector3 = Vector3(sin(rot), 0, cos(rot))
	var side: Vector3 = fwd.cross(Vector3.UP)
	for s in [-1.0, 1.0]:
		batch.box("wood", at + side * s * 0.45 + Vector3(0, 0.85, 0), Vector3(0.07, 1.7, 0.07), rot)
	batch.box("wood", at - fwd * 0.45 + Vector3(0, 0.8, 0), Vector3(0.07, 1.6, 0.07), rot)
	batch.box("wood", at + Vector3(0, 0.55, 0) + fwd * 0.05, Vector3(1.0, 0.06, 0.08), rot)
	var face: QuadMesh = QuadMesh.new()
	face.size = Vector2(1.15, 1.15)
	var m: StandardMaterial3D = p.mat("res://assets/textures/duel/target_face.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var mi: MeshInstance3D = p.mesh_node(g, "TargetFace", face, m, at + Vector3(0, 1.2, 0) + fwd * 0.1)
	mi.rotation = Vector3(-0.12, rot, 0)
	batch.cylinder("hay", at + Vector3(0, 1.2, 0) + fwd * 0.04, 0.56, 0.56, 0.1, 20)
	Batch.collider(b, g, at + Vector3(0, 1.0, 0), Vector3(1.1, 2.0, 0.3), rot)


## Rama w kształcie A z trzema wahadłami (kule na łańcuchach), belka wzdłuż Z.
func _pendulums(g: Node3D, at: Vector3) -> void:
	var span: float = 4.0
	for s in [-1.0, 1.0]:
		for lean in [-1.0, 1.0]:
			var leg: Vector3 = at + Vector3(lean * 0.55, 1.4, s * span * 0.5)
			var mi_rot: float = 0.0
			batch.box("wood", leg, Vector3(0.12, 2.85, 0.12), mi_rot)
		batch.box("wood", at + Vector3(0, 1.0, s * span * 0.5), Vector3(1.3, 0.1, 0.1))
	batch.box("wood", at + Vector3(0, 2.85, 0), Vector3(0.16, 0.16, span + 0.3))
	for k in 3:
		var z: float = (k - 1) * 1.2
		batch.cylinder("iron", at + Vector3(0, 2.2, z), 0.015, 0.015, 1.3, 4)
		batch.cylinder("leather", at + Vector3(0, 1.3, z), 0.28, 0.28, 0.5, 14)
	Batch.collider(b, g, at + Vector3(0, 1.4, 0), Vector3(1.3, 2.8, span + 0.3))


## Kółko gimnastyczne na łańcuchu od sklepienia.
func _ring(g: Node3D, at: Vector3) -> void:
	batch.cylinder("iron", at + Vector3(0, 4.6, 0), 0.015, 0.015, 3.0, 4)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.19
	var mi: MeshInstance3D = p.mesh_node(g, "Ring", ring, p.mat("", Color(0.45, 0.2, 0.16)), at + Vector3(0, 2.95, 0))
	mi.rotation.x = PI * 0.5


## Stojak z różdżkami i laskami przy ścianie (z = lico ściany + głębokość).
func _rack(at: Vector3) -> void:
	for x in [-0.8, 0.8]:
		batch.box("wood", at + Vector3(x, 0.6, 0), Vector3(0.08, 1.2, 0.3))
	batch.box("wood", at + Vector3(0, 0.12, 0), Vector3(1.7, 0.06, 0.3))
	batch.box("wood", at + Vector3(0, 0.95, 0), Vector3(1.7, 0.05, 0.08))
	for k in 9:
		var x: float = -0.64 + k * 0.16
		var h: float = 1.05 if k % 3 == 0 else 0.75
		batch.cylinder("wood", at + Vector3(x, 0.15 + h * 0.5, 0.02), 0.018, 0.012, h, 5)
