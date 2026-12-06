// Kontury na pełny ekran (QuadMesh 2x2 pod kamerą) z bufora głębi; rysowane jako półprzezroczysta
// nakładka (nie czyta koloru ekranu, więc nie gubi płomieni i run). Winieta: shaders/vignette.gdshader.
// Kontur: laplasjan 1/głębokości (zero na płaskich powierzchniach -> brak fałszywych krawędzi).
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.09, 0.06, 0.1, 1.0);
uniform float line_width : hint_range(0.5, 3.0) = 1.2;
uniform float edge_threshold : hint_range(0.001, 0.2) = 0.02;
uniform float line_strength : hint_range(0.0, 1.0) = 0.8;
uniform float fade_distance = 40.0;          // dalej kontury słabną

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float view_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = line_width / VIEWPORT_SIZE;
	float dc = view_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float wc = 1.0 / dc;
	float wl = 1.0 / view_depth(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float wr = 1.0 / view_depth(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float wd = 1.0 / view_depth(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float wu = 1.0 / view_depth(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float lap = (abs(wl + wr - 2.0 * wc) + abs(wu + wd - 2.0 * wc)) / wc;
	float edge = smoothstep(edge_threshold, edge_threshold * 2.0, lap);
	edge *= 1.0 - smoothstep(fade_distance * 0.5, fade_distance, dc);
	ALBEDO = line_color.rgb;
	ALPHA = edge * line_strength;
}
