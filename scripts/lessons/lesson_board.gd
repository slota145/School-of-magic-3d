class_name LessonBoard
extends Node3D
## Tablica lekcji: kredowy napis i strzałki sekwencji (rysowane w SubViewport, pokazane na Sprite3D).
## Strzałki pojawiają się po kolei; postęp ćwiczeń: X za każde poprawne powtórzenie.

@export var viewport: SubViewport
@export var sprite: Sprite3D
@export var title_label: Label
@export var arrows_box: HBoxContainer
@export var tally_label: Label
@export var chalk_color: Color = Color(0.93, 0.93, 0.88)
@export var arrow_size: float = 190.0
@export var arrow_delay: float = 0.6


func _ready() -> void:
	sprite.texture = viewport.get_texture()
	clear()


func clear() -> void:
	title_label.text = ""
	tally_label.text = ""
	for c in arrows_box.get_children():
		c.queue_free()


## Pisze nazwę zaklęcia i rysuje strzałki jedna po drugiej.
func show_spell(spell: SpellData) -> void:
	clear()
	title_label.text = spell.display_name
	for d in spell.sequence:
		await get_tree().create_timer(arrow_delay).timeout
		var arrow: DirectionArrow = DirectionArrow.new()
		arrow.direction = d
		arrow.color = chalk_color
		arrow.thickness = 14.0
		arrow.custom_minimum_size = Vector2(arrow_size, arrow_size)
		arrows_box.add_child(arrow)
	

func show_progress(count: int, needed: int) -> void:
	tally_label.text = "%s%s" % ["X ".repeat(count), "_ ".repeat(maxi(0, needed - count))]

