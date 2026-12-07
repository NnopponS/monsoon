shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec4 stock = texture(grain, UV);
	float i = UV2.x;
	float patina = i < 0.165 ? stock.r : (i < 0.5 ? stock.g : (i < 0.835 ? stock.b : stock.a));
	vec3 pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		pigment = mix(pow((pigment + vec3(0.055)) / 1.055, vec3(2.4)), pigment / 12.92, lessThanEqual(pigment, vec3(0.04045)));
	}
	ALBEDO = pigment * (0.57 + 0.64 * patina);
	ROUGHNESS = i > 0.835 ? 0.42 + 0.32 * patina : 0.90;
	METALLIC = i > 0.835 ? 0.16 : 0.0;
}
