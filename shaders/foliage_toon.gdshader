// Liście i trawa: karty z alfą (scissor), cieniowanie cel jak toon.gdshader, kołysanie na wietrze.
// Kolor wierzchołka: RGB mnoży barwę, A = siła kołysania (0 u nasady, 1 na czubku).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
uniform float wind_strength = 0.08;   // przesunięcie czubka (m)
uniform float wind_speed = 1.6;
uniform vec2 wind_dir = vec2(1.0, 0.4);
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.0;
uniform float shade_softness : hint_range(0.0, 0.5) = 0.08;
uniform float shadow_brightness : hint_range(0.0, 1.0) = 0.0;  // dodatkowe światło w cieniu
uniform float fill_light : hint_range(0.0, 0.5) = 0.12;
uniform vec4 rim_color : source_color = vec4(1.0, 0.98, 0.85, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.15;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = TIME * wind_speed + dot(world.xz, vec2(0.31, 0.23));
	float gust = sin(phase) * 0.7 + sin(phase * 2.3 + 1.7) * 0.3;
	vec3 offset = vec3(wind_dir.x, 0.0, wind_dir.y) * gust * wind_strength * COLOR.a;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(offset, 0.0)).xyz;
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	if (tex.a < alpha_cut) {
		discard;
	}
	vec3 col = tex.rgb * albedo_color.rgb * COLOR.rgb;
	ALBEDO = col;
	EMISSION = col * fill_light;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // obie strony karty mają tę samą (zewnętrzną) normalną
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.45, 0.55, ATTENUATION);
	if (!LIGHT_IS_DIRECTIONAL) {
		shadow = (floor(ATTENUATION * 3.0) + smoothstep(0.4, 0.6, fract(ATTENUATION * 3.0))) / 3.0;
	}
	float lit = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndl) * shadow;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (lit + shadow_brightness * (1.0 - lit));
	float rim = smoothstep(0.7, 0.74, 1.0 - dot(NORMAL, VIEW)) * lit;
	SPECULAR_LIGHT += rim * rim_color.rgb * rim_strength * LIGHT_COLOR / PI;
}
