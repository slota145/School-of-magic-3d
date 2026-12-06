class_name MagicShield
extends Area3D
## Zasłona magiczna: dysk przed rzucającym (zwrócony jak kamera) na krótki czas.
## Blokuje obiekty z grupy "projectile" (nie własne): piłki odbija, pociski rozbija.
## Wygląd: shaders/shield_distortion.gdshader (fale od punktu uderzenia).

signal blocked(position: Vector3, projectile: Node3D)
signal expired

const MAX_RIPPLES: int = 4

@export var duration: float = 2.0
@export var distance: float = 1.1
@export var height: float = 1.2
@export var radius: float = 1.0
@export var close_time: float = 0.2
@export var bounce_damping: float = 0.7
@export var mesh: MeshInstance3D
@export var shape: CollisionShape3D
@export_group("Błyski")
@export var flash_color: Color = Color(0.55, 0.85, 1.0)
@export var open_flash_energy: float = 2.5
@export var hit_flash_energy: float = 4.0
@export var flash_range: float = 5.0
@export var flash_time: float = 0.35

var caster: Node3D
var aim: Node3D

var _material: ShaderMaterial
var _age: float = 0.0
var _closing: bool = false
var _ripples: PackedVector4Array = PackedVector4Array()
var _next_ripple: int = 0


func _ready() -> void:
	add_to_group(&"magic_shield")
	_material = mesh.get_active_material(0) as ShaderMaterial
	_material = _material.duplicate()
	mesh.material_override = _material
	var quad: QuadMesh = mesh.mesh.duplicate() as QuadMesh
	quad.size = Vector2.ONE * radius * 2.0
	mesh.mesh = quad
	var cyl: CylinderShape3D = shape.shape.duplicate() as CylinderShape3D
	cyl.radius = radius
	shape.shape = cyl
	_ripples.resize(MAX_RIPPLES)
	_ripples.fill(Vector4.ZERO)
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)


func setup(spell: SpellData, p_caster: CollisionObject3D, p_aim: Node3D, _origin: Vector3, _target: Node3D) -> void:
	caster = p_caster
	aim = p_aim
	if spell and spell.duration > 0.0:
		duration = spell.duration
	for other in get_tree().get_nodes_in_group(&"magic_shield"):
		if other != self and other.caster == caster:
			other.dismiss()
	_follow()
	SpellFlash.spawn(get_parent(), global_position, flash_color, open_flash_energy, flash_range, flash_time)


func _physics_process(delta: float) -> void:
	_age += delta
	_material.set_shader_parameter(&"age", _age)
	_follow()
	if not _closing and _age >= duration:
		dismiss()


func dismiss() -> void:
	if _closing:
		return
	_closing = true
	set_deferred(&"monitoring", false)
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void: _material.set_shader_parameter(&"fade", v), 1.0, 0.0, close_time)
	tw.tween_callback(func() -> void:
		expired.emit()
		queue_free())


func is_active() -> bool:
	return not _closing


func _follow() -> void:
	if not is_instance_valid(caster) or aim == null:
		return
	var forward: Vector3 = -aim.global_basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.001 else -caster.global_basis.z
	global_position = caster.global_position + Vector3.UP * height + forward * distance
	look_at(global_position + forward, Vector3.UP)


func _on_hit(node: Node3D) -> void:
	if _closing or not node.is_in_group(&"projectile"):
		return
	if "caster" in node and node.caster == caster:
		return
	var forward: Vector3 = -global_basis.z
	if node is RigidBody3D:
		var body: RigidBody3D = node
		if body.linear_velocity.dot(forward) > 0.0:
			return  # leci od gracza
		body.linear_velocity = body.linear_velocity.bounce(forward) * bounce_damping
		if "spent" in body:
			body.spent = true
	elif node.has_method(&"block"):
		node.block()
	_add_ripple(node.global_position)
	SpellFlash.spawn(get_parent(), node.global_position, flash_color, hit_flash_energy, flash_range, flash_time)
	blocked.emit(node.global_position, node)


func _add_ripple(world_pos: Vector3) -> void:
	var local: Vector3 = to_local(world_pos)
	var p: Vector2 = Vector2(local.x, -local.y) / radius
	p = p.limit_length(0.95)
	_ripples[_next_ripple] = Vector4(p.x, p.y, _age, 1.0)
	_next_ripple = (_next_ripple + 1) % MAX_RIPPLES
	_material.set_shader_parameter(&"ripples", _ripples)
