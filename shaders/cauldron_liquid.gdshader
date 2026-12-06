shader_type spatial;
// Wywar w kociołku: falująca tafla (mocniej im goręcej), wir po mieszaniu, smugi barwy i połysk.
// Siatka: podzielona płaszczyzna; poza promieniem `radius` piksele są odrzucane.

uniform vec4 color : source_color = vec4(0.25, 0.3, 0.35, 1.0);
uniform float radius = 0.133;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float glow = 0.4;
uniform float spin = 0.0;       // obrót całej tafli (rad), liczony w skrypcie
uniform float twist = 0.0;      // chwilowe skręcenie wiru (rad w środku), po mieszaniu
uniform float wave_amp = 0.006;
uniform float wave_scale = 22.0;
uniform float rim_width = 0.12; // ułamek promienia z jaśniejszą obwódką

varying vec2 local_xz;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

vec2 swirled(vec2 p) {
	float r = length(p) / radius;
	float a = spin + twist * (1.0 - clamp(r, 0.0, 1.0));
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c)) * p;
}

float height(vec2 p) {
	float speed = 0.3 + heat * 1.6;
	vec2 q = swirled(p) * wave_scale;
	float h = fbm(q + vec2(TIME * speed * 0.6, TIME * speed * 0.4)) - 0.5;
	h += 0.5 * (fbm(q * 1.7 - vec2(TIME * speed * 0.5, 0.0)) - 0.5);
	float edge = 1.0 - smoothstep(0.75, 1.0, length(p) / radius); // spokojniej przy ściankach
	return h * wave_amp * (0.35 + heat * 1.4) * edge;
}

void vertex() {
	local_xz = VERTEX.xz;
	float e = 0.004;
	float h = height(VERTEX.xz);
	VERTEX.y += h;
	float hx = height(VERTEX.xz + vec2(e, 0.0)) - h;
	float hz = height(VERTEX.xz + vec2(0.0, e)) - h;
	NORMAL = normalize(vec3(-hx, e, -hz));
}

void fragment() {
	float r = length(local_xz) / radius;
	if (r > 1.0) {
		discard;
	}
	vec2 q = swirled(local_xz) * 9.0;
	float streak = fbm(q + vec2(TIME * 0.05, -TIME * 0.04));
	float swirl_band = 0.5 + 0.5 * sin(atan(local_xz.y, local_xz.x) * 3.0 + r * 10.0 - spin * 2.0 - twist);
	swirl_band = mix(0.5, swirl_band, smoothstep(0.05, 0.45, r)); // bez gwiazdki w środku
	float pattern = clamp(streak * 0.8 + swirl_band * 0.25, 0.0, 1.0);
	vec3 deep = color.rgb * 0.55;
	vec3 light = min(color.rgb * 1.35 + vec3(0.05), vec3(1.0));
	vec3 col = mix(deep, light, pattern);
	float rim = smoothstep(1.0 - rim_width, 1.0, r);
	col = mix(col, light, rim * 0.6);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = col;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	EMISSION = color.rgb * glow * (0.5 + pattern) + vec3(fres * 0.15);
}
