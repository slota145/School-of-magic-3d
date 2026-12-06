@tool
class_name BakeOnlyLight
extends DirectionalLight3D
## Światło widoczne tylko w edytorze (do wypalania LightmapGI); w grze wyłączone,
## bo świeci już inne, takie samo światło (np. słońce sali zaklęć).


func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = false
