// Winieta: przyciemnienie brzegów obrazu (ColorRect na całym ekranie).
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.08, 0.04, 0.03, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.45;
uniform float inner : hint_range(0.0, 1.0) = 0.35;
uniform float outer : hint_range(0.0, 1.5) = 0.9;

void fragment() {
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	COLOR = vec4(tint.rgb, smoothstep(inner, outer, d) * strength);
}
