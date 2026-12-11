shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform bool reduced_motion = false;
float hash21(vec2 p){
 vec3 a=fract(vec3(p.xyx)*.1031);
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float curtain(vec2 uv, vec2 count, float speed, float density, float thickness, float seed){
 uv.x+=uv.y*.054;
 vec2 p=uv*count;
 float id=floor(p.x);
 float column=hash21(vec2(id,seed));
 p.y+=column*9. + (reduced_motion ? 0. : TIME*speed*(.75+.5*column));
 vec2 cell=floor(p);
 vec2 f=fract(p);
 float occupancy=hash21(cell+vec2(seed,seed*9.0));
 float x=.20+.60*hash21(cell+vec2(seed,73.));
 float stroke=1.-smoothstep(thickness,thickness+.105,abs(f.x-x));
 float edge=smoothstep(.01,.42,f.y)*(1.-smoothstep(.69,.995,f.y));
 return stroke*edge*step(density,occupancy)*(.45+.55*occupancy);
}
void fragment(){
 vec2 uv=UV;
 float distant=curtain(uv,vec2(274.,18.),14.,.68,.027,3.);
 float close=curtain(uv,vec2(107.,10.),12.,.82,.020,5.);
 float sky=(1.-smoothstep(.37,.95,uv.y))*.58+.40;
 float amber=exp(-distance(uv,vec2(.75,.55))*5.);
 float falloff=smoothstep(.10,.54,uv.x)*sky;
 float a=(distant*.205+close*.29)*falloff;
 vec3 rain=mix(vec3(.51,.65,.79),vec3(.87,.78,.60),amber*.40);
 COLOR=vec4(rain,a*(reduced_motion?.32:1.));
}
