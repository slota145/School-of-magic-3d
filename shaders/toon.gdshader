// Cel shading: twarde przejście światło/cień + rim light.
shader_type spatial;

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.05;
uniform float shade_softness : hint_range(0.0, 0.5) = 0.04;
uniform float lit_strength : hint_range(0.0, 2.0) = 1.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.72;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;
uniform float point_light_bands : hint_range(1.0, 8.0) = 3.0;

void fragment() {
	ALBEDO = texture(albedo_texture, UV).rgb * albedo_color.rgb;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.45, 0.55, ATTENUATION);
	if (!LIGHT_IS_DIRECTIONAL) {
		// światła punktowe: zanik w kilku twardych pasmach (styl cel)
		float b = ATTENUATION * point_light_bands;
		shadow = (floor(b) + smoothstep(0.4, 0.6, fract(b))) / point_light_bands;
	}
	float lit = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndl) * shadow;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * lit_strength;
	float rim = smoothstep(rim_amount - 0.02, rim_amount + 0.02, 1.0 - dot(NORMAL, VIEW)) * lit;
	SPECULAR_LIGHT += rim * rim_color.rgb * rim_strength * LIGHT_COLOR / PI;
}
