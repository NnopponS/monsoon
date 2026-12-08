shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float flow : hint_range(0.0, 1.0) = 0.0;
uniform float active_motion : hint_range(0.0, 1.0) = 1.0;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y -= flow * .007;
}

void fragment() {
	// Dark sediment becomes clear downstream bands; fixed ripples hold still
	// in accessibility mode. No reflected viewport, ray tracing or transparency.
	float t = TIME * active_motion;
	vec2 p = world_xz;
	float wave = sin(p.x * 3.1 + .42 * sin(p.y * 4.5) - t * mix(.23, 1.23, flow));
	float long_wave = sin(p.x * 1.21 + p.y * 12.0 + wave * .35 - t * mix(.11, .42, flow));
	float foam = smoothstep(.79,.99,wave * .58 + long_wave * .42);
	float micro = sin(p.x * 13.6 + p.y * 22.3 + wave) * sin(p.x * 21.0 - p.y * 18.4);
	float glaze = smoothstep(-.48, .71, wave*.68 + long_wave*.25 + micro*.12);
	vec3 silt = vec3(.079,.131,.116);
	vec3 runoff = mix(vec3(.052,.157,.167),vec3(.074,.252,.248),glaze);
	vec3 reflection = vec3(.32,.21,.103) * pow(glaze,5.) * COLOR.r*.22;
	ALBEDO = mix(silt * (.76+glaze*.42), runoff, flow) + reflection + foam * vec3(.049,.102,.097) * flow;
	EMISSION = mix(vec3(.007,.015,.017),vec3(.012,.032,.036),flow) + reflection * .42 + foam * flow * vec3(.019,.042,.039);
	ROUGHNESS = mix(.83,.42,flow);
	SPECULAR = .18;
	METALLIC = .0;
}
