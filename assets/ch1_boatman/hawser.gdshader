shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float yarn=cos(UV.x*6.2831853*3.0+UV.y*58.0);
	float fibre=sin(UV.x*6.2831853*27.0+UV.y*350.0);
	float ridges=smoothstep(-0.72,0.82,yarn);
	ALBEDO=mix(vec3(0.044,0.046,0.043),vec3(0.21,0.20,0.17),ridges)*(0.92+0.08*fibre);
	ROUGHNESS=mix(0.78,0.43,ridges);
	SPECULAR=0.58;
}
