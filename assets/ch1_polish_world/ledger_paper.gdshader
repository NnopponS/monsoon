shader_type spatial;
uniform sampler2D spread : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec2 page_uv;
varying float page_top;
void vertex() {
	// Plane projection over the authored two page tops only; their original
	// UV is for wood grain. Facing +Z from the camera, -X reads left to right.
	page_uv=vec2((.235-VERTEX.x)/.370,(3.345-VERTEX.z)/.25);
	page_top=step(.75,NORMAL.y);
}
void fragment() {
	vec3 sheet=texture(spread,page_uv).rgb;
	ALBEDO=mix(vec3(.46,.44,.35),sheet,page_top);
	ROUGHNESS=.97;SPECULAR=.14;
}
