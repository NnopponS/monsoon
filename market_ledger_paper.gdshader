shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 stock : source_color = vec4(0.7, 0.57, 0.38, 1.0);
uniform float damp = 0.5;

float chip(vec2 p) {
	return fract(sin(dot(p, vec2(43.13, 173.27))) * 26758.419);
}

float wash(vec2 p) {
	vec2 box = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(chip(box), chip(box + vec2(1, 0)), f.x),
		mix(chip(box + vec2(0, 1)), chip(box + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	float margin = min(edge.x, edge.y);
	float fibers = wash(UV * vec2(128.0, 49.0));
	float paper = wash(UV * 32.0) * 0.09 + fibers * 0.055;
	float water = 1.0 - smoothstep(0.006, 0.081 + damp * 0.061, margin + wash(UV * 16.0) * 0.041);
	ALBEDO = stock.rgb * (0.932 + paper - water * damp * 0.22);
	ROUGHNESS = 0.89;
	SPECULAR = 0.14;
}
