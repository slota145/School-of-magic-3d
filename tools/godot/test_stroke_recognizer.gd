# Test StrokeRecognizer na sztucznych gestach (szum + zaokrąglone narożniki).
# Użycie: godot --headless -s tools/godot/test_stroke_recognizer.gd
extends SceneTree

const VEC: Dictionary = {"E": Vector2(1, 0), "NE": Vector2(1, -1), "N": Vector2(0, -1), "NW": Vector2(-1, -1),
	"W": Vector2(-1, 0), "SW": Vector2(-1, 1), "S": Vector2(0, 1), "SE": Vector2(1, 1)}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fails: int = 0


func _init() -> void:
	_rng.seed = 7
	_case("jedna kreska", [["E", 150]], "E")
	_case("krótka kreska", [["N", 60]], "N")
	_case("tam i z powrotem", [["N", 150], ["S", 150]], "N,S")
	_case("L", [["S", 160], ["E", 120]], "S,E")
	_case("trójkąt", [["NE", 140], ["SE", 140], ["W", 200]], "NE,SE,W")
	_case("zygzak 4", [["SW", 120], ["E", 120], ["SW", 120], ["E", 120]], "SW,E,SW,E")
	_case("5 kresek", [["N", 120], ["SE", 120], ["W", 120], ["NE", 120], ["S", 120]], "N,SE,W,NE,S")
	_case("pochylona E (20°)", [["E", 150, 20.0]], "E")
	_case("pochylona NE (30°)", [["E", 150, 30.0]], "NE")
	_case("mały ogonek ignorowany", [["E", 150], ["N", 15]], "E")
	_case_split("pauza: E, E", [["E", 120]], [["E", 120]], "E,E")
	_case("bez ruchu", [], "")
	# prostota kresek (płynność na lekcji)
	var clean: float = _straightness([["E", 240], ["S", 240]])
	var skew: float = _straightness([["E", 240, 18], ["S", 240, 18]])
	_check_bool("prosty gest > 0.85 (%.2f)" % clean, clean > 0.85)
	_check_bool("krzywy kąt obniża prostotę (%.2f < %.2f)" % [skew, clean], skew < clean - 0.2)
	var r: StrokeRecognizer = StrokeRecognizer.new()
	r.begin()
	for i in 60:  # falująca kreska w prawo
		r.add_point(Vector2(i * 4.0, sin(i * 0.35) * 14.0))
	r.finish()
	_check_bool("falowanie obniża prostotę (%.2f)" % r.last_straightness, r.last_straightness < clean - 0.15)
	print("STROKE_TESTS ", "OK" if _fails == 0 else "FAILED %d" % _fails)
	quit(1 if _fails else 0)


func _path(strokes: Array, start: Vector2) -> PackedVector2Array:
	var pts: PackedVector2Array = [start]
	for s in strokes:
		var dir: Vector2 = (VEC[s[0]] as Vector2).normalized()
		if s.size() > 2:
			dir = dir.rotated(-deg_to_rad(s[2]))
		var steps: int = int(s[1] / 4.0)
		for i in steps:
			pts.append(pts[-1] + dir * 4.0)
	# zaokrąglenie narożników (średnia krocząca) + drżenie ręki
	var out: PackedVector2Array = []
	for i in pts.size():
		var acc: Vector2 = Vector2.ZERO
		var n: int = 0
		for j in range(maxi(0, i - 3), mini(pts.size(), i + 4)):
			acc += pts[j]
			n += 1
		out.append(acc / n + Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2)))
	return out


func _straightness(strokes: Array) -> float:
	var r: StrokeRecognizer = StrokeRecognizer.new()
	r.begin()
	for p in _path(strokes, Vector2.ZERO):
		r.add_point(p)
	r.finish()
	return r.last_straightness


func _check_bool(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
		print("FAIL ", name)


func _case(name: String, strokes: Array, expected: String) -> void:
	var r: StrokeRecognizer = StrokeRecognizer.new()
	r.begin()
	for p in _path(strokes, Vector2.ZERO):
		r.add_point(p)
	_check(name, ",".join(r.finish()), expected)


func _case_split(name: String, a: Array, b: Array, expected: String) -> void:
	var r: StrokeRecognizer = StrokeRecognizer.new()
	r.begin()
	var pa: PackedVector2Array = _path(a, Vector2.ZERO)
	for p in pa:
		r.add_point(p)
	r.split()
	for p in _path(b, pa[-1]):
		r.add_point(p)
	_check(name, ",".join(r.finish()), expected)


func _check(name: String, got: String, expected: String) -> void:
	if got != expected:
		_fails += 1
		print("FAIL %s: oczekiwano [%s], jest [%s]" % [name, expected, got])
