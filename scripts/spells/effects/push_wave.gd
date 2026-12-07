class_name PushWave
extends Node3D
## Odepchnięcie: przezroczysta fala (zniekształca obraz jak zasłona) leci od różdżki i rośnie;
## po chwili odpycha wszystko przed rzucającym: bryły (impuls), kukły i NPC (push_back), cele zaklęć.

signal pushed(count: int)

@export var travel: float = 5.0
@export var life: float = 0.6
@export var start_size: float = 0.6
@export var end_size: float = 4.2
@export var hit_delay: float = 0.12
@export var hit_reach: float = 4.5
@export var push_force: float = 12.0
@export var shake_strength: float = 0.05
@export var shader: Shader = preload("res://shaders/push_wave.gdshader")

var spell: SpellData
var caster: CollisionObject3D
var direction: Vector3 = Vector3.FORWARD

var _mat: ShaderMaterial
var _origin: Vector3
var _age: float = 0.0


func setup(p_spell: SpellData, p_caster: CollisionObject3D, aim: Node3D, origin: Vector3, target: Node3D) -> void:
	spell = p_spell
	caster = p_caster
	_origin = origin
	var to: Vector3 = SpellFx.target_point(aim, caster, target) - origin
	direction = to.normalized() if to.length() > 0.5 else -aim.global_basis.z
	direction = (direction * Vector3(1, 0.35, 1)).normalized()  # fala płynie raczej poziomo
	global_position = origin
	look_at(origin + direction, Vector3.UP)
	var quad: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	qm.material = _mat
	quad.mesh = qm
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	var dust: GPUParticles3D = SpellFx.particles(PackedColorArray([Color(0.8, 0.9, 1.0, 0.0), Color(0.8, 0.9, 1.0, 0.25), Color(0.8, 0.9, 1.0, 0.0)]),
		28, 0.55, 0.25, Vector2(4.0, 8.0), 25.0)
	SpellFx.burst_at(get_parent(), origin, dust).look_at(origin + direction, Vector3.UP)
	dust.process_material.direction = Vector3(0, 0, -1)
	SpellFx.shake(get_tree(), origin, shake_strength, 0.25)
	get_tree().create_timer(hit_delay).timeout.connect(_push)
	_update(0.0)


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	_update(_age / life)


func _update(t: float) -> void:
	var e: float = 1.0 - pow(1.0 - t, 2.0)
	global_position = _origin + direction * travel * e
	scale = Vector3.ONE * lerpf(start_size, end_size, e)
	_mat.set_shader_parameter("progress", t)


func _push() -> void:
	if not is_inside_tree():
		return
	var center: Vector3 = _origin + direction * hit_reach * 0.5
	var n: int = SpellArea.affect(spell, caster, self, center, hit_reach * 0.55, push_force, direction, spell.base_power * 0.3)
	pushed.emit(n)
