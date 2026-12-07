shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D woven_cotton : source_color, filter_linear_mipmap, repeat_enable;
void fragment() {
    float cloth = step(.55,UV2.x);
    float skin = step(.22,UV2.x) * (1.0-cloth);
    vec3 cotton = texture(woven_cotton,UV).rgb;
    // Subdued enough to leave the wax-resist ginger sprig legible; its
    // texture coordinates follow the actual skinned mesh, not world space.
    vec3 dyed = COLOR.rgb * mix(vec3(1.), vec3(.72)+.35*cotton,cloth);
    ALBEDO = dyed;
    ROUGHNESS = mix(.87,.75,skin);
    SPECULAR = mix(.14,.19,skin);
}
