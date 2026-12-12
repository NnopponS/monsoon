shader_type spatial;
// two-tone leaf clusters: per-texel light/dark dapple over the instance tint
render_mode cull_disabled;
varying vec3 wp;
varying vec3 tint;
float hsh(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);}
float noise2(vec2 p){
 vec2 d=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hsh(d),hsh(d+vec2(1,0)),f.x),mix(hsh(d+vec2(0,1)),hsh(d+vec2(1,1)),f.x),f.y);
}
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 tint=COLOR.rgb;
}
void fragment(){
 vec2 uv=wp.xz*2.6+wp.yy*1.3;
 float n=noise2(uv)*0.6+noise2(uv*3.1)*0.4;
 vec3 col=tint*(0.72+0.62*n);
 // leaf-edge flecks: sparse bright specks read as leaf highlights
 float fleck=smoothstep(0.78,0.92,noise2(uv*6.7+13.0));
 col+=tint*fleck*0.35;
 ALBEDO=col;
 ROUGHNESS=0.92;
}
