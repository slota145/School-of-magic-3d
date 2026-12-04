class_name SpellFeedback
extends Label
## Krótki komunikat: nazwa rzuconego zaklęcia albo iskry przy błędzie.

@export var show_time: float = 1.2
@export var fail_text: String = "✦ iskry ✦"
@export var fail_color: Color = Color(1.0, 0.7, 0.3)

var _timer: float = 0.0


func _ready() -> void:
	modulate.a = 0.0


func on_spell_cast(spell: SpellData) -> void:
	_show("%s  [%s]" % [spell.display_name, " ".join(spell.sequence)], spell.color)


func on_spell_failed(directions: PackedStringArray) -> void:
	_show("%s  [%s]" % [fail_text, " ".join(directions)], fail_color)


func _show(msg: String, color: Color) -> void:
	text = msg
	add_theme_color_override("font_color", color)
	modulate.a = 1.0
	_timer = show_time


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.3:
			modulate.a = maxf(0.0, _timer / 0.3)
