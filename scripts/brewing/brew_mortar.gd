class_name BrewMortar
extends BrewContainer
## Moździerz: tłuczek rozdrabnia zawartość (`pound`), na dnie rośnie kopczyk proszku.

## Kopczyk proszku (skalowany wg ilości utłuczonej zawartości).
@export var powder: MeshInstance3D
## Przyrost rozdrobnienia na jedno pełne uderzenie (dzielony między składniki).
@export var grind_per_hit: float = 0.2
@export var max_powder_scale: float = 1.0

var _powder_mat: StandardMaterial3D


func _ready() -> void:
	super._ready()
	_powder_mat = StandardMaterial3D.new()
	_powder_mat.roughness = 1.0
	powder.material_override = _powder_mat
	_update_powder()


func hover_text() -> String:
	if contents.is_empty():
		return "Moździerz (pusty) – wrzuć składnik, utłucz tłuczkiem"
	return "Moździerz: %s, utłuczone %d%% – przenieś nad kociołek, by wsypać" % [content_names(), roundi(fineness() * 100.0)]


## Średnie rozdrobnienie zawartości.
func fineness() -> float:
	if contents.is_empty():
		return 0.0
	var sum: float = 0.0
	for item in contents:
		sum += item.fineness
	return sum / contents.size()


## Uderzenie tłuczkiem o sile 0..1.
func pound(strength: float) -> void:
	_squash(0.05 * strength)
	_grind(grind_per_hit * strength)


## Rozcieranie tłuczkiem po dnie: `amount` = ułamek siły pełnego uderzenia.
func rub(amount: float) -> void:
	_grind(grind_per_hit * amount)


func _grind(base_gain: float) -> void:
	if contents.is_empty():
		return
	var gain: float = base_gain / sqrt(float(contents.size()))
	for item in contents:
		item.set_fineness(item.fineness + gain)
	_update_powder()


func _spot_for(_item: PickableIngredient) -> Vector3:
	return zone.surface_point(zone.global_position) + Vector3(randf_range(-0.015, 0.015), 0.0, randf_range(-0.015, 0.015))


func _contents_updated() -> void:
	_update_powder()
	super._contents_updated()


func _update_powder() -> void:
	var amount: float = 0.0
	var color: Color = Color.BLACK
	for item in contents:
		amount += item.fineness
		color += item.ingredient.color * item.fineness
	powder.visible = amount > 0.01
	if powder.visible:
		_powder_mat.albedo_color = (color / amount).lerp(Color(0.85, 0.8, 0.7), 0.25)
		var s: float = clampf(sqrt(amount), 0.0, 1.5) * max_powder_scale
		powder.scale = Vector3(s, s, s)
