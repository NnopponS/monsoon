shader_type spatial;
// Procedural micro-detail for village surfaces: planks, grain, grooves, weathering.
// World-space projection keeps density identical across every mesh size.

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
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// pick projection plane by dominant normal axis
	vec2 uv;
	float vert = abs(wn.y);
	if (vert > 0.6) uv = wp.xz;
	else if (abs(wn.x) > abs(wn.z)) uv = wp.zy;
	else uv = wp.xy;

	vec3 col = base_color;

	// per-plank tone variation + groove lines
	if (plank_width > 0.001) {
		float axis = plank_axis < 0.5 ? uv.x : (plank_axis < 1.5 ? uv.y : uv.y);
		float across = plank_axis < 0.5 ? uv.y : uv.x;
		float pi = floor(across / plank_width);
		float tone = hash(vec2(pi, 7.0));
		col *= 0.88 + 0.24 * tone;
		float edge = fract(across / plank_width);
		float groove = smoothstep(0.0, 0.06, edge) * smoothstep(1.0, 0.94, edge);
		col *= 0.68 + 0.32 * groove;
		// board-end seams every few meters along the plank
		float seam = smoothstep(0.0, 0.02, fract(axis / 2.6)) * smoothstep(1.0, 0.98, fract(axis / 2.6));
		col *= 0.82 + 0.18 * seam;
	}

	// long grain streaks
	float g = noise(vec2(uv.x * 3.0, uv.y * 34.0)) * noise(vec2(uv.x * 9.0 + 4.0, uv.y * 60.0));
	float g2 = noise(vec2(uv.y * 3.0, uv.x * 34.0));
	float grain = plank_axis < 0.5 ? g : g2;
	col *= 1.0 - grain_strength * 0.5 + grain_strength * grain;

	// weather blotches and edge darkening
	float w = noise(uv * 1.7) * noise(uv * 5.3 + 11.0);
	col *= 1.0 - weathering * smoothstep(0.55, 0.95, w) * 0.6;

	// damp lower regions (monsoon waterline grime)
	float damp = smoothstep(0.4, -0.2, wp.y);
	col *= 1.0 - damp * 0.22;
	col = mix(col, col * vec3(0.82, 0.9, 0.86), damp * 0.5);

	ALBEDO = col;
	ROUGHNESS = rough + grain * 0.1;
}
