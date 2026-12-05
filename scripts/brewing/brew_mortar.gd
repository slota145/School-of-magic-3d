class_name BrewMortar
extends StationItem
## Moździerz: przyjmuje składniki do misy (`zone`), tłuczek je rozdrabnia (`pound`), a przeniesiony
## nad kociołek wsypuje zawartość. Po każdym przeniesieniu wraca na swoje miejsce.

signal contents_changed(count: int)

@export var zone: DropZone
@export var model: Node3D
## Kopczyk proszku (skalowany wg ilości utłuczonej zawartości).
@export var powder: MeshInstance3D
@export var contents_root: Node3D
## Przyrost rozdrobnienia na jedno pełne uderzenie (dzielony między składniki).
@export var grind_per_hit: float = 0.2
@export var max_powder_scale: float = 1.0
@export var pour_angle_deg: float = 115.0

var _contents: Array[PickableIngredient] = []
var _home: Transform3D
var _model_scale: Vector3
var _busy: bool = false
var _powder_mat: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	collision_layer = 1 << 4
	collision_mask = 0
	_home = global_transform
	_model_scale = model.scale
	zone.item_received.connect(_on_item_received)
	_powder_mat = StandardMaterial3D.new()
	_powder_mat.roughness = 1.0
	powder.material_override = _powder_mat
	_update_powder()


func grab(_item_parent: Node3D) -> StationItem:
	return null if _busy else self


func release(landing: Dictionary) -> void:
	var cauldron_zone: DropZone = landing.zone
	if cauldron_zone and cauldron_zone != zone:
		cauldron_zone.receive(self)
	else:
		_go_home(0.35)


func excluded_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid(), zone.get_rid()]
	for body in find_children("*", "CollisionObject3D", true, false):
		rids.append((body as CollisionObject3D).get_rid())
	return rids


func hover_text() -> String:
	if _contents.is_empty():
		return "Moździerz (pusty) – wrzuć składnik, utłucz tłuczkiem"
	var names: PackedStringArray = []
	for item in _contents:
		names.append(item.ingredient.display_name)
	return "Moździerz: %s, utłuczone %d%% – przenieś nad kociołek, by wsypać" % [", ".join(names), roundi(fineness() * 100.0)]


func is_empty() -> bool:
	return _contents.is_empty()


## Średnie rozdrobnienie zawartości.
func fineness() -> float:
	if _contents.is_empty():
		return 0.0
	var sum: float = 0.0
	for item in _contents:
		sum += item.fineness
	return sum / _contents.size()


## Uderzenie tłuczkiem o sile 0..1.
func pound(strength: float) -> void:
	_squash(0.05 * strength)
	if _contents.is_empty():
		return
	var gain: float = grind_per_hit * strength / sqrt(float(_contents.size()))
	for item in _contents:
		item.set_fineness(item.fineness + gain)
	_update_powder()


## Wsypuje zawartość do kociołka (animacja przechylenia), potem wraca na miejsce.
func pour_into(cauldron: BrewCauldron, above: Vector3) -> void:
	_busy = true
	var target: Transform3D = Transform3D(_home.basis.rotated(Vector3.BACK, deg_to_rad(pour_angle_deg)), above)
	_tween_kill()
	_tween = create_tween()
	_tween.tween_property(self, "global_transform", target, 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		for item in _contents:
			cauldron.add_portion(item.ingredient, item.fineness)
			item.queue_free()
		_contents.clear()
		_update_powder()
		contents_changed.emit(0))
	_tween.tween_interval(0.25)
	_tween.tween_callback(_go_home.bind(0.5))


func _on_item_received(item: StationItem) -> void:
	var ing: PickableIngredient = item as PickableIngredient
	if ing == null:
		return
	ing.set_pickable(false)
	var bottom: Vector3 = zone.surface_point(zone.global_position)
	var spot: Vector3 = bottom + Vector3(randf_range(-0.015, 0.015), 0.0, randf_range(-0.015, 0.015))
	ing.landed.connect(func() -> void: ing.reparent(contents_root), CONNECT_ONE_SHOT)
	ing.drop_to(spot)
	_contents.append(ing)
	_update_powder()
	contents_changed.emit(_contents.size())


func _go_home(time: float) -> void:
	_tween_kill()
	_tween = create_tween()
	_tween.tween_property(self, "global_transform", _home, time).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: _busy = false)


func _update_powder() -> void:
	var amount: float = 0.0
	var color: Color = Color.BLACK
	for item in _contents:
		amount += item.fineness
		color += item.ingredient.color * item.fineness
	powder.visible = amount > 0.01
	if powder.visible:
		_powder_mat.albedo_color = (color / amount).lerp(Color(0.85, 0.8, 0.7), 0.25)
		var s: float = clampf(sqrt(amount), 0.0, 1.5) * max_powder_scale
		powder.scale = Vector3(s, s, s)


func _squash(amount: float) -> void:
	var t: Tween = create_tween()
	t.tween_property(model, "scale", _model_scale * Vector3(1.0 + amount, 1.0 - amount, 1.0 + amount), 0.05)
	t.tween_property(model, "scale", _model_scale, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _tween_kill() -> void:
	if _tween:
		_tween.kill()
