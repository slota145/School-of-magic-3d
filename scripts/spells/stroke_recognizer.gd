class_name StrokeRecognizer
extends RefCounted
## Zamienia ślad myszy na sekwencję kierunków (8 kierunków). Czysta logika, bez wejścia.
## Narożniki: uproszczenie Ramer-Douglas-Peucker. Pauza (`split`) rozdziela kreski,
## więc po pauzie ten sam kierunek może się powtórzyć (np. E, E).

## Co 45°, przeciwnie do ruchu wskazówek zegara, od wschodu (ekran: y w dół).
const DIRECTIONS: PackedStringArray = ["E", "NE", "N", "NW", "W", "SW", "S", "SE"]

var min_stroke_length: float = 40.0
var simplify_ratio: float = 0.12  # epsilon RDP jako ułamek rozmiaru gestu
var min_simplify: float = 10.0

var _parts: Array[PackedVector2Array] = []


func begin(start: Vector2 = Vector2.ZERO) -> void:
	_parts = [PackedVector2Array([start])]


func add_point(point: Vector2) -> void:
	_parts[-1].append(point)


## Pauza w ruchu: kolejne punkty tworzą nową część gestu.
func split() -> void:
	var part: PackedVector2Array = _parts[-1]
	if part.size() > 1:
		_parts.append(PackedVector2Array([part[-1]]))


func finish() -> PackedStringArray:
	var epsilon: float = maxf(min_simplify, _gesture_size() * simplify_ratio)
	var result: PackedStringArray = []
	for part in _parts:
		var points: PackedVector2Array = simplify(part, epsilon)
		var part_dirs: PackedStringArray = []
		for i in points.size() - 1:
			var segment: Vector2 = points[i + 1] - points[i]
			if segment.length() < min_stroke_length:
				continue
			var dir: String = direction_of(segment)
			if part_dirs.is_empty() or part_dirs[-1] != dir:
				part_dirs.append(dir)
		result.append_array(part_dirs)
	return result


static func direction_of(v: Vector2) -> String:
	var angle: float = atan2(-v.y, v.x)
	return DIRECTIONS[wrapi(roundi(angle / (PI / 4.0)), 0, 8)]


## Ramer-Douglas-Peucker (iteracyjnie).
static func simplify(points: PackedVector2Array, epsilon: float) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var keep: Array[bool] = []
	keep.resize(points.size())
	keep.fill(false)
	keep[0] = true
	keep[-1] = true
	var stack: Array[Vector2i] = [Vector2i(0, points.size() - 1)]
	while not stack.is_empty():
		var r: Vector2i = stack.pop_back()
		var best: int = -1
		var best_dist: float = epsilon
		for i in range(r.x + 1, r.y):
			var d: float = _dist_to_segment(points[i], points[r.x], points[r.y])
			if d > best_dist:
				best = i
				best_dist = d
		if best >= 0:
			keep[best] = true
			stack.append(Vector2i(r.x, best))
			stack.append(Vector2i(best, r.y))
	var out: PackedVector2Array = []
	for i in points.size():
		if keep[i]:
			out.append(points[i])
	return out


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	if ab.length_squared() < 0.0001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _gesture_size() -> float:
	var rect: Rect2 = Rect2(_parts[0][0], Vector2.ZERO)
	for part in _parts:
		for p in part:
			rect = rect.expand(p)
	return maxf(rect.size.x, rect.size.y)
