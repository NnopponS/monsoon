shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D painted_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Each triangle carries a constant material cell. World-metre UVs stay at the
// same scale on a gate or a street. Explicit derivatives keep wrap seams sharp.
uniform sampler2D river_plates : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
    vec2 grid = vec2(4.0, 2.0);
    vec2 painted_size = vec2(256.0 / 272.0) / grid;
    vec2 atlas_uv = (UV2 + vec2(8.0 / 272.0)) / grid + fract(UV) * painted_size;
    vec3 mark = textureGrad(painted_atlas, atlas_uv, dFdx(UV)*painted_size, dFdy(UV)*painted_size).rgb;
    float water = float(UV2.x < 0.5 && UV2.y > 0.5);
    float wet = float(UV2.x > 2.5 && UV2.y < 0.5);
    ALBEDO = COLOR.rgb * mix(vec3(1.0), mark, 0.78);
    ROUGHNESS = 0.90 - wet*0.34 - water*0.62;
    SPECULAR = 0.32+water*0.28;
    if (UV2.x > 4.5) {
        vec3 enamel = texture(river_plates, UV).rgb;
        ALBEDO = enamel;
        EMISSION = enamel * 0.26;
        ROUGHNESS = 0.51;
    }
}
