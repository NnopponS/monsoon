shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
varying vec3 local_world;
void vertex(){local_world=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;}
float echo_lamp(vec2 p,vec2 bulb,float wav){
	vec2 q=(p-bulb)*vec2(2.68,.36);
	float fall=exp(-dot(q,q));
	float breakage=.5+.5*pow(abs(sin(p.y*7.+wav*2.+TIME*.71)),4.0);
	return fall*breakage;
}
void fragment(){
	vec2 u=(UV*2.-1.);
	float shape=length(u)+sin(u.x*10.+u.y*4.)*.046+sin(u.y*16.+u.x*2.)*.034;
	float edge=1.-smoothstep(.80,.99,shape);
	vec3 v=normalize(CAMERA_POSITION_WORLD-local_world);
	float grazing=pow(1.-max(0.,v.y),2.);
	float wav=sin(local_world.z*21.+local_world.x*16.+TIME*.50);
	float noise=wav*.015;
	vec2 p=local_world.xz;
	float amber=echo_lamp(p,vec2(.72,6.9),wav)+echo_lamp(p,vec2(-.88,.8),wav)+echo_lamp(p,vec2(.65,-13.38),wav);
	float moon=pow(max(0.,dot(reflect(-v,vec3(wav*.08,1.0,noise)),normalize(vec3(.52,.32,-.79)))),8.0);
	ALBEDO=mix(vec3(.057,.11,.129),vec3(.29,.358,.44),min(1.,grazing*.84+noise))
		+vec3(.61,.35,.133)*amber*.55+vec3(.39,.41,.32)*moon*.31;
	ALPHA=edge*(.31+.52*grazing+.095*amber);
}
