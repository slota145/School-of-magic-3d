class_name NpcWalker
extends Node
## Spacer NPC tam i z powrotem po ścieżce (Path3D), po prawym pasie względem kierunku ruchu.
## Zatrzymuje się, gdy gracz stoi tuż przed nim (albo podczas rozmowy).

@export var npc: Npc
@export var path: Path3D
@export var speed: float = 1.1
## Przesunięcie w prawo od osi ścieżki (mijanie się z idącymi z naprzeciwka).
@export var lane: float = 0.6
## Początek: ułamek długości ścieżki (0..1) i kierunek.
@export_range(0.0, 1.0) var start: float = 0.0
@export var forward: bool = true
@export var stop_radius: float = 1.4
@export var talk_pause: float = 5.0
@export var turn_speed: float = 6.0

var _offset: float = 0.0
var _dir: float = 1.0
var _paused: float = 0.0
var _walking: bool = false


func _ready() -> void:
	_offset = start * path.curve.get_baked_length()
	_dir = 1.0 if forward else -1.0
	npc.top_level = true
	npc.talked.connect(func() -> void: _paused = talk_pause)


func _physics_process(delta: float) -> void:
	var curve: Curve3D = path.curve
	var length: float = curve.get_baked_length()
	var ahead: Vector3 = _point(_offset + _dir * 0.5)
	var here: Vector3 = _point(_offset)
	var dir: Vector3 = (ahead - here).normalized()
	_paused = maxf(_paused - delta, 0.0)
	var walk: bool = _paused <= 0.0 and not _player_blocks(here, dir)
	if walk != _walking:
		_walking = walk
		npc.set_base_animation(&"basic/walk" if walk else &"basic/idle")
	if walk:
		_offset += _dir * speed * delta
		if _offset >= length or _offset <= 0.0:  # koniec ścieżki: zawracamy
			_offset = clampf(_offset, 0.0, length)
			_dir = -_dir
		var right: Vector3 = dir.cross(Vector3.UP)
		npc.global_position = _point(_offset) + right * lane
		var yaw: float = atan2(dir.x, dir.z)
		npc.global_rotation.y = lerp_angle(npc.global_rotation.y, yaw, minf(turn_speed * delta, 1.0))


func _point(offset: float) -> Vector3:
	var c: Curve3D = path.curve
	return path.global_transform * c.sample_baked(clampf(offset, 0.0, c.get_baked_length()))


func _player_blocks(here: Vector3, dir: Vector3) -> bool:
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var d: Vector3 = player.global_position - npc.global_position
	d.y = 0.0
	return d.length() < stop_radius and d.normalized().dot(dir) > 0.2
