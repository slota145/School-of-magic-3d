class_name SpellFx
extends RefCounted
## Wspólne kawałki efektów zaklęć: cząsteczki (billboard, addytywne), ślad na podłożu (Decal),
## wstrząs kamer z grupy "camera_shake" (słabszy z odległością).

const SCORCH: Texture2D = preload("res://assets/textures/fx/scorch.png")

static var _dot: Texture2D


## Miękka kropka (radialny gradient) – tekstura cząsteczek.
static func soft_dot() -> Texture2D:
	if _dot == null:
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		var t: GradientTexture2D = GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_dot = t
	return _dot


## Cząsteczki: `colors` – gradient koloru w czasie życia; `burst` = jednorazowy wybuch.
static func particles(colors: PackedColorArray, amount: int, life: float, size: float,
		speed: Vector2, spread: float = 180.0, gravity: Vector3 = Vector3.ZERO, burst: bool = true,
		additive: bool = true) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = burst
	p.explosiveness = 1.0 if burst else 0.0
	p.emitting = not burst
	p.local_coords = false
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = gravity
	pm.damping_min = 1.0
	pm.damping_max = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var g: Gradient = Gradient.new()
	g.colors = colors
	var off: PackedFloat32Array = PackedFloat32Array()
	for i in colors.size():
		off.append(float(i) / maxf(colors.size() - 1, 1))
	g.offsets = off
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = g
	pm.color_ramp = ramp
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	var ct: CurveTexture = CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	p.process_material = pm
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_dot()
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Jednorazowy wybuch cząsteczek w punkcie (usuwa się sam).
static func burst_at(parent: Node, pos: Vector3, p: GPUParticles3D) -> GPUParticles3D:
	parent.add_child(p)
	p.global_position = pos
	p.restart()
	p.finished.connect(p.queue_free)
	return p


## Wypalony ślad na podłożu pod `pos`; blednie po `life` s.
static func scorch(parent: Node, pos: Vector3, size: float, life: float = 8.0) -> Decal:
	var d: Decal = Decal.new()
	d.texture_albedo = SCORCH
	d.size = Vector3(size, 1.2, size)
	d.cull_mask = 1
	parent.add_child(d)
	d.global_position = pos + Vector3.UP * 0.3
	d.rotation.y = randf() * TAU
	var tw: Tween = d.create_tween()
	tw.tween_interval(life)
	tw.tween_property(d, "modulate:a", 0.0, 2.0)
	tw.tween_callback(d.queue_free)
	return d


## Wstrząs kamer: pełny w `pos`, maleje do 30% na `radius`.
static func shake(tree: SceneTree, pos: Vector3, strength: float, time: float, radius: float = 20.0) -> void:
	for cam in tree.get_nodes_in_group(&"camera_shake"):
		var d: float = (cam as Node3D).global_position.distance_to(pos)
		var k: float = clampf(1.0 - d / radius, 0.3, 1.0)
		cam.shake(strength * k, time)


## Punkt trafienia: cel (get_aim_point) albo to, w co celuje kamera (do `max_dist`).
static func target_point(aim: Node3D, caster: Node, target: Node3D, max_dist: float = 40.0) -> Vector3:
	if target:
		return target.get_aim_point() if target.has_method(&"get_aim_point") else target.global_position
	var from: Vector3 = aim.global_position
	var hit: Dictionary = ray(aim, from, from - aim.global_basis.z * max_dist, caster)
	return from - aim.global_basis.z * max_dist if hit.is_empty() else hit.position


## Promień w świecie `node` (z pominięciem `exclude`, jeśli to ciało); pusty słownik = brak trafienia.
static func ray(node: Node3D, from: Vector3, to: Vector3, exclude: Node = null) -> Dictionary:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	if exclude is CollisionObject3D:
		q.exclude = [(exclude as CollisionObject3D).get_rid()]
	return node.get_world_3d().direct_space_state.intersect_ray(q)


## Podłoże pod punktem (albo sam punkt, gdy nic nie ma niżej niż `depth`). Pomija ciała `skip` (np. cel).
static func ground_below(node: Node3D, p: Vector3, depth: float = 6.0, exclude: Node = null, skip: Node = null) -> Vector3:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.2, p + Vector3.DOWN * depth)
	var ex: Array[RID] = []
	if exclude is CollisionObject3D:
		ex.append((exclude as CollisionObject3D).get_rid())
	for i in 4:
		q.exclude = ex
		var hit: Dictionary = node.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return p
		if skip and (skip == hit.collider or skip.is_ancestor_of(hit.collider)):
			ex.append(hit.rid)
			continue
		return hit.position
	return p


## Najwyższy punkt nad `p` (sufit − margines, najwyżej `height`).
static func sky_above(node: Node3D, p: Vector3, height: float, exclude: Node = null) -> Vector3:
	var hit: Dictionary = ray(node, p + Vector3.UP * 0.3, p + Vector3.UP * height, exclude)
	return p + Vector3.UP * height if hit.is_empty() else hit.position + Vector3.DOWN * 0.15
