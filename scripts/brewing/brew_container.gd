class_name BrewContainer
extends StationItem
## Naczynie na stanowisku (moździerz, deska): przyjmuje składniki do strefy `zone`, a przeniesione
## nad kociołek wsypuje zawartość. Po każdym przeniesieniu wraca na swoje miejsce.

signal contents_changed(count: int)

@export var zone: DropZone
@export var model: Node3D
@export var contents_root: Node3D
@export var pour_angle_deg: float = 115.0
## Ile składników mieści (0 = bez limitu); nadmiar spada obok.
@export var capacity: int = 0

var contents: Array[PickableIngredient] = []
var _home: Transform3D
var _model_scale: Vector3
var _busy: bool = false
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform
	_model_scale = model.scale
	zone.item_received.connect(_on_item_received)


func grab(_item_parent: Node3D) -> StationItem:
	return null if _busy else self


func release(landing: Dictionary) -> void:
	var target: DropZone = landing.zone
	if target and target != zone:
		target.receive(self)
	else:
		_go_home(0.35)


func excluded_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid(), zone.get_rid()]
	for body in find_children("*", "CollisionObject3D", true, false):
		rids.append((body as CollisionObject3D).get_rid())
	return rids


func is_empty() -> bool:
	return contents.is_empty()


func content_names() -> String:
	var names: PackedStringArray = []
	for item in contents:
		names.append(item.ingredient.display_name)
	return ", ".join(names)


## Wsypuje zawartość do kociołka (animacja przechylenia), potem wraca na miejsce.
func pour_into(cauldron: BrewCauldron, above: Vector3) -> void:
	_busy = true
	var target: Transform3D = Transform3D(_home.basis.rotated(Vector3.BACK, deg_to_rad(pour_angle_deg)), above)
	_tween_kill()
	_tween = create_tween()
	_tween.tween_property(self, "global_transform", target, 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		for item in contents:
			cauldron.add_portion(item.portion())
			item.queue_free()
		contents.clear()
		_contents_updated())
	_tween.tween_interval(0.25)
	_tween.tween_callback(_go_home.bind(0.5))


## Miejsce w strefie, gdzie ląduje nowy składnik (globalnie).
func _spot_for(_item: PickableIngredient) -> Vector3:
	return zone.surface_point(zone.global_position)


## Po wylądowaniu składnika w naczyniu (np. ułożenie na desce).
func _on_item_settled(_item: PickableIngredient) -> void:
	pass


## Po zmianie zawartości (np. kopczyk proszku).
func _contents_updated() -> void:
	contents_changed.emit(contents.size())


func _on_item_received(item: StationItem) -> void:
	var ing: PickableIngredient = item as PickableIngredient
	if ing == null:
		return
	if capacity > 0 and contents.size() >= capacity:
		ing.drop_to(global_position + global_basis.z * 0.12)
		return
	ing.set_pickable(false)
	ing.landed.connect(func() -> void:
		ing.reparent(contents_root)
		_on_item_settled(ing), CONNECT_ONE_SHOT)
	ing.drop_to(_spot_for(ing))
	contents.append(ing)
	_contents_updated()


func _go_home(time: float) -> void:
	_tween_kill()
	_tween = create_tween()
	_tween.tween_property(self, "global_transform", _home, time).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: _busy = false)


func _squash(amount: float) -> void:
	var t: Tween = create_tween()
	t.tween_property(model, "scale", _model_scale * Vector3(1.0 + amount, 1.0 - amount, 1.0 + amount), 0.05)
	t.tween_property(model, "scale", _model_scale, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _tween_kill() -> void:
	if _tween:
		_tween.kill()
