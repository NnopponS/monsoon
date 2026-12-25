shader_type spatial;
// Retro-modern stylized puffy foliage shader (POSTAL: Brain Damaged x 2004 Thai Flood Noir).
render_mode cull_disabled;

varying vec3 wp;
varying vec3 wn;
varying vec3 tint;

float hsh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.55); }
float noise2(vec2 p) {
	vec2 d = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hsh(d), hsh(d + vec2(1.0, 0.0)), f.x), mix(hsh(d + vec2(0.0, 1.0)), hsh(d + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec4 world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float sway = sin(TIME * 1.8 + world_pos.x * 0.7 + world_pos.z * 0.5) * 0.05 * clamp(VERTEX.y * 0.5, 0.0, 1.0);
	VERTEX.x += sway;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tint = COLOR.rgb;
}

void fragment() {
	vec2 uv = floor((wp.xz * 2.8 + wp.yy * 1.6) * 7.0) / 7.0;
	float n = noise2(uv) * 0.62 + noise2(uv * 2.7) * 0.38;
	float up = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 deep = tint * vec3(0.42, 0.64, 0.68);
	vec3 mid = tint * vec3(0.95, 1.15, 0.88);
	vec3 crown = tint * vec3(1.28, 1.48, 0.96);
	vec3 col = mix(deep, mid, smoothstep(0.18, 0.62, n));
	col = mix(col, crown, smoothstep(0.55, 0.92, up * 0.65 + n * 0.35));
	float fleck = smoothstep(0.76, 0.92, noise2(uv * 4.8 + 13.0));
	col += vec3(0.10, 0.16, 0.08) * fleck * up;
	ALBEDO = col;
	ROUGHNESS = 0.82;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float wrap = clamp(ndl * 0.60 + 0.40, 0.0, 1.0);
	float shade = mix(0.44, 1.14, wrap);
	vec3 sh_tint = mix(vec3(0.64, 0.90, 0.96), vec3(1.04, 1.02, 0.92), wrap);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0) * 0.24;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * (sh_tint * shade + rim) * (ATTENUATION * 0.92);
}
