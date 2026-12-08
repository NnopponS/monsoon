shader_type sky;
uniform float dawn : hint_range(0.0,1.0) = 0.0;
uniform float detail : hint_range(0.0,1.0) = 1.0;
uniform vec3 moon_dir = vec3(0.52, 0.32, -0.79);
float hash21(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float cloud_noise(vec2 x) {
    vec2 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
float banking(vec2 p) {
    mat2 step_dir=mat2(vec2(.83,.55),vec2(-.55,.83));
    float s=0.,weight=.55;
    for(int i=0;i<4;i++){s+=cloud_noise(p)*weight;p=step_dir*p*1.96+vec2(9.3,5.8);weight*=.52;}
    return s;
}
void sky() {
    vec3 ray=normalize(EYEDIR); vec3 moon=normalize(moon_dir);
    float h=max(0.,ray.y);
    float rise=smoothstep(.0,.72,h);
    float az=atan(ray.x,-ray.z);
    vec3 horizon=mix(vec3(.151,.214,.298),vec3(.54,.37,.292),dawn);
    vec3 top=mix(vec3(.014,.033,.081),vec3(.113,.213,.33),dawn);
    vec3 sky=mix(horizon,top,pow(rise,.51));
    float alignment=max(0.,dot(ray,moon));
    float sheen=pow(alignment,7.0);
    sky+=mix(vec3(.035,.045,.054),vec3(.23,.111,.061),dawn)*sheen*(1.-rise*.58);
    vec2 p=vec2(az*5.4,h*11.0);
    float large=banking(p*vec2(.89,1.21)+vec2(6.8,-1.9));
    float high=banking(p*vec2(1.33,1.96)+vec2(-4.2,3.13));
    float rag=cloud_noise(p*4.82+vec2(2.5,-6.));
    float thick=(large*.75+high*.20+rag*.05);
    float cloud=smoothstep(.386,.653,thick);
    float fog_deck=(smoothstep(.006,.088,h)*(1.-smoothstep(.7,.94,h)));
    float top_edge=clamp((thick-(large*.75+banking((p+vec2(.035,.055))*vec2(1.33,1.96)+vec2(-4.2,3.13))*.2+rag*.05))*19.,0.,1.);
    vec3 cloud_ink=mix(vec3(.048,.065,.096),vec3(.224,.191,.204),dawn);
    vec3 cloud_edge=mix(vec3(.181,.211,.248),vec3(.51,.309,.213),dawn);
    vec3 cloud_tone=mix(cloud_ink,cloud_edge,clamp(.26*top_edge+.29*sheen+.10*rag,0.,.64));
    sky=mix(sky,cloud_tone,fog_deck*cloud*.89);
    float haze=(1.-smoothstep(.02,.21,h))*(.15+.18*cloud_noise(vec2(az*5.8,h*23.)));
    sky=mix(sky,horizon,haze*.82);
    vec3 span=normalize(cross(vec3(0.,1.,0.),moon));
    vec3 up=cross(moon,span);
    vec2 lunar=vec2(dot(ray,span),dot(ray,up))*.062/mix(.022,.032,dawn);
    float radius=length(lunar)/.062;
    float disk=(1.-smoothstep(.90,1.03,radius))*step(.94,alignment);
    float moon_marks=cloud_noise(lunar*73.+vec2(3.4,-1.2))*.30*detail;
    vec3 moon_face=mix(vec3(.82,.86,.88),vec3(.94,.69,.42),dawn)*(1.-moon_marks)*(.84+.16*sqrt(max(0.,1.-radius*radius)));
    float veil=1.-cloud*fog_deck*.79;
    sky+=mix(vec3(.16,.20,.24),vec3(.40,.20,.099),dawn)*pow(alignment,126.)*veil*.45;
    sky=mix(sky,moon_face,disk*veil);
    float stars=step(.998,hash21(floor(vec2(az*218.,ray.y*244.))));
    sky+=vec3(.056,.070,.079)*stars*smoothstep(.22,.67,h)*(1.-cloud)*(1.-dawn)*detail;
    COLOR=mix(sky,vec3(.105,.164,.198),smoothstep(0.,.22,-ray.y));
}
