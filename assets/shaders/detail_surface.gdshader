shader_type spatial;
// Retro-modern hand-painted surface shader (POSTAL: Brain Damaged x 2004 Thai Flood Noir):
// crunchy low-res texel grit, bevel edge-wear, wet sheen, readable half-Lambert wrap lighting.

uniform vec3 base_color : source_color = vec3(0.45, 0.34, 0.22);
uniform float plank_width = 0.22;      // meters per plank; 0 = no plank grooves
uniform float grain_strength = 0.35;   // streak contrast along the plank
uniform float weathering = 0.25;       // dark blotches / wear
uniform float plank_axis = 1.0;        // 0 = grooves along x, 1 = along z, 2 = vertical boards
uniform float rough = 0.8;

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv;
	float vert = abs(wn.y);
	if (vert > 0.6) uv = wp.xz;
	else if (abs(wn.x) > abs(wn.z)) uv = wp.zy;
	else uv = wp.xy;

	// Crunchy retro texel grid without heavy muddy blockiness
	vec2 quv = floor(uv * 32.0) / 32.0;

	vec3 col = base_color * 1.24;

	// Per-plank hand-painted tones + soft baked AO seams + bright chipped edge highlights
	if (plank_width > 0.001) {
		float axis = plank_axis < 0.5 ? quv.x : quv.y;
		float across = plank_axis < 0.5 ? quv.y : quv.x;
		float pi = floor(across / plank_width);
		float tone = hash(vec2(pi, 7.0));
		col *= 0.88 + 0.26 * tone;
		float edge = fract(across / plank_width);
		float seam_ao = smoothstep(0.015, 0.075, edge) * smoothstep(0.985, 0.925, edge);
		float chip_hi = step(0.075, edge) * (1.0 - step(0.125, edge));
		col *= mix(0.56, 1.0, seam_ao);
		col *= 1.0 + chip_hi * 0.16;
		float ef = fract(axis / 2.6);
		float end_seam = smoothstep(0.0, 0.024, ef) * smoothstep(1.0, 0.976, ef);
		col *= mix(0.62, 1.0, end_seam);
		float nail_band = step(0.035, ef) * (1.0 - step(0.06, ef));
		float nail_pos = step(0.18, edge) * (1.0 - step(0.25, edge)) + step(0.75, edge) * (1.0 - step(0.82, edge));
		col *= 1.0 - nail_band * min(nail_pos, 1.0) * 0.38;
	}

	// Painterly brush grain streaks
	float g = noise(vec2(quv.x * 3.2, quv.y * 28.0)) * 0.6 + noise(vec2(quv.x * 8.5 + 4.0, quv.y * 52.0)) * 0.4;
	float g2 = noise(vec2(quv.y * 3.2, quv.x * 28.0)) * 0.6 + noise(vec2(quv.y * 8.5 + 4.0, quv.x * 52.0)) * 0.4;
	float grain = plank_axis < 0.5 ? g : g2;
	col *= 1.0 - grain_strength * 0.34 + grain_strength * grain * 0.72;

	// Chipped-paint / weathered blotches (subtle, preserves readability)
	float w = noise(quv * 1.9) * noise(quv * 5.0 + 11.0);
	float chip = smoothstep(0.42, 0.68, w);
	col *= 1.0 - weathering * chip * 0.32;

	// Damp monsoon waterline moss & wet sheen
	float damp = smoothstep(0.40, -0.18, wp.y);
	float wet_mask = 0.0;
	if (damp > 0.04) {
		col = mix(col, col * vec3(0.76, 0.96, 0.92), damp * 0.42);
		wet_mask = damp * 0.55;
	}
	if (rough < 0.65) {
		wet_mask = max(wet_mask, (0.65 - rough) * 0.9);
	}

	ALBEDO = col;
	ROUGHNESS = clamp(rough + grain * 0.06 - wet_mask * 0.25, 0.20, 0.96);
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float wrap = clamp(ndl * 0.65 + 0.35, 0.0, 1.0);
	float shade = mix(0.42, 1.12, wrap);
	vec3 shadow_fill = mix(vec3(0.68, 0.86, 0.96), vec3(1.04, 1.00, 0.95), smoothstep(0.10, 0.75, wrap));
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * shadow_fill * (shade * ATTENUATION * 0.94);
	vec3 h = normalize(LIGHT + VIEW);
	float shininess = mix(42.0, 12.0, clamp(rough, 0.0, 1.0));
	float spec = pow(max(dot(NORMAL, h), 0.0), shininess) * (1.0 - clamp(rough, 0.0, 0.92)) * 0.42;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * ATTENUATION;
}
