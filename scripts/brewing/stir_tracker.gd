class_name StirTracker
extends RefCounted
## Rozpoznaje mieszanie na żywo z pozycji łyżki w kociołku (dysk o promieniu 1, y w stronę gracza):
## pełny obrót wokół środka → "CW"/"CCW" (zgodnie / przeciwnie do wskazówek zegara, widok z góry),
## proste pociągnięcie zakończone zawróceniem → kierunek jak w zaklęciach ("E", "NW"…).

## Minimalna odległość od środka, by ruch liczył się do obrotu.
var circle_min_radius: float = 0.3
## Minimalna długość prostego pociągnięcia (w promieniach).
var min_sweep: float = 0.9
## Przemieszczenie / droga – poniżej tego pociągnięcie jest za krzywe.
var min_straightness: float = 0.75

var _last: Vector2
var _has_last: bool = false
var _angle_acc: float = 0.0
var _sweep_start: Vector2
var _sweep_path: float = 0.0
var _sweep_dir: Vector2 = Vector2.ZERO


func reset(pos: Vector2) -> void:
	_last = pos
	_has_last = true
	_angle_acc = 0.0
	_start_sweep(pos)


## Nowa pozycja łyżki; zwraca rozpoznane ruchy (zwykle 0 lub 1).
func feed(pos: Vector2) -> PackedStringArray:
	var out: PackedStringArray = []
	if not _has_last:
		reset(pos)
		return out
	var step: Vector2 = pos - _last
	if step.length() < 0.0001:
		return out
	if _last.length() > circle_min_radius and pos.length() > circle_min_radius:
		_angle_acc += _last.angle_to(pos)  # y w dół: dodatni kąt = zgodnie z zegarem
		if absf(_angle_acc) >= TAU:
			out.append("CW" if _angle_acc > 0.0 else "CCW")
			_angle_acc -= signf(_angle_acc) * TAU
			_start_sweep(pos)  # obrót to nie pociągnięcie
	var dir: Vector2 = step.normalized()
	if _sweep_dir != Vector2.ZERO and dir.dot(_sweep_dir) < -0.3:  # zawrócenie
		var token: String = _close_sweep()
		if token != "":
			out.append(token)
		_start_sweep(_last)
	_sweep_path += step.length()
	var disp: Vector2 = pos - _sweep_start
	if disp.length() > 0.05:
		_sweep_dir = disp.normalized()
	_last = pos
	return out


## Koniec mieszania (puszczenie łyżki): domyka ostatnie pociągnięcie.
func finish() -> PackedStringArray:
	var token: String = _close_sweep()
	_has_last = false
	return PackedStringArray([token]) if token != "" else PackedStringArray()


func _close_sweep() -> String:
	var disp: Vector2 = _last - _sweep_start
	if disp.length() < min_sweep or disp.length() < _sweep_path * min_straightness:
		return ""
	return StrokeRecognizer.direction_of(disp)


func _start_sweep(pos: Vector2) -> void:
	_sweep_start = pos
	_sweep_path = 0.0
	_sweep_dir = Vector2.ZERO
