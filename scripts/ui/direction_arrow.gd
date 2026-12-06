class_name DirectionArrow
extends Control
## Rysuje strzałkę kierunku kreski (StrokeRecognizer.DIRECTIONS, np. "N", "SE").

const SCREEN_ANGLES: Dictionary = {
	"E": 0.0, "SE": 45.0, "S": 90.0, "SW": 135.0,
	"W": 180.0, "NW": -135.0, "N": -90.0, "NE": -45.0,
}

@export var direction: String = "N":
	set(value):
		direction = value
		queue_redraw()
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
@export var thickness: float = 4.0


func _init() -> void:
	custom_minimum_size = Vector2(36, 36)


func _draw() -> void:
	if not SCREEN_ANGLES.has(direction):
		return
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.4
	var dir: Vector2 = Vector2.from_angle(deg_to_rad(SCREEN_ANGLES[direction]))
	var side: Vector2 = dir.orthogonal()
	var tip: Vector2 = center + dir * radius
	var head_base: Vector2 = tip - dir * radius * 0.7
	draw_line(center - dir * radius, head_base, color, thickness, true)
	draw_colored_polygon(PackedVector2Array([
		tip, head_base + side * radius * 0.5, head_base - side * radius * 0.5,
	]), color)
