// Obrys metodą inverted hull (używany jako next_pass).
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 outline_color : source_color = vec4(0.07, 0.05, 0.1, 1.0);
uniform float outline_width : hint_range(0.0, 0.05) = 0.004;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
