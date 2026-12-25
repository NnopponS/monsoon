shader_type spatial;
// Inverted-hull comic ink outline shader inspired by POSTAL: Brain Damaged.
// GL Compatibility / WebGL 2 safe; deforms cleanly with Skeleton3D skinning.
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;

uniform vec3 outline_color : source_color = vec3(0.05, 0.07, 0.09);
uniform float outline_width = 0.0055;

void vertex() {
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float near_s = clamp(dist * 0.16, 0.55, 1.35);
	float far_fade = 1.0 - smoothstep(18.0, 42.0, dist);
	VERTEX += NORMAL * (outline_width * near_s * far_fade);
}

void fragment() {
	ALBEDO = outline_color;
}
