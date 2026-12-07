// Liście i trawa: karty z alfą (scissor), cieniowanie cel jak toon.gdshader, kołysanie na wietrze.
// Kolor wierzchołka: RGB mnoży barwę, A = siła kołysania (0 u nasady, 1 na czubku).
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/foliage_common.gdshaderinc"
