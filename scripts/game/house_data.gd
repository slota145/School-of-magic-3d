class_name HouseData
extends Resource
## Dom uczniów (drużyna): nazwa, kolor szat, opis.

@export var id: StringName
@export var display_name: String
@export var robe_color: Color = Color.WHITE
@export_multiline var description: String
## Krótka cecha domu (ekran wyboru).
@export var trait_text: String
## Tekstura stroju ucznia (obszycia w kolorze domu), `assets/models/student/variants/`.
@export var robe_texture: Texture2D
## Herb domu (`assets/textures/ui/houses/`).
@export var emblem: Texture2D
## Postać ucznia domu (GLB z AI, szkielet rig_student): chłopak / dziewczyna.
@export var body_boy: PackedScene
@export var body_girl: PackedScene


func body(type: StringName) -> PackedScene:
	return body_girl if type == &"girl" and body_girl else body_boy
