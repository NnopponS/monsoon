shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 original_tint : source_color = vec4(1.0);
uniform float original_roughness = .87;
varying vec3 place;
void vertex(){place=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
float shore(vec2 p,vec2 center,vec2 axes,float tilt){
	vec2 d=p-center;
	d.x+=d.y*tilt;
	return length(d/axes);
}
void fragment(){
	vec2 p=place.xz;
	vec3 stone_col=texture(stone,UV).rgb*original_tint.rgb;
	ALBEDO=stone_col;ROUGHNESS=original_roughness;SPECULAR=.5;
	if(p.x > -7.5 && p.x < .05 && p.y > -4.3 && p.y < 8.7){
	float rim=noise2(p*2.1)*.28+noise2(p*6.0)*.09;
	// Water reaches the western gully at irregular low points, not as an arrow on the road.
	float d=shore(p,vec2(-1.71,5.80),vec2(.87,2.26),.09);
	d=min(d,shore(p,vec2(-1.80,3.08),vec2(.40,1.91),-.08));
	d=min(d,shore(p,vec2(-1.65,.37),vec2(.98,1.68),.19));
	d=min(d,shore(p,vec2(-1.82,-2.50),vec2(.57,1.19),.19));
	d=min(d,shore(p,vec2(-3.16,-2.60),vec2(1.60,.48),.17));
	d=min(d,shore(p,vec2(-5.05,-2.82),vec2(1.60,.52),-.26));
	d=min(d,shore(p,vec2(-6.51,-2.70),vec2(.63,.70),-.04));
	float damp=1.-smoothstep(.68,1.30,d+rim*.58);
	float film=1.-smoothstep(.64,.91,d+rim);
	vec3 to_eye=normalize(CAMERA_POSITION_WORLD-place);
	float grazing=pow(1.-clamp(to_eye.y,0.,1.),2.);
	// Broad cool reflection of overcast eaves on a thin film, visible at glancing angles.
	// Slight, broken reflection of the *existing* grocery lamp, strongest facing the shop.
	vec2 rip=vec2(sin(p.y*51.+p.x*8.+TIME*2.1),sin(p.x*43.-p.y*6.+TIME*1.6))*.015*film;
	vec3 reflection=reflect(-to_eye,normalize(vec3(rip.x,1.,rip.y)));
	vec3 lamp_dir=normalize(vec3(-5.80,3.0,-2.13)-place);
	float echo=pow(max(dot(reflection,lamp_dir),0.),39.)*film*grazing;
	ALBEDO=stone_col*(1.-.46*damp)+film*grazing*vec3(.022,.044,.064)*(0.65+rim);
	ROUGHNESS=mix(original_roughness,.19,film);
	SPECULAR=mix(.50,.74,film);
	EMISSION=echo*vec3(.20,.106,.032);
	}
}
