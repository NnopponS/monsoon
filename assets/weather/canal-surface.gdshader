shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float dawn : hint_range(0.0,1.0)=0.0;
uniform vec3 moon_dir = vec3(0.52,0.32,-0.79);
varying vec3 in_world;

float wave(vec2 p) {
	float t = TIME;
	return sin(dot(p,vec2(1.4,0.15))+t*.95)*.107
		+sin(dot(p,vec2(-2.42,.23))+t*1.33)*.057
		+sin(dot(p,vec2(.71,.48))-t*.83)*.042
		+sin(dot(p,vec2(3.97,-.79))+t*2.02)*.011;
}
void vertex() {
	in_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p=in_world.xz;
	float lane=min(UV.x,1.-UV.x);
	float edge=1.-smoothstep(.01,.16,lane);
	float dy=wave(p);
	float dx=wave(p+vec2(.26,0.))-dy;
	float dz=wave(p+vec2(0.,.26))-dy;
	vec3 n=normalize(vec3(-dx,0.98,-dz));
	vec3 camera=normalize(CAMERA_POSITION_WORLD-in_world);
	vec3 ray=reflect(-camera,n);
	float fresnel=pow(1.-max(0.,dot(camera,n)),3.);
	vec3 deep=mix(vec3(.039,.145,.157),vec3(.10,.227,.235),dawn);
	vec3 shallow=mix(vec3(.064,.204,.193),vec3(.175,.30,.236),dawn);
	vec3 hue=mix(deep,shallow,edge*.75+sin(dy*10.)*.095);
	float sky_h=clamp(ray.y*2.,0.,1.);
	vec3 reflect_tone=mix(mix(vec3(.208,.28,.36),vec3(.44,.35,.29),dawn),vec3(.074,.125,.204),sky_h);
	hue=mix(hue,reflect_tone,min(.83,.08+fresnel*.72));
	float shimmer=pow(max(dot(ray,normalize(moon_dir)),0.0),34.);
	float flicker=.24+.76*pow(abs(sin(p.x*.64+p.y*.33+dy*8.0+TIME*.54)),6.0);
	hue+=mix(vec3(.30,.29,.24),vec3(.46,.30,.16),dawn)*shimmer*flicker*.66;
	float foam=1.-smoothstep(.001,.013,abs(lane-(.018+.009*sin(p.y*.71+TIME))));
	hue+=vec3(.024,.053,.047)*foam;
	// Broken warm bands under the mooring lanterns, not a broad orange hue.
	float mooring = exp(-abs(p.x+45.2)*.72) * (exp(-pow((p.y+7.0)*.58,2.0))
		+exp(-pow((p.y-4.0)*.58,2.0))+exp(-pow((p.y-11.0)*.58,2.0)));
	float steps = pow(abs(sin(p.y*7.5+p.x*.86+dy*13.4+TIME*.62)),5.0);
	hue += vec3(.42,.21,.074)*mooring*steps*.34*(1.0-dawn*.74);
	hue-=vec3(.022,.023,.018)*smoothstep(.78,1.,edge);
	ALBEDO=hue;
}
