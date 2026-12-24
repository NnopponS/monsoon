shader_type spatial;
// Retro-comic procedural surface shader (POSTAL: Brain Damaged x 2004 Thai Flood Noir):
// world-space snapped texels, bold ink plank grooves, cross-hatch grime, 3-step cel shading.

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

	// Snap to crunchy retro texel grid for crisp low-res painted grit
	vec2 quv = floor(uv * 28.0) / 28.0;

	vec3 col = base_color * 1.08;

	// Per-plank tone steps + bold comic ink groove lines + crisp bevel highlight
	if (plank_width > 0.001) {
		float axis = plank_axis < 0.5 ? quv.x : quv.y;
		float across = plank_axis < 0.5 ? quv.y : quv.x;
		float pi = floor(across / plank_width);
		float tone = floor(hash(vec2(pi, 7.0)) * 4.0) / 4.0;
		col *= 0.82 + 0.34 * tone;
		float edge = fract(across / plank_width);
		float ink_g = smoothstep(0.02, 0.08, edge) * smoothstep(0.98, 0.92, edge);
		float hi_e = step(0.08, edge) * (1.0 - step(0.14, edge));
		col *= mix(0.36, 1.0, ink_g);
		col *= 1.0 + hi_e * 0.14;
		// Board-end ink seams + nail dot pairs
		float ef = fract(axis / 2.6);
		float seam = smoothstep(0.0, 0.025, ef) * smoothstep(1.0, 0.975, ef);
		col *= mix(0.45, 1.0, seam);
		float nail_band = step(0.035, ef) * (1.0 - step(0.06, ef));
		float nail_pos = step(0.18, edge) * (1.0 - step(0.26, edge)) + step(0.74, edge) * (1.0 - step(0.82, edge));
		col *= 1.0 - nail_band * min(nail_pos, 1.0) * 0.55;
	}

	// Posterized graphic grain streaks (5 hard comic steps)
	float g = noise(vec2(quv.x * 3.0, quv.y * 32.0)) * noise(vec2(quv.x * 9.0 + 4.0, quv.y * 56.0));
	float g2 = noise(vec2(quv.y * 3.0, quv.x * 32.0));
	float grain = plank_axis < 0.5 ? g : g2;
	grain = floor(grain * 5.0) / 5.0;
	col *= 1.0 - grain_strength * 0.58 + grain_strength * grain * 1.15;

	// Bold graphic weather blotches
	float w = noise(quv * 1.8) * noise(quv * 5.2 + 11.0);
	float w_step = step(0.46, w) * 0.5 + step(0.66, w) * 0.5;
	col *= 1.0 - weathering * w_step * 0.52;

	// Graphic cross-hatch grime near the monsoon waterline
	float damp = smoothstep(0.35, -0.18, wp.y);
	if (damp > 0.05) {
		float hatch_a = step(0.72, fract((quv.x + quv.y) * 9.0));
		float hatch_b = step(0.78, fract((quv.x - quv.y) * 9.0));
		float hatch = clamp(hatch_a + hatch_b, 0.0, 1.0);
		col *= 1.0 - damp * (0.20 + 0.24 * hatch);
		col = mix(col, col * vec3(0.68, 0.92, 0.90), damp * 0.55);
	}

	ALBEDO = col;
	ROUGHNESS = rough + grain * 0.08;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float band = ndl < 0.14 ? 0.22 : (ndl < 0.52 ? 0.62 : 1.08);
	vec3 tint = ndl < 0.14 ? vec3(0.62, 0.92, 0.98) : vec3(1.0);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tint * (band * ATTENUATION * 0.92);
	vec3 h = normalize(LIGHT + VIEW);
	float spec = step(0.92, max(dot(NORMAL, h), 0.0)) * (1.0 - clamp(rough, 0.0, 1.0)) * 0.45;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * ATTENUATION;
}
