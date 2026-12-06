// Płomień cel-shaded: proceduralny kształt łzy w twardych pasmach koloru,
// billboard obracany tylko wokół osi Y. Dla QuadMesh 1x1.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.95, 0.7, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.68, 0.2, 1.0);
uniform vec4 outer_color : source_color = vec4(0.95, 0.32, 0.08, 1.0);
uniform float brightness : hint_range(0.5, 4.0) = 1.6;
uniform float speed : hint_range(0.0, 5.0) = 1.5;
uniform float wobble : hint_range(0.0, 0.5) = 0.18;

varying float v_seed;

float hash(float n) { return fract(sin(n) * 43758.5453); }

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	vec3 cam_x = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 cam_z = cross(cam_x, up);
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 bb = mat4(vec4(cam_x * sc.x, 0.0), vec4(up * sc.y, 0.0), vec4(cam_z * sc.z, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	v_seed = dot(MODEL_MATRIX[3].xyz, vec3(1.37, 7.11, 3.71));
}

void fragment() {
	float t = 1.0 - UV.y; // 0 = dół, 1 = czubek
	float tm = TIME * speed + v_seed;
	float x = UV.x * 2.0 - 1.0;
	x += (noise(t * 3.0 - tm * 2.0) - 0.5) * wobble * 2.0 * t;
	float flick = 0.85 + 0.15 * noise(tm * 3.0);
	t /= flick;
	float width = pow(max(1.0 - t, 0.0), 0.7) * sqrt(clamp(t * 4.0, 0.0, 1.0)) * 0.9;
	float d = abs(x) / max(width, 0.001);
	if (d > 1.0 || t > 1.0) {
		discard;
	}
	vec3 col = outer_color.rgb;
	if (d < 0.68 && t < 0.78) col = mid_color.rgb;
	if (d < 0.36 && t < 0.5) col = core_color.rgb;
	ALBEDO = col * brightness;
}
