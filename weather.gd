extends Node3D
## Dawn/blue hour environment shared by exploration and the story camera.
## Two surface draws for the active canals, one shared draw for puddle patches.
const SKIN=preload("res://assets/weather/monsoon-sky.gdshader")
const WATER=preload("res://assets/weather/canal-surface.gdshader")
const PUDDLE=preload("res://assets/weather/puddle.gdshader")
const SKY_LIGHT := Vector3(.52,.32,-.79)
const FOREGROUND_PRACTICAL := Vector3(-2.64,2.32,6.12)
# Drawn as a single small mesh: no subviewport, compute particles, or screen reads.
const RAIN_PASS := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float amount = 0.69;
varying float streak_alpha;
void vertex() {
    vec3 base = MODEL_MATRIX[3].xyz;
    vec3 seed = VERTEX;
    float fall = mod(seed.y - TIME * (8.8 + UV2.x*2.7) - base.y, 11.5) - 3.8;
    vec2 lane = mod(seed.xz - base.xz + vec2(-.68,.14)*TIME + fall*vec2(.105,-.035), 25.) - 12.5;
    float len = .125 + UV2.x*.22;
    vec3 drift = normalize(vec3(.105,1.,-.035));
    vec3 right = INV_VIEW_MATRIX[0].xyz;
    VERTEX = vec3(lane.x, fall, lane.y) + drift*len*UV.y + right*(2.*UV.x-1.)*(.003+UV2.y*.0045);
    streak_alpha=smoothstep(1.45,2.8,length(VERTEX))* (1.-smoothstep(7.0,12.0,length(VERTEX))) * (.6 + UV2.y*.4);
}
void fragment() {
    float falloff=smoothstep(0.,.25,UV.y)*(1.-smoothstep(.68,1.,UV.y));
    ALBEDO=vec3(.52,.69,.75);
    ALPHA=falloff*streak_alpha*amount*.22;
}
"""
var env: Environment
var sky_shader: ShaderMaterial
var water_shader: ShaderMaterial
var sun: DirectionalLight3D
var light_pools:Array[OmniLight3D]=[]
var light_points: Array[Vector3] = []
var warm_map: Dictionary = {}
var rain_shell: MeshInstance3D
var rain_material: ShaderMaterial
var ground_spill: MeshInstance3D
var pool_strength: Array[float] = []
var follower:Node3D
var phase := 0.0
var goal := 0.0
var tick := 0.0
var built := false

func install(source:Node3D, target:Node3D) -> void:
	if built: return
	built=true
	follower=target
	for node in source.get_children():
		if node is WorldEnvironment: env=node.environment
		elif node is DirectionalLight3D: sun=node
	if env==null or sun==null: return
	sky_shader=ShaderMaterial.new()
	sky_shader.shader=SKIN
	sky_shader.set_shader_parameter("moon_dir",SKY_LIGHT)
	env.sky=Sky.new()
	env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.sky.sky_material=sky_shader
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_sky_affect=0.0
	env.fog_density=.00202
	env.fog_height=2.8
	env.fog_height_density=.012
	env.fog_depth_begin=4.0
	env.fog_depth_end=165.0
	sun.rotation_degrees=Vector3(-35,-30,0)
	sun.shadow_enabled=false
	water_shader=ShaderMaterial.new()
	water_shader.shader=WATER
	water_shader.set_shader_parameter("moon_dir",SKY_LIGHT)
	_water(-46.0,7.0)
	_water(147.0,10.0)
	_puddles(source)
	# Integrated bulb positions: six story stops, the landing festoons and the
	# low entrance lamp of each survey yard. A four-light budget holds even
	# between adjacent fields; the other fixtures keep their baked glow.
	light_points = [
		FOREGROUND_PRACTICAL,Vector3(0,3.31,-4.93),Vector3(6.32,2.69,-5.08),
		Vector3(0,2.9,1),Vector3(-84,3.05,-85),Vector3(84,2.75,-94),
		Vector3(-94,2.9,80),Vector3(95,3.25,93),Vector3(0,3.65,-154),
		Vector3(-1.58,3.64,-4.99),Vector3(1.59,3.66,-4.94),
		Vector3(-1.58,3.64,-18.88),Vector3(1.53,3.65,-42.55)]
	warm_map={
		FOREGROUND_PRACTICAL:Vector4(1.56,10.5,1.24,.67),
		Vector3(0,3.31,-4.93):Vector4(1.62,13.1,1.29,.57),
		Vector3(6.32,2.69,-5.08):Vector4(1.37,10.1,1.47,.45),
		Vector3(0,2.9,1):Vector4(.78,9.45,1.55,.46)
	}
	for i in source.STAGE_LAYOUT.SITES.size():
		var row: Dictionary = source.STAGE_LAYOUT.SITES[i]
		var base: Vector3 = row.position
		light_points.append(base+Vector3(-6.15 if i%2==0 else 6.15,1.88,4.6+float(i%3)*.19))
	for i in 4:
		var lantern:=OmniLight3D.new()
		lantern.omni_range=13.0
		lantern.omni_attenuation=1.47
		lantern.light_color=Color("#ffbe81")
		lantern.light_energy=.88
		lantern.shadow_enabled=false
		lantern.visible=false
		add_child(lantern)
		light_pools.append(lantern)
		pool_strength.append(.88)
	_ground_pools()
	if not ("reduced_motion" in target and bool(target.reduced_motion)):
		_make_rain()
	_update_palette()
	set_process(true)

func _update_palette() -> void:
	sky_shader.set_shader_parameter("dawn",phase)
	water_shader.set_shader_parameter("dawn",phase)
	env.ambient_light_color=Color("#8db2d3").lerp(Color("#d9c5aa"),phase)
	env.ambient_light_energy=lerpf(.60,.81,phase)
	env.fog_light_color=Color("#566978").lerp(Color("#b5a2a0"),phase)
	sun.light_color=Color("#b8d4ee").lerp(Color("#ffd1a1"),phase)
	sun.light_energy=lerpf(.80,1.14,phase)
	if is_instance_valid(rain_material): rain_material.set_shader_parameter("amount",lerpf(.70,.24,phase))
	if is_instance_valid(ground_spill): ground_spill.visible=phase<.82

func mood(at_dawn:bool) -> void:
	goal=1.0 if at_dawn else 0.0

func _process(dt:float) -> void:
	if env==null: return
	var active_camera:=get_viewport().get_camera_3d()
	if is_instance_valid(rain_shell) and is_instance_valid(active_camera):
		rain_shell.global_position=active_camera.global_position
	tick+=dt
	if tick<.24: return
	if absf(phase-goal)>.002:
		phase=move_toward(phase,goal,tick/6.2)
		_update_palette()
	if is_instance_valid(follower):
		var target := active_camera.global_position if is_instance_valid(active_camera) else follower.global_position
		var shortlist: Array[Vector3] = []
		for p in light_points:
			if p.distance_squared_to(target)<47.*47.: shortlist.append(p)
		shortlist.sort_custom(func(a:Vector3,b:Vector3) -> bool:
			var da:=a.distance_squared_to(target)-(22.0 if warm_map.has(a) else 0.0)
			var db:=b.distance_squared_to(target)-(22.0 if warm_map.has(b) else 0.0)
			return da<db)
		for i in light_pools.size():
			var pool := light_pools[i]
			pool.visible = i<shortlist.size()
			if not pool.visible: continue
			pool.global_position = shortlist[i]
			var tuned:Vector4=warm_map.get(shortlist[i],Vector4(pool_strength[i],13.0,1.47,.47))
			pool.omni_range=tuned.y;pool.omni_attenuation=tuned.z
			pool.light_color=Color("#ffcd96").lerp(Color("#dda46f"),tuned.w)
			pool.light_energy=tuned.x*(.986+.016*sin(Time.get_ticks_msec()*.0027+i*1.73))*(1.0-phase*.48)
	tick=0.0

func _water(x:float,w:float) -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(w-.05,399.0)
	var node:=MeshInstance3D.new()
	node.position=Vector3(x,.023,0)
	node.mesh=plane
	node.material_override=water_shader
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _puddles(source:Node3D) -> void:
	if not "roads" in source: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=492006
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spec:Array in source.roads:
		if spec.size()<3: continue
		var a:Vector2=spec[0];var b:Vector2=spec[1]
		var dir:Vector2=(b-a).normalized()
		var side:Vector2=dir.orthogonal()
		for i in range(clampi(int(a.distance_to(b)/11.),2,13)):
			var center:Vector2=a.lerp(b,rng.randf_range(.06,.94))+side*rng.randf_range(-2.5,2.5)
			# The real canals remain a single clean surface; no white rectangular seam.
			if absf(center.x+46.)<4.4 or absf(center.x-147.)<6.3:continue
			var half_w:=rng.randf_range(.5,1.35)
			var half_d:=rng.randf_range(.56,2.6)
			for j:int in [0,3,1,0,2,3]:
				var uv:Vector2=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)][j]
				var q:=center + side*(uv.x*2.-1.)*half_w + dir*(uv.y*2.-1.)*half_d
				st.set_uv(uv)
				st.add_vertex(Vector3(q.x,.066,q.y))
	for pond: Vector4 in [Vector4(0.8,7.8,1.19,2.0),Vector4(-.85,-.6,1.01,2.2),Vector4(.65,-14.5,1.18,2.33),Vector4(1.16,3.53,.66,1.74),Vector4(-1.53,2.26,.48,1.06),Vector4(1.92,-4.21,.68,1.70),Vector4(-.63,-7.34,.51,1.25)]:
		for j:int in [0,3,1,0,2,3]:
			var uv:Vector2=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)][j]
			var q:=Vector2(pond.x,pond.y)+Vector2((uv.x*2.-1.)*pond.z,(uv.y*2.-1.)*pond.w)
			st.set_uv(uv)
			st.add_vertex(Vector3(q.x,.086,q.y))
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	var m:=ShaderMaterial.new()
	m.shader=PUDDLE
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _ground_pools() -> void:
	# Soft diffuse spill graded around the actual lamp positions. A single
	# vertex-alpha mesh supplements, but never substitutes for, light on props.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var footprints:Array[Vector4]=[
		Vector4(-2.64,6.12,2.78,2.58),Vector4(0.0,-4.93,3.3,4.1),
		Vector4(6.32,-5.08,2.44,2.29),Vector4(0.08,.61,1.71,2.18)
	]
	var strengths:=PackedFloat32Array([.25,.21,.20,.080])
	for k in footprints.size():
		var lamp:Vector4=footprints[k]
		for ring in range(3):
			var r0:=float(ring)/3.
			var r1:=float(ring+1)/3.
			for j in range(24):
				var a0:=TAU*j/24.
				var a1:=TAU*(j+1)/24.
				for pair:Vector2 in [Vector2(r0,a0),Vector2(r1,a0),Vector2(r1,a1),Vector2(r0,a0),Vector2(r1,a1),Vector2(r0,a1)]:
					var rr:=pair.x
					var alpha:=strengths[k]*pow(1.0-rr,1.7)
					st.set_color(Color(.76,.41,.16,alpha))
					st.add_vertex(Vector3(lamp.x+cos(pair.y)*lamp.z*rr,.096,lamp.y+sin(pair.y)*lamp.w*rr))
	ground_spill=MeshInstance3D.new();ground_spill.name="WarmPracticalPools"
	ground_spill.mesh=st.commit()
	var tone:=StandardMaterial3D.new()
	tone.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tone.cull_mode=BaseMaterial3D.CULL_DISABLED
	tone.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	tone.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tone.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	tone.vertex_color_use_as_albedo=true
	tone.vertex_color_is_srgb=true
	ground_spill.material_override=tone
	ground_spill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_spill)

func _make_rain() -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new();rng.seed=43129
	for j in 216:
		var seed:=Vector3(rng.randf_range(0.,25.),rng.randf_range(0.,11.5),rng.randf_range(0.,25.))
		var variance:=Vector2(rng.randf(),rng.randf())
		for uv:Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv);st.set_uv2(variance);st.add_vertex(seed)
	var m:=Shader.new();m.code=RAIN_PASS
	rain_material=ShaderMaterial.new();rain_material.shader=m
	rain_shell=MeshInstance3D.new();rain_shell.name="FineRain"
	rain_shell.mesh=st.commit();rain_shell.material_override=rain_material
	rain_shell.custom_aabb=AABB(Vector3(-14.,-6.,-14.),Vector3(28.,15.,28.))
	rain_shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain_shell)
