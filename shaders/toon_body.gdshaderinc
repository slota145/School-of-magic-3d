// Wspólna treść toon.gdshader i toon_double.gdshader (cel shading + rim light).

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;  // płaska, gdy brak mapy
uniform float normal_strength : hint_range(0.0, 3.0) = 1.0;
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.05;
uniform float shade_softness : hint_range(0.0, 0.5) = 0.04;
uniform float lit_strength : hint_range(0.0, 2.0) = 1.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.72;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;
uniform float point_light_bands : hint_range(1.0, 8.0) = 3.0;
// Wariacja w skali świata (rozbija powtarzalność tekstur); 0 = wyłączone (np. postacie).
uniform sampler2D macro_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float macro_scale = 0.11;               // kafelki szumu na metr
uniform float macro_strength : hint_range(0.0, 1.0) = 0.0;
uniform float grime_height = 0.0;               // wys. ciemnienia ścian przy podłodze (m)
uniform float grime_strength : hint_range(0.0, 1.0) = 0.35;
uniform float vertex_ao_strength : hint_range(0.0, 1.0) = 1.0;  // AO wypalone w kolorach wierzchołków
uniform float fill_light : hint_range(0.0, 0.5) = 0.0;  // światło wypełniające: rozjaśnia cienie

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_tangent;   // baza TBN w przestrzeni widoku, nieznormalizowana
varying vec3 v_binormal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_tangent = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
	// binormal liczony od nowa: wbudowany BINORMAL bywa NaN (znormalizowane zero); NaN -> znak +1
	float sgn = dot(BINORMAL, cross(NORMAL, TANGENT)) < 0.0 ? -1.0 : 1.0;
	v_binormal = (MODELVIEW_MATRIX * vec4(cross(NORMAL, TANGENT) * sgn, 0.0)).xyz;
}

// Mapa normalnych z bezpieczną bazą TBN. Wbudowane NORMAL_MAP normalizuje binormal,
// który przy zdegenerowanych UV (tangent ∥ normalna) jest zerem -> NaN -> czarne piksele,
// które glow rozlewa w przepalone paski (Forward+). Tu taka ściana zostaje bez mapy.
vec3 apply_normal_map(vec3 n, vec2 uv) {
	vec3 t = v_tangent - n * dot(n, v_tangent);
	vec3 b = v_binormal - n * dot(n, v_binormal);
	if (normal_strength <= 0.0 || dot(t, t) < 1e-6 || dot(b, b) < 1e-6) {
		return n;
	}
	vec2 xy = texture(normal_texture, uv).rg * 2.0 - 1.0;
	float z = sqrt(max(0.0, 1.0 - dot(xy, xy)));
	vec3 mapped = normalize(t) * xy.x + normalize(b) * xy.y + n * z;
	return normalize(mix(n, mapped, normal_strength));
}

vec3 triplanar_noise(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(macro_noise, p.zy * macro_scale).rgb * w.x
		+ texture(macro_noise, p.xz * macro_scale).rgb * w.y
		+ texture(macro_noise, p.xy * macro_scale).rgb * w.z;
}

void fragment() {
	vec3 col = texture(albedo_texture, UV).rgb * albedo_color.rgb;
	col *= mix(vec3(1.0), COLOR.rgb, vertex_ao_strength);
	if (macro_strength > 0.0) {
		vec3 n = triplanar_noise(v_world_pos, v_world_normal);
		vec3 n2 = triplanar_noise(v_world_pos * 3.1 + 7.0, v_world_normal);
		float bright = mix(1.0, 0.72 + 0.5 * n.r * (0.7 + 0.6 * n2.r), macro_strength);
		vec3 tint = mix(vec3(1.06, 0.98, 0.9), vec3(0.92, 0.97, 1.04), n.g);  // ciepłe/zimne plamy
		col *= bright * mix(vec3(1.0), tint, macro_strength);
		col *= 1.0 - smoothstep(0.55, 0.9, n.b * n2.b * 1.6) * 0.3 * macro_strength;  // brud
	}
	if (grime_height > 0.0) {
		float vertical = 1.0 - abs(v_world_normal.y);
		col *= 1.0 - (1.0 - smoothstep(0.0, grime_height, v_world_pos.y)) * grime_strength * vertical;
	}
	ALBEDO = col;
	EMISSION = col * fill_light;
	NORMAL = apply_normal_map(NORMAL, UV);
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
