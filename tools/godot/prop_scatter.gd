class_name PropScatter
extends RefCounted
## Losowe rozmieszczanie drobnych rekwizytów na prostokącie (XZ) bez nakładania się.
## Zwraca listę {name, pos: Vector3, rot: float (stopnie)} – do użycia w skryptach budujących sceny.


## rect: obszar w XZ (position = x,z; size = szer., głęb.), y: wysokość powierzchni.
## items: nazwy do losowania, weights: opcjonalne wagi (ta sama długość).
static func scatter(rng: RandomNumberGenerator, rect: Rect2, y: float, items: Array, count: int,
		min_dist: float = 0.25, avoid: Array = [], weights: Array = [], max_rot: float = 180.0) -> Array:
	var out: Array = []
	var tries: int = 0
	while out.size() < count and tries < count * 40:
		tries += 1
		var p: Vector2 = rect.position + Vector2(rng.randf() * rect.size.x, rng.randf() * rect.size.y)
		if _blocked(p, avoid) or _too_close(p, out, min_dist):
			continue
		out.append({"name": _pick(rng, items, weights), "pos": Vector3(p.x, y, p.y), "rot": rng.randf_range(-max_rot, max_rot)})
	return out


static func _pick(rng: RandomNumberGenerator, items: Array, weights: Array) -> String:
	if weights.size() != items.size():
		return items[rng.randi() % items.size()]
	var total: float = 0.0
	for w in weights:
		total += w
	var r: float = rng.randf() * total
	for i in items.size():
		r -= weights[i]
		if r <= 0.0:
			return items[i]
	return items[-1]


static func _blocked(p: Vector2, avoid: Array) -> bool:
	for a in avoid:
		if (a as Rect2).has_point(p):
			return true
	return false


static func _too_close(p: Vector2, placed: Array, min_dist: float) -> bool:
	for e in placed:
		var q: Vector3 = e["pos"]
		if p.distance_to(Vector2(q.x, q.z)) < min_dist:
			return true
	return false
