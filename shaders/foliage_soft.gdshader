// Rośliny przy ziemi (trawa, kwiaty) bez konturów post_cel: przebieg przezroczysty bez zapisu głębi.
// Materiał z render_priority wyższym niż PostCel (rysowane po nakładce konturów); zasłanianie przez
// nieprzezroczyste obiekty działa dzięki testowi głębi.
shader_type spatial;
render_mode cull_disabled, depth_draw_never;

#define SOFT_FOLIAGE
#include "res://shaders/foliage_common.gdshaderinc"
