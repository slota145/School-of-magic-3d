// Zasłona magiczna: przezroczysty dysk, który tylko zniekształca obraz za nim (miraż).
// Pierścień rozchodzi się od środka przy otwarciu i słabo pulsuje; trafienia (ripples)
// puszczają falę od punktu uderzenia. Współrzędne dysku: p w [-1,1], środek = 0.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#define MAX_RIPPLES 4

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float age = 0.0;                  // sekundy od rzucenia
uniform float fade = 1.0;                 // 0..1, zanikanie przy zamknięciu
uniform float strength = 0.018;           // przesunięcie UV ekranu
uniform float open_time = 0.35;           // czas rozejścia pierścienia otwarcia
uniform float ring_width = 0.12;
uniform float pulse_period = 0.6;         // słabe pierścienie w trakcie działania
uniform float pulse_strength = 0.35;
uniform float shimmer = 0.25;             // drżenie powietrza (miraż)
uniform float ripple_speed = 2.4;         // promienie dysku / s
uniform float ripple_width = 0.1;
uniform float ripple_life = 0.7;
uniform vec4 ripples[MAX_RIPPLES];        // xy = punkt, z = wiek startu, w = siła
uniform vec3 tint_color : source_color = vec3(0.6, 0.85, 1.0);
uniform float tint = 0.06;                // ledwie widoczny połysk na falach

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
	float edge = 1.0 - smoothstep(0.82, 1.0, r);

	// pierścień otwarcia: od środka do krawędzi
	float t_open = clamp(age / open_time, 0.0, 1.0);
	float wave = band(r - t_open, ring_width) * (1.0 - t_open * 0.6) * step(age, open_time + 0.2);
	// słabe pulsy w trakcie
	float pr = fract(max(age - open_time, 0.0) / pulse_period);
	wave += band(r - pr, ring_width * 1.4) * pulse_strength * (1.0 - pr) * step(open_time, age);
	vec2 offset = dir * wave * sin((r - t_open) * 30.0 + 1.57);

	// drżenie powietrza
	offset += shimmer * vec2(sin(p.y * 13.0 + age * 7.0), cos(p.x * 11.0 - age * 6.0)) * 0.12 * t_open;

	// fale od trafień
	float glow = wave;
	for (int i = 0; i < MAX_RIPPLES; i++) {
		vec4 rp = ripples[i];
		float rel = age - rp.z;
		if (rp.w <= 0.0 || rel < 0.0 || rel > ripple_life) {
			continue;
		}
		vec2 d = p - rp.xy;
		float dl = length(d);
		float front = rel * ripple_speed;
		float amp = rp.w * (1.0 - rel / ripple_life);
		float w = band(dl - front, ripple_width + rel * 0.08) * amp;
		offset += (d / max(dl, 1e-4)) * w * 1.8 * sin((dl - front) * 40.0);
		glow += w;
	}

	vec2 suv = SCREEN_UV + offset * strength * edge * fade;
	vec3 col = textureLod(screen_tex, suv, 0.0).rgb;
	ALBEDO = col + tint_color * glow * tint * fade;
	ALPHA = edge * fade;
}
