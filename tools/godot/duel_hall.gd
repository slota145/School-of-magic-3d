extends RefCounted
## Wnętrze klubu pojedynków (build_duel_club.gd): podwyższona scena z runami, schodki, kamienne balustrady,
## kosze ognia w narożnikach sceny, kamienne trybuny z drewnianymi siedziskami po obu stronach.

const Batch: GDScript = preload("res://tools/godot/box_batch.gd")
const STAGE_X: float = 3.0  # scena x -3..3
const STAGE_Z: Vector2 = Vector2(8.7, 26.7)
const STAGE_H: float = 0.8
const STEP_W: float = 3.0
const STEPS: int = 4
const SEAT_X: float = 4.8  # lico trybun (od osi)
const SEAT_Z: Vector2 = Vector2(4.7, 30.7)
const TIERS: int = 5
const TIER_D: float = 1.04
const TIER_H: float = 0.45
const RUNE_COLOR: Color = Color(0.45, 0.85, 1.0)

var b: RefCounted  # dorm_builder.gd
var p: RefCounted  # courtyard_props.gd
var batch: RefCounted


func _init(builder: RefCounted, props: RefCounted) -> void:
	b = builder
	p = props
	batch = Batch.new()
	batch.material("stone", p.mat("stone_plain.png", Color(0.93, 0.89, 0.82)), 1.5)
	batch.material("stage_top", p.mat("flagstone.png", Color(0.95, 0.92, 0.86)), 2.0)
	batch.material("wood", p.mat("wood_planks_dark.png", Color(0.85, 0.7, 0.55)), 1.2)
	batch.material("iron", p.mat("", Color(0.12, 0.11, 0.13)), 1.0)


func build(g: Node3D) -> void:
	_stage(g)
	_bleachers(g, 1.0)
	_bleachers(g, -1.0)
	batch.commit(b, g, "Hall")


func _stage(g: Node3D) -> void:
	var c: float = (STAGE_Z.x + STAGE_Z.y) * 0.5
	var len: float = STAGE_Z.y - STAGE_Z.x
	batch.box("stone", Vector3(0, (STAGE_H - 0.08) * 0.5, c), Vector3(STAGE_X * 2, STAGE_H - 0.08, len))
	batch.box("stage_top", Vector3(0, STAGE_H - 0.04, c), Vector3(STAGE_X * 2 + 0.12, 0.08, len + 0.12))
	batch.box("stone", Vector3(0, 0.06, c), Vector3(STAGE_X * 2 + 0.3, 0.12, len + 0.3))  # cokół
	Batch.collider(b, g, Vector3(0, STAGE_H * 0.5, c), Vector3(STAGE_X * 2, STAGE_H, len))
	var sh: float = STAGE_H / STEPS
	for end in [[STAGE_Z.x, -1.0], [STAGE_Z.y, 1.0]]:
		for k in STEPS:  # stopień k: wysokość (k+1)*sh, od krawędzi sceny na zewnątrz
			var d: float = (STEPS - k) * 0.38
			var z: float = end[0] + end[1] * d * 0.5
			batch.box("stone", Vector3(0, (k + 1) * sh * 0.5, z), Vector3(STEP_W, (k + 1) * sh, d))
			Batch.collider(b, g, Vector3(0, (k + 1) * sh * 0.5, z), Vector3(STEP_W, (k + 1) * sh, d))
		for s in [-1.0, 1.0]:  # policzki schodów z koszami ognia
			var cheek: Vector3 = Vector3(s * (STEP_W * 0.5 + 0.2), 0, end[0] + end[1] * 0.76)
			batch.box("stone", cheek + Vector3(0, 0.55, 0), Vector3(0.4, 1.1, 1.52))
			_brazier(g, Vector3(s * (STEP_W * 0.5 + 0.2), STAGE_H, end[0] - end[1] * 0.25))
	# balustrada sceny z przerwami na schody
	var y: float = STAGE_H
	var e: float = STAGE_X - 0.15
	for s in [-1.0, 1.0]:
		balustrade(Vector3(s * e, y, STAGE_Z.x + 0.15), Vector3(s * e, y, STAGE_Z.y - 0.15), g)
		balustrade(Vector3(s * e, y, STAGE_Z.x + 0.15), Vector3(s * (STEP_W * 0.5 + 0.2), y, STAGE_Z.x + 0.15), g)
		balustrade(Vector3(s * e, y, STAGE_Z.y - 0.15), Vector3(s * (STEP_W * 0.5 + 0.2), y, STAGE_Z.y - 0.15), g)
	for z in [STAGE_Z.x + 3.6, STAGE_Z.y - 3.6]:  # kręgi pojedynkowe
		_circle(g, Vector3(0, STAGE_H + 0.005, z), 5.0)
	_circle(g, Vector3(0, STAGE_H + 0.005, c), 2.6)


## Kamienna balustrada od a do b (ten sam poziom): słupki, tralki, pochwyt, kolizja.
func balustrade(a: Vector3, c: Vector3, g: Node3D, height: float = 0.95) -> void:
	var d: Vector3 = c - a
	var len: float = d.length()
	if len < 0.2:
		return
	var rot: float = atan2(d.x, d.z)
	var dir: Vector3 = d / len
	var mid: Vector3 = (a + c) * 0.5
	batch.box("stone", mid + Vector3(0, 0.08, 0), Vector3(0.28, 0.16, len), rot)
	batch.box("stone", mid + Vector3(0, height - 0.06, 0), Vector3(0.32, 0.12, len + 0.1), rot)
	var posts: int = maxi(1, int(round(len / 2.4)))
	for k in posts + 1:
		batch.box("stone", a + dir * len * k / posts + Vector3(0, height * 0.5, 0), Vector3(0.34, height + 0.08, 0.34), rot)
	var n: int = int(len / 0.26)
	for k in range(1, n):
		var at: Vector3 = a + dir * len * k / n
		batch.cylinder("stone", at + Vector3(0, height * 0.5, 0), 0.06, 0.045, height - 0.24, 6, false)
	Batch.collider(b, g, mid + Vector3(0, height * 0.5, 0), Vector3(0.3, height, len), rot)


## Trybuny po stronie `side` (+1 wschód, -1 zachód): stopnie z kamienia, deski siedzisk, balustrada od przejścia.
func _bleachers(g: Node3D, side: float) -> void:
	var len: float = SEAT_Z.y - SEAT_Z.x
	var c: float = (SEAT_Z.x + SEAT_Z.y) * 0.5
	var wall: float = 10.0
	for k in TIERS:
		var x0: float = SEAT_X + k * TIER_D
		var h: float = (k + 1) * TIER_H
		var cx: float = side * (x0 + wall) * 0.5
		batch.box("stone", Vector3(cx, h * 0.5, c), Vector3(wall - x0, h, len))
		Batch.collider(b, g, Vector3(cx, h * 0.5, c), Vector3(wall - x0, h, len))
		batch.box("wood", Vector3(side * (x0 + 0.3), h + 0.04, c), Vector3(0.5, 0.08, len - 0.2))
	balustrade(Vector3(side * (SEAT_X - 0.25), 0, SEAT_Z.x), Vector3(side * (SEAT_X - 0.25), 0, SEAT_Z.y), g, 1.0)


## Miejsce do siedzenia na trybunie: pozycja korzenia postaci (biodra nad deską) i kierunek patrzenia.
static func seat(side: float, tier: int, z: float) -> Array:
	var x0: float = SEAT_X + tier * TIER_D
	var top: float = (tier + 1) * TIER_H + 0.08
	return [Vector3(side * (x0 + 0.3 - 0.19), top - 0.45, z), Vector3(-side, 0, 0)]


func _brazier(g: Node3D, at: Vector3) -> void:
	batch.box("stone", at + Vector3(0, 0.45, 0), Vector3(0.42, 0.9, 0.42))
	batch.box("stone", at + Vector3(0, 0.93, 0), Vector3(0.56, 0.08, 0.56))
	batch.cylinder("iron", at + Vector3(0, 1.08, 0), 0.12, 0.3, 0.22, 10)
	var fire: Node3D = b.group("Brazier", g)
	fire.position = at + Vector3(0, 1.2, 0)
	var torch: Node = (load("res://scenes/castle/kit/torch_lit.tscn") as PackedScene).instantiate()
	var flame: MeshInstance3D = (torch.get_node("Flame") as MeshInstance3D).duplicate()
	torch.free()
	flame.name = "Flame"
	flame.position = Vector3.ZERO
	flame.scale = Vector3.ONE * 1.6
	b.add(fire, flame)
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	light.light_color = Color(1.0, 0.68, 0.35)
	light.omni_range = 7.0
	light.set_script(load("res://scripts/castle/flickering_light.gd"))
	light.set("base_energy", 1.4)
	light.light_energy = 1.4
	b.add(fire, light)
	light.position = Vector3(0, 0.35, 0)


func _circle(g: Node3D, at: Vector3, size: float) -> void:
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(size, size)
	var m: StandardMaterial3D = p.glow_mat(RUNE_COLOR, "res://assets/textures/duel/duel_circle.png")
	m.albedo_color = Color(RUNE_COLOR, 0.8)
	var mi: MeshInstance3D = p.mesh_node(g, "RuneCircle", quad, m, at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
