shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float dawn : hint_range(0.0,1.0)=0.0;
uniform float detail : hint_range(0.0,1.0)=1.0;
uniform float motion : hint_range(0.0,1.0)=1.0;
uniform vec3 moon_dir=vec3(.52,.32,-.79);
uniform vec4 wet_lamps[4];
uniform vec4 wet_colors[4];
varying vec3 world_pos;
void vertex(){ world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
    vec2 u=UV*2.-1.;
    float distance_to_edge=length(u)+sin(u.x*12.+u.y*3.)*.062+sin(u.y*13.+u.x*5.)*.033;
    float edge=1.-smoothstep(.68,.995,distance_to_edge);
    float t=TIME*motion;
    vec2 p=world_pos.xz;
    float ripple1=sin(p.x*5.7+p.y*8.9+t*.83);
    float ripple2=sin(p.x*10.1-p.y*4.3+t*.96);
    vec3 v=normalize(CAMERA_POSITION_WORLD-world_pos);
    vec3 n=normalize(vec3(ripple1*.016+ripple2*.011,1.,ripple1*.021-ripple2*.006));
    vec3 r=reflect(-v,n);
    float grazing=pow(1.-max(0.,dot(v,n)),2.7);
    vec3 water=mix(vec3(.065,.112,.132),mix(vec3(.226,.299,.379),vec3(.352,.291,.254),dawn),.18+.69*grazing);
    float spec=pow(max(0.,dot(r,moon_dir)),10.);
    float dapple=.32+.68*pow(.5+.5*ripple1*ripple2,3.);
    water+=mix(vec3(.31,.35,.39),vec3(.46,.36,.27),dawn)*spec*dapple*.44;
    float bright=0.;
    for (int i=0;i<4;i++){
        vec3 to_lamp=wet_lamps[i].xyz-world_pos;
        float len2=max(.4,dot(to_lamp,to_lamp));
        if (len2<210. && wet_lamps[i].w>.001){
            float beam=pow(max(0.,dot(to_lamp*inversesqrt(len2),r)),12.+13.*detail);
            float intensity=beam*dapple*wet_lamps[i].w/(1.+len2*.088);
            water+=wet_colors[i].rgb*intensity*.76;
            bright=max(bright,intensity);
        }
    }
    ALBEDO=water;
    ALPHA=edge*(.27+.49*grazing+.16*clamp(bright,0.,1.));
}
