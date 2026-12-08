// Toon dwustronny: siatki z AI mają płaty materiału bez grubości (peleryny) – tył ścianki też rysowany
// (Godot odwraca NORMAL dla tylnej strony przy cull_disabled).
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/toon_body.gdshaderinc"
