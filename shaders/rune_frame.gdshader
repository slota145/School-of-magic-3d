// Świecąca rama z runami na podłodze (PlaneMesh). Runy losowane z hasha komórki.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform vec2 size = vec2(7.0, 4.5);           // rozmiar płaszczyzny w metrach
uniform vec4 rune_color : source_color = vec4(1.0, 0.78, 0.35, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.0;
uniform float line_width = 0.025;
uniform float band_outer = 0.12;              // odległość od krawędzi: linia zewnętrzna
uniform float band_inner = 0.55;              // linia wewnętrzna
uniform float cell = 0.34;                    // szerokość znaku runicznego

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float rune(vec2 q, float id) {
	// q w [0,1]^2; 3–4 kreski z puli 8
	vec2 s[16] = vec2[](vec2(0.5, 0.1), vec2(0.5, 0.9), vec2(0.2, 0.2), vec2(0.8, 0.8), vec2(0.8, 0.2), vec2(0.2, 0.8),
		vec2(0.2, 0.5), vec2(0.8, 0.5), vec2(0.5, 0.9), vec2(0.8, 0.6), vec2(0.5, 0.1), vec2(0.2, 0.4),
		vec2(0.2, 0.1), vec2(0.2, 0.9), vec2(0.8, 0.1), vec2(0.8, 0.9));
	float d = seg(q, s[0], s[1]);
	for (int i = 1; i < 8; i++) {
		if (hash(id * 7.31 + float(i)) > 0.55) {
			d = min(d, seg(q, s[i * 2], s[i * 2 + 1]));
		}
	}
	return d;
}

void fragment() {
	vec2 p = UV * size;
	vec2 e = min(p, size - p);
	float d = min(e.x, e.y);
	float along = e.x < e.y ? (p.x < size.x * 0.5 ? p.y : size.y * 2.0 + size.x - p.y) : (p.y < size.y * 0.5 ? size.y + p.x : size.y * 3.0 + size.x * 2.0 - p.x);
	float lines = min(abs(d - band_outer), abs(d - band_inner));
	float g = 1.0 - smoothstep(line_width, line_width * 1.8, lines);
	float band_h = band_inner - band_outer;
	if (d > band_outer + 0.08 && d < band_inner - 0.08 && min(e.x, e.y) < max(e.x, e.y) - band_inner) {
		float id = floor(along / cell);
		vec2 q = vec2(fract(along / cell), (d - band_outer - 0.08) / (band_h - 0.16));
		float r = rune(vec2(0.15 + q.x * 0.7, q.y), id);
		g = max(g, 1.0 - smoothstep(0.06, 0.1, r * 0.9));
	}
	float pulse = 0.75 + 0.25 * sin(TIME * 1.4 - along * 0.6);
	ALBEDO = rune_color.rgb * g * intensity * pulse;
}
