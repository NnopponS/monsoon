shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Geometry still supplies one world-space UV and one material slot per face.
// The PBR control atlas is linear data, not a colour image: R=tone, G=roughness,
// B=height. No cubemap, screen readback, parallax loop, or mesh draw is added.
uniform sampler2D painted_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D river_plates : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D surface_channels : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform bool use_surface_channels = false;
varying vec2 absolute_ground_xz;

void vertex() {
    absolute_ground_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
    vec2 grid = vec2(4.0, 2.0);
    if (UV2.x > 4.5) {
        vec3 enamel = texture(river_plates, UV).rgb;
        ALBEDO = enamel;
        EMISSION = enamel * 0.26;
        ROUGHNESS = 0.51;
        SPECULAR = 0.32;
    } else {
        vec2 edge = fract(UV);
        vec2 ux = dFdx(UV);
        vec2 uy = dFdy(UV);
        vec2 painted_size = vec2(256.0 / 272.0) / grid;
        vec2 atlas_uv = (UV2 + vec2(8.0 / 272.0)) / grid + edge * painted_size;
        vec3 mark = textureGrad(painted_atlas, atlas_uv, ux * painted_size, uy * painted_size).rgb;

        float water = float(UV2.x < 0.5 && UV2.y > 0.5);
        float wood = float(UV2.x > 0.5 && UV2.x < 1.5 && UV2.y < 0.5);
        float tile = float(UV2.x > 1.5 && UV2.x < 2.5 && UV2.y < 0.5);
        float wet = float(UV2.x > 2.5 && UV2.y < 0.5);
        float tin = float(UV2.x > 2.5 && UV2.y > 0.5);

        ALBEDO = COLOR.rgb * mix(vec3(1.0), mark, 0.78);
        ROUGHNESS = 0.90 - wet*0.34 - water*0.62;
        SPECULAR = 0.32 + water*0.28;
        if (use_surface_channels) {
            vec2 stock_size = vec2(384.0 / 408.0) / grid;
            vec2 stock_uv = (UV2 + vec2(12.0 / 408.0)) / grid + edge * stock_size;
            vec3 stock = textureGrad(surface_channels, stock_uv, ux * stock_size, uy * stock_size).rgb;
            float grain = clamp((stock.r - .57) * (1.19 + wood*.57 + wet*.18 + tile*.48), -.36, .39);
            // Atmospheric distances keep the hand-painted silhouette. Close,
            // surface strokes and water-stained cavities can carry contrast.
            float distance_fade = 1.0 - smoothstep(21.0, 90.0, length(VERTEX));
            float tone = mix(mix(.82, 1.03, mark.r), .89 + grain, .58 + distance_fade*.14);
            vec3 warm = vec3(1.085, 1.012, .947);
            vec3 rain = vec3(.922, .983, 1.063);
            float aged = clamp((stock.r - 0.42) * 2.0, 0.0, 1.0);
            vec3 finish = mix(rain, warm, aged);
            finish = mix(vec3(1.0), finish, distance_fade * (.58 + wood*.24 + tile*.15));
            ALBEDO = COLOR.rgb * tone * finish;

            // Derivative bump in view space. Cap axis gradient and fade before
            // silhouettes become smaller than a few pixels, avoiding sparkles.
            vec3 vdx = dFdx(VERTEX);
            vec3 vdy = dFdy(VERTEX);
            vec3 r1 = cross(vdy, NORMAL);
            vec3 r2 = cross(NORMAL, vdx);
            float det = dot(vdx, r1);
            float height = stock.b * (.0035 + wood*.0078 + tile*.012 + wet*.0036 + tin*.006);
            vec3 bump = (r1*dFdx(height) + r2*dFdy(height)) * sign(det) / max(abs(det), .00000017);
            float crisp = 1.0 - smoothstep(7.0, 30.0, length(VERTEX));
            vec3 micro_normal = normalize(NORMAL - clamp(bump, vec3(-0.41), vec3(0.41)) * crisp);
            NORMAL = micro_normal;
            ROUGHNESS = clamp(mix(stock.g, .83 - wet*.15 - water*.52, .24), .27, .97);
            float metal_chip = smoothstep(.51, .65, stock.r) * (1.0 - stock.g);
            METALLIC = tin * metal_chip * .54;
            SPECULAR = clamp(.28 + (1.0 - ROUGHNESS) * (.57 + water*.19), .26, .80);
            // Floodplain soil is not lacquer. Reserve cool reflected light for
            // drainage and standing water, with warmer, dry raised ground.
            if (UV2.y > .5 && UV2.x > .5 && UV2.x < 1.5) {
                vec2 p = absolute_ground_xz;
                float broad = .52 + .23 * sin(p.x*.154 + p.y*.079 + sin(p.y*.147));
                broad += .16 * sin(p.x*.393 - p.y*.218 + sin(p.x*.104));
                float exposed = smoothstep(.23, .78, broad) * (.62 + stock.r*.38);
                ALBEDO *= mix(vec3(.78, .82, .80), vec3(1.12, 1.15, .82), exposed);
                ROUGHNESS = clamp(.86 + .09*exposed + (stock.g-.5)*.13, .75, .99);
                SPECULAR = mix(.23, .13, exposed);
            }
        }
    }
}
