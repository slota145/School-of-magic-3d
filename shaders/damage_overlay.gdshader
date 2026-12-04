// Nakładka obrażeń: czerwony puls na brzegach ekranu (hurt) i odbarwienie przy ogłuszeniu (stun).
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 hurt_color : source_color = vec4(0.75, 0.05, 0.04, 1.0);
uniform float hurt = 0.0;          // 0..1
uniform float stun = 0.0;          // 0..1
uniform float inner : hint_range(0.0, 1.0) = 0.42;
uniform float outer : hint_range(0.0, 1.5) = 0.85;

void fragment() {
	vec3 col = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(grey) * 0.75, stun);
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	float edge = smoothstep(inner, outer, d);
	col = mix(col, hurt_color.rgb, edge * hurt * 0.65);
	COLOR = vec4(col, 1.0);
}
