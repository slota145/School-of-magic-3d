class_name LiquidVessel
extends StationItem
## Naczynie z płynem (fiolka, butelka, menzurka): LPM – weź (unosi się nad blatem), przytrzymany PPM –
## nalewaj: naczynie się przechyla, a płyn leci pionowo w dół spod dzióbka do tego, co pod nim
## (kociołek, menzurka; obok = strata). Odbiorca ma metody `receive_liquid(ingredient, qty)` i `end_pour()`.
## Puszczone wraca na swoje miejsce. Podklasy: `can_pour`, `_draw_out`, `liquid_color`, `uses_drops`.

signal pouring_changed(pouring: bool)

@export var model: Node3D
## Punkt wylewu (dziecko modelu) – przechyla się razem z nim.
@export var spout: Node3D
@export var stream: PourStream
@export var tilt_deg: float = 105.0
@export var tilt_time: float = 0.3
## Warstwy odbiorników płynu (wlot kociołka, wlot menzurki).
@export_flags_3d_physics var target_mask: int = (1 << 5) | (1 << 6)
@export_flags_3d_physics var surface_mask: int = 1

var _home: Transform3D
var _busy: bool = false
var _tilt: float = 0.0
var _pouring: bool = false
var _receiver: Node
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform


func grab(_item_parent: Node3D) -> StationItem:
	return null if _busy else self


func release(_landing: Dictionary) -> void:
	_set_pouring(false)
	_busy = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "global_transform", _home, 0.35).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: _busy = false)


func is_pouring() -> bool:
	return _pouring


func can_pour() -> bool:
	return true


## Płyn wylany w tej klatce: {IngredientData: ilość w jego jednostkach}.
func _draw_out(_delta: float) -> Dictionary:
	return {}


func liquid_color() -> Color:
	return Color.WHITE


## Krople (każda osobno) zamiast ciągłego strumienia.
func uses_drops() -> bool:
	return false


func _process(delta: float) -> void:
	var want: bool = held and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	_tilt = move_toward(_tilt, 1.0 if want else 0.0, delta / tilt_time)
	if model:
		model.rotation.z = -deg_to_rad(tilt_deg) * ease(_tilt, -1.6)
	_set_pouring(want and _tilt > 0.85 and can_pour())
	if not _pouring:
		return
	var from: Vector3 = spout.global_position
	var hit: Dictionary = _below(from, target_mask, true)
	var receiver: Node = null
	if not hit.is_empty() and hit.collider.get_parent().has_method(&"receive_liquid"):
		receiver = hit.collider.get_parent()
	if receiver != _receiver:
		_end_receiver()
		_receiver = receiver
	var to: Vector3 = hit.position if not hit.is_empty() else _floor_point(from)
	var out: Dictionary = _draw_out(delta)
	if uses_drops():
		for ing in out:
			stream.drop(from, to, liquid_color())
	else:
		stream.flow(from, to, liquid_color())
	if _receiver:
		for ing in out:
			_receiver.receive_liquid(ing, out[ing])


func _set_pouring(value: bool) -> void:
	if value == _pouring:
		return
	_pouring = value
	if not value:
		_end_receiver()
		if stream:
			stream.stop()
	pouring_changed.emit(value)


func _end_receiver() -> void:
	if _receiver:
		_receiver.end_pour()
	_receiver = null


func _below(from: Vector3, mask: int, areas: bool) -> Dictionary:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, mask, excluded_rids())
	q.collide_with_areas = areas
	q.collide_with_bodies = not areas
	q.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(q)


func _floor_point(from: Vector3) -> Vector3:
	var hit: Dictionary = _below(from, surface_mask, false)
	return hit.position if not hit.is_empty() else from + Vector3.DOWN * 0.5


func excluded_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	for a in find_children("*", "CollisionObject3D", true, false):
		rids.append((a as CollisionObject3D).get_rid())
	return rids
