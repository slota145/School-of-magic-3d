class_name InventoryGrid
extends GridContainer
## Siatka ekwipunku: przedmioty zgrupowane w stosy (ta sama rzecz = jedno pole z liczbą),
## pola puste dopełniają siatkę. Mikstury: ikonka z PotionRecipe.icon (data/potions/<id>.tres).

@export var slots: int = 24
@export var potions_dir: String = "res://data/potions"

var _slots: Array[InventorySlot] = []


func _ready() -> void:
	if columns <= 1:
		columns = 6
	add_theme_constant_override(&"h_separation", 10)
	add_theme_constant_override(&"v_separation", 10)
	for i in slots:
		var s: InventorySlot = InventorySlot.new()
		add_child(s)
		_slots.append(s)


func slot(i: int) -> InventorySlot:
	return _slots[i]


## Wypełnia siatkę z listy mikstur (Inventory.potions: {id, name, quality}).
func refresh(potions: Array[Dictionary]) -> void:
	var stacks: Array[Dictionary] = stack(potions)
	for i in _slots.size():
		if i < stacks.size():
			var st: Dictionary = stacks[i]
			_slots[i].set_item(st.name, _icon(st.id), st.count, st.qualities)
		else:
			_slots[i].set_item("", null, 0)


## Stosy: {id, name, count, qualities (malejąco)} w kolejności pierwszego zdobycia.
static func stack(potions: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_id: Dictionary = {}
	for p in potions:
		if not by_id.has(p.id):
			by_id[p.id] = {"id": p.id, "name": p.name, "count": 0, "qualities": PackedFloat32Array()}
			out.append(by_id[p.id])
		var st: Dictionary = by_id[p.id]
		st.count += 1
		st.qualities.append(p.quality)
	for st in out:
		var q: PackedFloat32Array = st.qualities
		q.sort()
		q.reverse()
		st.qualities = q
	return out


func _icon(id: Variant) -> Texture2D:
	var path: String = potions_dir.path_join(String(id) + ".tres")
	if not ResourceLoader.exists(path):
		return null
	var r: PotionRecipe = load(path) as PotionRecipe
	return r.icon if r else null
