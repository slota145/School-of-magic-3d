class_name CometStrike
extends Node3D
## Kometa: ognisty meteor pojawia się w rozbłysku wysoko nad celem (pod sufitem), spada ukośnie
## z ognistym ogonem i wybucha: kula ognia, iskry, dym, fala uderzeniowa, ślad, mocny wstrząs.
## Trafia i odpycha wszystko w promieniu.

signal exploded(position: Vector3, count: int)

@export var height: float = 14.0
@export var back_offset: float = 5.0  # meteor nadlatuje zza rzucającego
@export var fall_time: float = 0.75
@export var hit_radius: float = 3.2
@export var push_force: float = 14.0
@export var core_color: Color = Color(1.0, 0.75, 0.35)
@export var fire_color: Color = Color(1.0, 0.45, 0.12)
@export var flash_energy: float = 12.0
@export var flash_range: float = 18.0
@export var shake_strength: float = 0.35
@export var scorch_size: float = 3.4
@export var wave_shader: Shader = preload("res://shaders/push_wave.gdshader")

var spell: SpellData
var caster: CollisionObject3D
var point: Vector3

var _start: Vector3
var _age: float = 0.0
var _done: bool = false
var _head: Node3D
var _trail: GPUParticles3D
var _light: OmniLight3D


func setup(p_spell: SpellData, p_caster: CollisionObject3D, aim: Node3D, origin: Vector3, target: Node3D) -> void:
	spell = p_spell
	caster = p_caster
	point = SpellFx.ground_below(self, SpellFx.target_point(aim, caster, target), 3.0, caster, target)
	var back: Vector3 = Vector3(aim.global_basis.z.x, 0.0, aim.global_basis.z.z).normalized()
	_start = SpellFx.sky_above(self, point + back * back_offset, height, caster)
	global_position = _start
	_build()
	SpellFlash.spawn(get_parent(), origin, fire_color, 3.0, 3.0, 0.3)
	SpellFlash.spawn(get_parent(), _start, core_color, 8.0, 10.0, 0.5)
	SpellFx.burst_at(get_parent(), _start, SpellFx.particles(
		PackedColorArray([Color(1, 0.9, 0.6, 1), Color(fire_color, 0.6), Color(fire_color, 0)]), 30, 0.5, 0.25, Vector2(2, 5)))


func _build() -> void:
	_head = Node3D.new()
	add_child(_head)
	var core: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.95, 0.8)
	mat.emission_enabled = true
	mat.emission = core_color
	mat.emission_energy_multiplier = 6.0
	sphere.material = mat
	core.mesh = sphere
	_head.add_child(core)
	var glow: GPUParticles3D = SpellFx.particles(PackedColorArray([Color(core_color, 0.9), Color(fire_color, 0.5), Color(fire_color, 0)]),
		12, 0.25, 1.1, Vector2.ZERO, 0.0, Vector3.ZERO, false)
	glow.local_coords = true
	_head.add_child(glow)
	_trail = SpellFx.particles(PackedColorArray([Color(1, 0.85, 0.5, 1), Color(fire_color, 0.9), Color(0.5, 0.12, 0.05, 0.5), Color(0.15, 0.12, 0.12, 0)]),
		140, 0.7, 0.7, Vector2(0.2, 0.8), 180.0, Vector3(0, 0.8, 0), false)
	_head.add_child(_trail)
	_light = OmniLight3D.new()
	_light.light_color = fire_color
	_light.light_energy = 5.0
	_light.omni_range = 9.0
	_light.shadow_enabled = true
	_head.add_child(_light)


func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var t: float = minf(_age / fall_time, 1.0)
	_head.global_position = _start.lerp(point + Vector3.UP * 0.2, t * t)
	if t >= 1.0:
		_explode()


func _explode() -> void:
	_done = true
	var parent: Node = get_parent()
	var p: Vector3 = point
	_trail.emitting = false
	_head.get_child(0).visible = false
	_head.get_child(1).emitting = false
	_light.visible = false
	SpellFlash.spawn(parent, p + Vector3.UP * 1.0, fire_color, flash_energy, flash_range, 0.9, true)
	SpellFx.burst_at(parent, p + Vector3.UP * 0.4, SpellFx.particles(
		PackedColorArray([Color(1, 0.8, 0.45, 0.7), Color(fire_color, 0.6), Color(0.6, 0.15, 0.05, 0.35), Color(0.3, 0.08, 0.04, 0)]),
		45, 0.9, 1.0, Vector2(3, 7), 75.0, Vector3(0, 1.5, 0)))
	SpellFx.burst_at(parent, p + Vector3.UP * 0.2, SpellFx.particles(
		PackedColorArray([Color(1, 0.9, 0.5, 1), Color(fire_color, 1), Color(fire_color, 0)]),
		70, 1.1, 0.08, Vector2(5, 11), 65.0, Vector3(0, -9, 0)))
	SpellFx.burst_at(parent, p + Vector3.UP * 0.5, SpellFx.particles(
		PackedColorArray([Color(0.2, 0.18, 0.17, 0.0), Color(0.18, 0.16, 0.15, 0.55), Color(0.15, 0.14, 0.14, 0.0)]),
		26, 2.4, 1.6, Vector2(0.6, 2.0), 80.0, Vector3(0, 0.7, 0), true, false))
	_shockwave(p + Vector3.UP * 0.15)
	SpellFx.scorch(parent, p, scorch_size, 12.0)
	SpellFx.shake(get_tree(), p, shake_strength, 0.7, 30.0)
	var n: int = SpellArea.affect(spell, caster, self, p + Vector3.UP * 0.8, hit_radius, push_force)
	exploded.emit(p, n)
	get_tree().create_timer(2.6).timeout.connect(queue_free)


## Pozioma fala zniekształcenia rozchodząca się od wybuchu.
func _shockwave(p: Vector3) -> void:
	var quad: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.orientation = PlaneMesh.FACE_Y
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = wave_shader
	mat.set_shader_parameter("tint_color", core_color)
	qm.material = mat
	quad.mesh = qm
	add_child(quad)
	quad.global_position = p
	quad.scale = Vector3.ONE * 0.5
	var tw: Tween = quad.create_tween().set_parallel()
	tw.tween_property(quad, "scale", Vector3.ONE * hit_radius * 3.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.55)
	tw.chain().tween_callback(quad.queue_free)
