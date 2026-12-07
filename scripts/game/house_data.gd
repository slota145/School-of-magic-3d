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
