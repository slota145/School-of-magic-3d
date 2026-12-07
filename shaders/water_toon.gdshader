shader_type spatial;
// Kreskówkowa woda: dwie warstwy tekstury płynące w różne strony, poświata przy krawędziach.
// Spadająca woda: flow w osi V, mniejsze alpha.
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform sampler2D water_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 flow_a = vec2(0.03, 0.012);
uniform vec2 flow_b = vec2(-0.02, 0.025);
uniform float alpha : hint_range(0.0, 1.0) = 0.9;
uniform vec4 glow_color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform float glow : hint_range(0.0, 4.0) = 0.35;

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 a = texture(water_texture, uv + TIME * flow_a).rgb;
	vec3 b = texture(water_texture, uv * 1.37 + vec2(0.31, 0.17) + TIME * flow_b).rgb;
	vec3 col = mix(a, b, 0.5) * tint.rgb;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float foam = smoothstep(0.78, 0.9, max(a.r, b.r));  // jasne grzbiety fal
	ALBEDO = col + foam * 0.25;
	EMISSION = glow_color.rgb * glow * (0.4 + fres) + foam * glow_color.rgb * glow * 0.6;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = clamp(alpha + fres * 0.3 + foam * 0.3, 0.0, 1.0);
}
