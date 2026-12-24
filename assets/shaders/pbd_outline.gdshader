shader_type spatial;
// Inverted-hull comic ink outline shader inspired by POSTAL: Brain Damaged.
// GL Compatibility / WebGL 2 safe; deforms cleanly with Skeleton3D skinning.
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;

uniform vec3 outline_color : source_color = vec3(0.03, 0.05, 0.06);
uniform float outline_width = 0.012;

void vertex() {
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float scale = clamp(dist * 0.14, 0.65, 2.1);
	VERTEX += NORMAL * (outline_width * scale);
}

void fragment() {
	ALBEDO = outline_color;
}
