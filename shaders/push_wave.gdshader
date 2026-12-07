// Fala odepchnięcia / fala uderzeniowa: przezroczysty pierścień, który tylko zniekształca obraz
// (jak zasłona), z lekkim połyskiem na grzbiecie. Quad: p w [-1,1], środek = 0.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float progress = 0.0;            // 0..1 – życie fali
uniform float strength = 0.035;          // przesunięcie UV ekranu
uniform float ring_radius = 0.78;
uniform float ring_width = 0.16;
uniform float inner_fill = 0.25;         // słabe drżenie wewnątrz pierścienia
uniform vec3 tint_color : source_color = vec3(0.7, 0.9, 1.0);
uniform float tint = 0.12;

float band(float x, float w) {
	return exp(-(x * x) / (w * w));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	vec2 dir = p / max(r, 1e-4);
	float fade = 1.0 - smoothstep(0.55, 1.0, progress);
	float ring = band(r - ring_radius, ring_width);
	float inner = (1.0 - smoothstep(0.0, ring_radius, r)) * inner_fill
		* sin(r * 26.0 - TIME * 18.0) * 0.5;
	float wave = ring * sin((r - ring_radius) * 22.0 + 1.57) + inner;
	vec2 suv = SCREEN_UV + dir * wave * strength * fade;
	vec3 col = textureLod(screen_tex, suv, 0.0).rgb;
	ALBEDO = col + tint_color * ring * tint * fade;
	ALPHA = (1.0 - smoothstep(0.9, 1.0, r)) * fade;
}
