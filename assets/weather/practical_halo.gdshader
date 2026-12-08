shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float brilliance : hint_range(0.0, 1.0) = 0.77;
varying vec3 lamp_color;
varying float haze_power;
void vertex() {
    vec3 eye = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    float distance_to_lamp = length(CAMERA_POSITION_WORLD - eye);
    vec2 shape = UV*2.-1.;
    float apparent = UV2.x * mix(.82,1.13,smoothstep(5.,35.,distance_to_lamp));
    VERTEX += (INV_VIEW_MATRIX[0].xyz*shape.x + INV_VIEW_MATRIX[1].xyz*shape.y) * apparent;
    lamp_color = COLOR.rgb;
    haze_power = UV2.y * smoothstep(.8,3.5,distance_to_lamp) * (1.-smoothstep(19.,47.,distance_to_lamp));
}
void fragment() {
    vec2 u = (UV*2.-1.) * vec2(.89,1.);
    float r = dot(u,u);
    // Small warm bloom-like diffusion from the actual emitters; transparency
    // remains depth tested. No screen reads or renderer-specific bloom.
    float halo = (.58*exp(-r*13.)+.17*exp(-r*3.4))*(1.-smoothstep(.44,.98,r));
    ALBEDO = lamp_color.rgb;
    ALPHA = halo*haze_power*brilliance;
}
