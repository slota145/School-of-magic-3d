class_name BrewDragController
extends Node
## Mysz na stanowisku warzenia: LPM chwyta StationItem. Przedmiot do przenoszenia unosi się nad blatem,
## znacznik pokazuje miejsce lądowania, puszczenie upuszcza. Narzędzie (tłuczek) dostaje ruch myszy,
## a kursor jest wtedy przechwycony.

signal item_dropped(item: StationItem, zone: DropZone)
## Opis przedmiotu pod kursorem ("" gdy nic).
signal hover_changed(text: String)

@export var camera: Camera3D
## Rodzic nowych składników wyjętych ze słoików.
@export var item_parent: Node3D
@export var marker: Node3D
@export var table_height: float = 0.8
@export var hold_height: float = 0.45
@export var follow_speed: float = 20.0
@export_flags_3d_physics var surface_mask: int = 1
@export_flags_3d_physics var pick_mask: int = 1 << 4
@export_flags_3d_physics var zone_mask: int = 1 << 5
@export var ray_length: float = 10.0

var _held: StationItem
var _tool_cursor: Vector2
var _target: Vector3
var _hover_text: String = ""


func _ready() -> void:
	if marker:
		marker.visible = false


func is_holding() -> bool:
	return _held != null


func _unhandled_input(event: InputEvent) -> void:
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm and _held and _held.is_tool():
		_held.tool_motion(mm.relative)
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed and _held == null:
		_try_pick(mb.position)
	elif not mb.pressed and _held:
		_release()


func _process(delta: float) -> void:
	if _held == null:
		_update_hover()
		return
	if _held.is_tool():
		return
	var hit: Variant = _mouse_on_plane(get_viewport().get_mouse_position(), table_height + hold_height)
	if hit != null:
		_target = hit
	_held.global_position = _held.global_position.lerp(_target, 1.0 - exp(-follow_speed * delta))
	if marker:
		var landing: Dictionary = _landing(_held.global_position, _held.excluded_rids())
		marker.visible = true
		marker.global_position = landing.point + Vector3.UP * 0.002


func _pick_ray(screen_pos: Vector2) -> Dictionary:
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + camera.project_ray_normal(screen_pos) * ray_length, pick_mask)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	return camera.get_world_3d().direct_space_state.intersect_ray(q)


func _update_hover() -> void:
	var hit: Dictionary = _pick_ray(get_viewport().get_mouse_position())
	var text: String = ""
	if not hit.is_empty() and hit.collider is StationItem:
		text = (hit.collider as StationItem).hover_text()
	if text != _hover_text:
		_hover_text = text
		hover_changed.emit(text)


func _try_pick(screen_pos: Vector2) -> void:
	var hit: Dictionary = _pick_ray(screen_pos)
	if hit.is_empty() or not hit.collider is StationItem:
		return
	var item: StationItem = (hit.collider as StationItem).grab(item_parent)
	if item == null:
		return
	_held = item
	_target = item.global_position
	item.set_held(true)
	if item.is_tool():
		_tool_cursor = screen_pos
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_viewport().set_input_as_handled()


func _release() -> void:
	var item: StationItem = _held
	_held = null
	if item.is_tool():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.warp_mouse(_tool_cursor)
		item.set_held(false)
		return
	item.set_held(false)
	if marker:
		marker.visible = false
	var landing: Dictionary = _landing(item.global_position, item.excluded_rids())
	item.release(landing)
	item_dropped.emit(item, landing.zone)


## Miejsce lądowania pionowo pod punktem: strefa zrzutu (jeśli wyżej) albo powierzchnia.
func _landing(at: Vector3, exclude: Array[RID] = []) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var down: Vector3 = at + Vector3.DOWN * ray_length
	var result: Dictionary = {"point": Vector3(at.x, table_height, at.z), "zone": null}
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, down, surface_mask, exclude)
	var surf: Dictionary = space.intersect_ray(q)
	if not surf.is_empty():
		result.point = surf.position
	q = PhysicsRayQueryParameters3D.create(at, down, zone_mask, exclude)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.hit_from_inside = true
	var z: Dictionary = space.intersect_ray(q)
	if not z.is_empty() and z.collider is DropZone:
		var zone: DropZone = z.collider
		if z.position.y >= result.point.y - 0.001:  # strefa nad powierzchnią (np. wlot nad dnem)
			result.point = zone.surface_point(at)
			result.zone = zone
	return result


func _mouse_on_plane(screen_pos: Vector2, height: float) -> Variant:
	return Plane(Vector3.UP, height).intersects_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
