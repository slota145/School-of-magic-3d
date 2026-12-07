class_name WandLight
extends Node3D
## Świetlik: jasne światło na końcu różdżki (z cieniami), świeci, dopóki różdżka jest w dłoni.
## Ponowne rzucenie gasi je (przełącznik). `duration` > 0 – gaśnie samo po czasie.

@export var duration: float = 0.0
@export var color: Color = Color(0.85, 0.92, 1.0)
@export var light_energy: float = 1.9
@export var light_range: float = 9.0
@export var core_radius: float = 0.035
@export var fade_time: float = 0.35

var caster: Node3D
var holder: WandHolder

var _light: OmniLight3D
var _age: float = 0.0
var _out: bool = false


func setup(spell: SpellData, p_caster: CollisionObject3D, _aim: Node3D, origin: Vector3, _target: Node3D) -> void:
	caster = p_caster
	if spell and spell.duration > 0.0:
		duration = spell.duration
	for other in get_tree().get_nodes_in_group(&"wand_light"):
		if other.caster == caster and not other._out:  # „nox” – rzucone ponownie gasi
			other.dismiss()
			_out = true
			queue_free()
			return
	add_to_group(&"wand_light")
	SpellFlash.spawn(get_parent(), origin, color, 4.0, 4.0, 0.35)
	holder = _find_holder(caster)
	var tip: Node3D = _find_tip(caster)
	if tip:
		reparent(tip, false)  # jedzie razem z końcem różdżki
		position = Vector3.ZERO
	else:
		global_position = origin
	_build()


func _build() -> void:
	var core: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = core_radius
	sphere.height = core_radius * 2.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 8.0
	sphere.material = mat
	core.mesh = sphere
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)
	var halo: GPUParticles3D = SpellFx.particles(PackedColorArray([Color(color, 0.0), Color(color, 0.45), Color(color, 0.0)]),
		4, 0.8, 0.35, Vector2.ZERO, 0.0, Vector3.ZERO, false)
	halo.local_coords = true
	add_child(halo)
	var motes: GPUParticles3D = SpellFx.particles(PackedColorArray([Color(1, 1, 1, 0.9), Color(color, 0.6), Color(color, 0.0)]),
		14, 0.9, 0.03, Vector2(0.03, 0.15), 180.0, Vector3(0, 0.05, 0), false)
	add_child(motes)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = light_range
	_light.shadow_enabled = true
	_light.light_energy = 0.0
	add_child(_light)
	create_tween().tween_property(_light, "light_energy", light_energy, fade_time)
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _out:
		return
	_age += delta
	var put_away: bool = holder != null and not holder.drawn
	if (duration > 0.0 and _age > duration) or put_away or not is_instance_valid(caster):
		dismiss()
		return
	_light.light_energy = light_energy * (0.94 + 0.06 * sin(_age * 11.0) * sin(_age * 3.7))


## Gaszenie: ponowne rzucenie, schowanie różdżki albo koniec czasu.
func dismiss() -> void:
	if _out:
		return
	_out = true
	remove_from_group(&"wand_light")
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(_light, "light_energy", 0.0, fade_time)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, fade_time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


func is_lit() -> bool:
	return not _out


static func _find_tip(root: Node) -> Node3D:
	for n in root.get_tree().get_nodes_in_group(&"wand_tip"):
		if root.is_ancestor_of(n):
			return n as Node3D
	return null


static func _find_holder(root: Node) -> WandHolder:
	for n in root.find_children("*", "Node", true, false):
		if n is WandHolder:
			return n
	return null
