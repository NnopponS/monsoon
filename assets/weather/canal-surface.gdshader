shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float dawn : hint_range(0.0,1.0)=0.0;
uniform float detail : hint_range(0.0,1.0)=1.0;
uniform float motion : hint_range(0.0,1.0)=1.0;
uniform vec3 moon_dir = vec3(.52,.32,-.79);
uniform vec4 wet_lamps[4];
uniform vec4 wet_colors[4];
varying vec3 in_world;
void vertex(){ in_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
    vec2 p=in_world.xz;
    float t=TIME*motion;
    // Analytic slopes: the four sine waves are each evaluated once, with a
    // broad down-current under finer crosswind ripples.
    vec2 axis1=vec2(1.19,.34), axis2=vec2(-2.18,.49), axis3=vec2(.78,-.57), axis4=vec2(4.03,-1.03);
    vec4 f=vec4(dot(p,axis1)+t*.73, dot(p,axis2)-t*.95, dot(p,axis3)+t*.44, dot(p,axis4)+t*1.12);
    vec4 w=sin(f);
    vec4 slope=cos(f)*vec4(.022,.016,.026,.005+detail*.005);
    vec2 deriv=axis1*slope.x+axis2*slope.y+axis3*slope.z+axis4*slope.w;
    vec3 norm=normalize(vec3(-deriv.x,1.,-deriv.y));
    vec3 view=normalize(CAMERA_POSITION_WORLD-in_world);
    vec3 ray=reflect(-view,norm);
    float fresnel=pow(1.-max(0.,dot(view,norm)),3.15);
    float lane=min(UV.x,1.-UV.x);
    float shallow=1.-smoothstep(.025,.15,lane);
    vec3 deep=mix(vec3(.027,.105,.118),vec3(.075,.168,.177),dawn);
    vec3 margin=mix(vec3(.053,.133,.126),vec3(.173,.239,.193),dawn);
    vec3 water=mix(deep,margin,shallow*.66+.07*w.z);
    vec3 sky_reflect=mix(mix(vec3(.178,.246,.333),vec3(.44,.339,.273),dawn),vec3(.045,.096,.150),smoothstep(.02,.66,ray.y));
    water=mix(water,sky_reflect,.095+.74*fresnel);
    float moon=pow(max(0.,dot(ray,moon_dir)),42.);
    float breakage=.22+.78*pow(abs(sin(p.x*.68+p.y*4.82+w.x*1.66+w.z*1.1-t*.84)),6.);
    water+=mix(vec3(.54,.59,.61),vec3(.65,.44,.25),dawn)*moon*breakage*.56;
    // Each selected practical is reflected in the actual camera ray and its
    // position. Analytic highlights, not a mirror render of scene geometry.
    for (int i=0;i<4;i++){
        vec3 from_lamp=wet_lamps[i].xyz-in_world;
        float len2=max(.32,dot(from_lamp,from_lamp));
        if (len2<310. && wet_lamps[i].w>.001){
            vec3 l=from_lamp*inversesqrt(len2);
            float b=pow(max(0.,dot(l,ray)),19.+detail*10.);
            water+=wet_colors[i].rgb * b * breakage * wet_lamps[i].w/(1.4+len2*.075)*.49;
        }
    }
    // Residual reflected paper lamps on the original moorings. Fade in narrow
    // brushy streaks instead of bright parallel "road marks".
    float pier=exp(-abs(p.x+45.2)*.82)*(exp(-pow((p.y+7.0)*.74,2.))+exp(-pow((p.y-4.0)*.74,2.))+exp(-pow((p.y-11.0)*.74,2.)));
    water+=vec3(.38,.20,.07)*pier*breakage*fresnel*.3*(1.-dawn*.8);
    float edge=1.-smoothstep(.009,.041,abs(lane-(.019+.004*sin(p.y*.81+t*.37))));
    water+=vec3(.023,.036,.034)*edge*(.24+.56*abs(w.y));
    ALBEDO=water;
}
