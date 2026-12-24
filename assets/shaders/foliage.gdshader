shader_type spatial;
// Retro-comic 3-tone foliage clusters inspired by POSTAL: Brain Damaged.
render_mode cull_disabled;

varying vec3 wp;
varying vec3 tint;

float hsh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.55); }
float noise2(vec2 p) {
	vec2 d = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hsh(d), hsh(d + vec2(1.0, 0.0)), f.x), mix(hsh(d + vec2(0.0, 1.0)), hsh(d + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR.rgb;
}

void fragment() {
	// Crisp quantized leaf-cluster texels
	vec2 uv = floor((wp.xz * 3.0 + wp.yy * 1.5) * 6.0) / 6.0;
	float n = noise2(uv) * 0.65 + noise2(uv * 2.8) * 0.35;
	float step_n = n < 0.33 ? 0.56 : (n < 0.68 ? 1.0 : 1.32);
	float ink_edge = step(0.16, n) * (1.0 - step(0.21, n));
	vec3 col = tint * step_n * (1.0 - ink_edge * 0.55);
	float fleck = step(0.84, noise2(uv * 5.5 + 13.0));
	col += tint * fleck * 0.28;
	ALBEDO = col;
	ROUGHNESS = 0.88;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float band = ndl < 0.16 ? 0.26 : (ndl < 0.54 ? 0.68 : 1.08);
	vec3 sh_tint = ndl < 0.16 ? vec3(0.60, 0.90, 0.96) : vec3(1.0);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * sh_tint * (band * ATTENUATION * 0.9);
}
