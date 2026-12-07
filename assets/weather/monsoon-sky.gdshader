shader_type sky;

uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_dir = vec3(0.52, 0.32, -0.79);

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float memo_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1., 0.)), f.x),
		mix(hash21(i + vec2(0., 1.)), hash21(i + vec2(1., 1.)), f.x), f.y);
}
float breadth(vec2 p) {
	float s = 0.; float w = 0.54;
	mat2 r = mat2(vec2(0.8,0.6),vec2(-0.6,0.8));
	for (int n=0; n<4; n++) {
		s += memo_noise(p) * w;
		p = r * p * 1.92 + vec2(15.2,9.4);
		w *= .51;
	}
	return s;
}

void sky() {
	vec3 e = normalize(EYEDIR);
	float h = max(0., e.y);
	float rise = smoothstep(0.,.82,h);
	vec3 horizon = mix(vec3(.23,.32,.41),vec3(.49,.37,.32),dawn);
	vec3 zenith = mix(vec3(.023,.049,.112),vec3(.14,.26,.39),dawn);
	vec3 tone = mix(horizon,zenith,pow(rise,.49));
	vec3 m = normalize(moon_dir);
	float toward = max(dot(e,m), 0.0);
	float sheen = pow(toward,7.) * (1.-rise*.37);
	tone += mix(vec3(.08,.070,.064),vec3(.34,.173,.065),dawn)*sheen;
	float angle = atan(e.x,-e.z);
	vec2 p = vec2(angle*4.5,h*6.7);
	float veil = breadth(p*1.26 + vec2(2.5,1.4));
	float high = breadth(p*2.12 + vec2(-2.,0.4));
	float cover = smoothstep(.431,.666,veil*.83+high*.17);
	float lit = smoothstep(.37,.59,breadth((p+vec2(.082,.089))*1.44 + vec2(2.5,1.4)));
	float depth = smoothstep(0.012,.102,h) * (1.-smoothstep(.77,1.,h));
	vec3 cloud_base = mix(vec3(.088,.123,.18),vec3(.228,.229,.300),dawn);
	vec3 cloud_rim = mix(vec3(.29,.269,.248),vec3(.6,.355,.223),dawn);
	vec3 clouds = mix(cloud_base,cloud_rim,clamp(lit*.33+sheen*.46,0.,1.));
	tone = mix(tone,clouds,cover*depth*.86);
	tone += clouds*max(0.,cover-depth)*.07;
	float glow = pow(toward,92.) * (1.-cover*.60);
	tone += mix(vec3(.25,.27,.29),vec3(.42,.27,.18),dawn)*glow;
	float disk = smoothstep(.99846,.99905,toward)*(1.-cover*.79);
	tone = mix(tone,mix(vec3(.88,.79,.60),vec3(1.0,.79,.56),dawn),disk);
	float star = step(.996,memo_noise(floor(vec2(angle*220.,e.y*240.))+.5));
	tone += vec3(.17,.193,.245)*star*smoothstep(.35,.8,h)*(1.-cover)*(1.-dawn)*.55;
	tone = mix(tone,vec3(.126,.201,.221),smoothstep(0.,.24,-e.y));
	COLOR=tone;
}
