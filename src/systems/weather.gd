extends Node3D
## Dawn/blue hour environment shared by exploration and the story camera.
## Two surface draws for the active canals, one shared draw for puddle patches.
## The same phase/location state also publishes non-gameplay audio intensity;
## atmosphere may listen, but weather remains fully usable without audio.
signal rain_audio_changed(intensity:float)
signal canal_audio_changed(presence:float)
signal thunder_struck(cue:String, world_at:Vector3)

const SKIN=preload("res://assets/weather/monsoon-sky.gdshader")
const WATER=preload("res://assets/weather/canal-surface.gdshader")
const PUDDLE=preload("res://assets/weather/puddle.gdshader")
const GLOW=preload("res://assets/weather/practical_halo.gdshader")
const WATERWAYS=preload("res://src/systems/waterways.gd")
const DAWN_LIGHT:=Vector3(.48,.17,-.86)
# World lamp heads: pole base +1.12 m horizontally and 4.04 m high.
# Close gate lights come from the measured hanging-paper geometry, not the receiver.
const PLACEABLE_LIGHTS: Array[Vector3]=[
	Vector3(-9.88,4.04,-9.),Vector3(12.12,4.04,-9.),
	Vector3(6.32,2.73,-5.08),Vector3(9.08,2.73,-5.08),Vector3(-6.22,2.73,-8.78),
	Vector3(-94.88,4.04,-71.),Vector3(-72.88,4.04,-71.),
	Vector3(71.12,4.04,-77.),Vector3(101.12,4.04,-77.),
	Vector3(-86.88,4.04,94.),Vector3(84.12,4.04,104.),
	Vector3(-8.88,4.04,-157.),Vector3(11.12,4.04,-157.),
	Vector3(-8.88,4.04,-167.),Vector3(11.12,4.04,-167.)
]
const SKY_LIGHT := Vector3(.52,.32,-.79)
const FOREGROUND_PRACTICAL := Vector3(-2.64,2.32,6.12)
const AUDIO_GROUP := &"monsoon_weather"
# Canal water is full close to the crest and survives as a faint layer a few
# metres beyond the legacy binary audio zone. This is audio-only; collision and
# locomotion continue to use waterways.gd unchanged.
const CANAL_AUDIO_NEAR := 1.15
const CANAL_AUDIO_FAR := 7.0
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
var puddle_shader: ShaderMaterial
var halo_material: ShaderMaterial
var halo_node: MeshInstance3D
var high_detail:=true
var _quality_selected:=false
var reduced_motion:=false
var _practical_tint:Dictionary={}
var _practical_slots: Array[Vector3]=[]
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
# Public for tooling/tests as well as atmosphere. They are derived state, not
# independent gameplay variables: phase remains the single weather authority.
var rain_audio_intensity := 1.0
var canal_audio_presence := 0.0
var thunder_enabled := true
var detail_density := 1.0
var weather_detail := 1.0
var practical_light_budget := 4
var _canal_audio_specs: Array[Dictionary] = []
var _thunder_rng := RandomNumberGenerator.new()
var _thunder_clock := 8.0
var _last_published_rain := -1.0
var _last_published_canal := -1.0

func _ready() -> void:
	add_to_group(AUDIO_GROUP)
	_thunder_rng.randomize()
	_thunder_clock=_next_thunder_delay()*.38

func install(source:Node3D, target:Node3D) -> void:
	if built: return
	built=true
	follower=target
	reduced_motion="reduced_motion" in target and bool(target.reduced_motion)
	if not _quality_selected: high_detail=not OS.has_feature("mobile") and not DisplayServer.is_touchscreen_available()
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
	env.fog_density=.00230
	env.fog_height=2.1
	env.fog_height_density=.0085
	sun.shadow_enabled=false
	water_shader=ShaderMaterial.new()
	water_shader.shader=WATER
	water_shader.set_shader_parameter("moon_dir",SKY_LIGHT)
	_canal_audio_specs.clear()
	if "waterways" in source:
		for spec: Dictionary in source.waterways.specs:
			_canal_audio_specs.append({"x":float(spec.x),"width":float(spec.width),"z_min":float(spec.z_min),"z_max":float(spec.z_max)})
			_water(float(spec.x),float(spec.width),float(spec.water_y),float(spec.z_min),float(spec.z_max))
	else:
		for row: Array in WATERWAYS.LEGACY_CANALS:
			_canal_audio_specs.append({"x":float(row[0]),"width":float(row[1]),"z_min":WATERWAYS.Z_MIN,"z_max":WATERWAYS.Z_MAX})
			_water(float(row[0]),float(row[1]))
	_publish_audio_state(true)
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
	for p: Vector3 in PLACEABLE_LIGHTS:
		if not light_points.has(p): light_points.append(p)
		if not warm_map.has(p): warm_map[p]=Vector4(1.53,12.2,1.28,.68)
		_practical_tint[p]=Color("#ffc793") if p.z>-57. else (Color("#ffba83") if p.z>-112. else Color("#ffe1b0"))
	for i in source.STAGE_LAYOUT.SITES.size():
		var row: Dictionary=source.STAGE_LAYOUT.SITES[i]
		var base: Vector3=row.position
		var pos:=base+Vector3(-6.15 if i%2==0 else 6.15,1.88,4.6+float(i%3)*.19)
		light_points.append(pos)
		_practical_tint[pos]=[Color("#ffcb95"),Color("#f3ba83"),Color("#d4d7aa"),Color("#ffd5ab")][i%4]
	register_dynamic_practicals(source)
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
	_make_halos()
	if not reduced_motion: _make_rain()
	_push_quality()
	_update_palette()
	_choose_practicals(get_viewport().get_camera_3d())
	set_process(true)

func register_dynamic_practicals(source:Node3D) -> void:
	if not is_instance_valid(source): return
	var market_runoff:=source.get_node_or_null("MarketRunoff")
	if is_instance_valid(market_runoff) and market_runoff.has_method("sorting_lamp_world_position"):
		var lamp:Vector3=market_runoff.sorting_lamp_world_position()
		if not light_points.has(lamp): light_points.append(lamp)
		warm_map[lamp]=Vector4(1.28,5.3,1.35,.52)
		_practical_tint[lamp]=Color("#ffd29a")
	var records:=source.get_node_or_null("MaliWetRecords/RecordsLamp") as Marker3D
	if is_instance_valid(records):
		var lamp:=records.global_position
		if not light_points.has(lamp): light_points.append(lamp)
		warm_map[lamp]=Vector4(.72,3.75,1.30,.52)
		_practical_tint[lamp]=Color("#ffd393")

func set_quality(enhanced: bool) -> void:
	# User may select before or after the map is installed. A lower setting
	# preserves light positions and the night palette, skips the haze billboards.
	_quality_selected=true
	high_detail=enhanced
	weather_detail=1.0 if enhanced else .45
	detail_density=weather_detail
	practical_light_budget=4 if enhanced else 3
	_push_quality()

func apply_graphics_settings(spec:Dictionary) -> void:
	detail_density=clampf(float(spec.get("detail_density",detail_density)),0.0,1.0)
	weather_detail=clampf(float(spec.get("weather_detail",weather_detail)),0.0,1.0)
	high_detail=weather_detail>=.55
	practical_light_budget=2 if detail_density<.45 else (3 if detail_density<.82 else 4)
	_quality_selected=true
	_push_quality()

func set_detail_density(value:float) -> void:
	detail_density=clampf(value,0.0,1.0)
	practical_light_budget=2 if detail_density<.45 else (3 if detail_density<.82 else 4)

func set_weather_detail(value:float) -> void:
	weather_detail=clampf(value,0.0,1.0)
	high_detail=weather_detail>=.55
	_push_quality()

func _push_quality() -> void:
	for material: ShaderMaterial in [sky_shader,water_shader,puddle_shader]:
		if is_instance_valid(material): material.set_shader_parameter("detail",weather_detail)
	for material: ShaderMaterial in [water_shader,puddle_shader]:
		if is_instance_valid(material): material.set_shader_parameter("motion",0.0 if reduced_motion else 1.0)
	if is_instance_valid(halo_node): halo_node.visible=high_detail and phase<.96
	if is_instance_valid(rain_shell): rain_shell.visible=not reduced_motion
	if is_instance_valid(rain_material): rain_material.set_shader_parameter("amount",lerpf(.76,.19,phase)*lerpf(.58,1.0,weather_detail))

func _update_palette() -> void:
	var light_dir:=SKY_LIGHT.normalized().lerp(DAWN_LIGHT.normalized(),phase).normalized()
	for material: ShaderMaterial in [sky_shader,water_shader,puddle_shader]:
		if not is_instance_valid(material): continue
		material.set_shader_parameter("dawn",phase)
		material.set_shader_parameter("moon_dir",light_dir)
	sun.look_at_from_position(sun.global_position,sun.global_position-light_dir,Vector3.UP)
	env.ambient_light_color=Color("#84a8c8").lerp(Color("#dfd1b9"),phase)
	env.ambient_light_energy=lerpf(.535,.755,phase)
	env.fog_light_color=Color("#4d6582").lerp(Color("#beafa4"),phase)
	env.fog_density=lerpf(.00230,.00310,phase)
	sun.light_color=Color("#bbd2ed").lerp(Color("#ffe1b5"),phase)
	sun.light_energy=lerpf(.76,1.10,phase)
	if is_instance_valid(rain_material): rain_material.set_shader_parameter("amount",lerpf(.76,.19,phase)*lerpf(.58,1.0,weather_detail))
	if is_instance_valid(ground_spill):
		ground_spill.visible=phase<.92
		ground_spill.material_override.albedo_color=Color(1.,1.,1.,1.-phase*.90)
	if is_instance_valid(halo_material):
		halo_material.set_shader_parameter("brilliance",lerpf(.82,.09,phase))
		halo_node.visible=high_detail and phase<.96

func mood(at_dawn:bool) -> void:
	goal=1.0 if at_dawn else 0.0

# Normalized audio intensity follows the same storm-to-dawn authority as the
# rain shader. The floor matches the shader's residual .19 rain amount closely
# enough that dawn is thinner, not abruptly silent.
func rain_audio_level() -> float:
	return lerpf(1.0,.18,clampf(phase,0.0,1.0))

func canal_audio_level(at:Vector3) -> float:
	if not at.is_finite():return 0.0
	var best:=0.0
	for spec:Dictionary in _canal_audio_specs:
		var edge:=absf(at.x-float(spec.x))-float(spec.width)*.5
		if at.z<float(spec.z_min):edge=maxf(edge,float(spec.z_min)-at.z)
		elif at.z>float(spec.z_max):edge=maxf(edge,at.z-float(spec.z_max))
		var u:=clampf((edge-CANAL_AUDIO_NEAR)/(CANAL_AUDIO_FAR-CANAL_AUDIO_NEAR),0.0,1.0)
		# Inverse smoothstep: full water at the bank/crest, continuous silence
		# several metres inland rather than the old hard zone replacement.
		best=maxf(best,1.0-u*u*(3.0-2.0*u))
	return best

func _publish_audio_state(force:bool=false)->void:
	var next_rain:=rain_audio_level()
	if force or absf(next_rain-_last_published_rain)>.003:
		rain_audio_intensity=next_rain
		_last_published_rain=next_rain
		rain_audio_changed.emit(next_rain)
	var next_canal:=canal_audio_level(follower.global_position) if is_instance_valid(follower) else 0.0
	if force or absf(next_canal-_last_published_canal)>.008:
		canal_audio_presence=next_canal
		_last_published_canal=next_canal
		canal_audio_changed.emit(next_canal)

func _next_thunder_delay() -> float:
	# Heavy weather punctuates often enough to be noticed; dawn thinning pushes
	# thunder far apart instead of merely lowering its volume forever.
	var calm:=1.0-clampf(rain_audio_intensity,0.0,1.0)
	return _thunder_rng.randf_range(lerpf(18.0,42.0,calm),lerpf(34.0,70.0,calm))

func _emit_thunder() -> void:
	var anchor:=follower.global_position if is_instance_valid(follower) else global_position
	var near:=rain_audio_intensity>.62 and _thunder_rng.randf()<.38
	var angle:=_thunder_rng.randf_range(0.0,TAU)
	var horizontal:=_thunder_rng.randf_range(9.0,16.0) if near else _thunder_rng.randf_range(15.0,24.0)
	var at:=anchor+Vector3(cos(angle)*horizontal,_thunder_rng.randf_range(4.5,8.5),sin(angle)*horizontal)
	thunder_struck.emit("thunder_near" if near else "thunder_far",at)

func _update_audio_state(dt:float)->void:
	_publish_audio_state()
	if not thunder_enabled or not is_instance_valid(follower) or phase>=.96:return
	_thunder_clock-=dt
	if _thunder_clock<=0.0:
		_emit_thunder()
		_thunder_clock=_next_thunder_delay()

func _process(dt:float) -> void:
	if env==null: return
	_update_audio_state(dt)
	var active_camera:=get_viewport().get_camera_3d()
	if is_instance_valid(rain_shell) and is_instance_valid(active_camera): rain_shell.global_position=active_camera.global_position
	tick+=dt
	if tick<.20: return
	if absf(phase-goal)>.002:
		phase=move_toward(phase,goal,tick/6.2)
		_update_palette()
	_choose_practicals(active_camera)
	tick=0.0

func _choose_practicals(camera: Camera3D) -> void:
	if not is_instance_valid(follower): return
	var perception:=camera.global_position if is_instance_valid(camera) else follower.global_position
	var anchor:=perception
	if is_instance_valid(camera): anchor-=camera.global_transform.basis.z*4.35
	var shortlist: Array[Vector3] = []
	var scores: Dictionary = {}
	for p: Vector3 in light_points:
		var ds:=p.distance_squared_to(perception)
		if ds>42.*42.: continue
		scores[p]=ds*.57+p.distance_squared_to(anchor)*.43-(18. if warm_map.has(p) else 0.)-(5.0 if p in _practical_slots else 0.)
		shortlist.append(p)
	shortlist.sort_custom(func(a:Vector3,b:Vector3) -> bool: return float(scores[a])<float(scores[b]))
	_practical_slots.clear()
	var specular_positions:=PackedVector4Array()
	var specular_colors:=PackedVector4Array()
	var light_budget:=mini(light_pools.size(),clampi(practical_light_budget,1,light_pools.size()))
	for i in light_pools.size():
		var pool:=light_pools[i]
		pool.visible=i<light_budget and i<shortlist.size()
		if not pool.visible:
			specular_positions.append(Vector4.ZERO)
			specular_colors.append(Vector4.ZERO)
			continue
		var p:=shortlist[i]
		var tuned:Vector4=warm_map.get(p,Vector4(pool_strength[i],13.0,1.47,.47))
		var tint:Color=_practical_tint.get(p,Color("#ffcd96").lerp(Color("#dda46f"),tuned.w))
		var blink:=1.0 if reduced_motion else .985+.015*sin(Time.get_ticks_msec()*.0025+p.x*.63+p.z*.17)
		pool.global_position=p
		pool.omni_range=tuned.y
		pool.omni_attenuation=tuned.z
		pool.light_color=tint
		pool.light_energy=tuned.x*blink*(1.-phase*.46)
		_practical_slots.append(p)
		specular_positions.append(Vector4(p.x,p.y,p.z,pool.light_energy))
		specular_colors.append(Vector4(tint.r,tint.g,tint.b,1.))
	for material: ShaderMaterial in [water_shader,puddle_shader]:
		if not is_instance_valid(material): continue
		material.set_shader_parameter("wet_lamps",specular_positions)
		material.set_shader_parameter("wet_colors",specular_colors)

func _make_halos() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PLACEABLE_LIGHTS.size():
		var p:=PLACEABLE_LIGHTS[i]
		var tint:Color=_practical_tint.get(p,Color("#ffc793"))
		for uv: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv);st.set_uv2(Vector2(1.03 if i<2 else .84,.56 if i<2 else .37))
			st.set_color(tint);st.add_vertex(p)
	halo_material=ShaderMaterial.new();halo_material.shader=GLOW
	halo_node=MeshInstance3D.new();halo_node.name="VerifiedPaperLampDiffusion"
	halo_node.mesh=st.commit();halo_node.material_override=halo_material
	halo_node.extra_cull_margin=1.7
	halo_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo_node)

func _water(x:float,w:float,level:float=-.22,z_min:float=-200.0,z_max:float=200.0) -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(w-.05,z_max-z_min)
	var node:=MeshInstance3D.new()
	node.position=Vector3(x,level,(z_min+z_max)*.5)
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
			# The real canals remain a single clean surface; keep puddles outside
			# the nominal waterline plus the canonical bank/crest work zone.
			var in_canal_bank := false
			if "waterways" in source:
				for canal_spec: Dictionary in source.waterways.specs:
					if absf(center.x-float(canal_spec.x))<float(canal_spec.width)*.5+float(canal_spec.bank_width): in_canal_bank=true
			else:
				in_canal_bank=absf(center.x+46.)<5.9 or absf(center.x-147.)<7.4
			if in_canal_bank:continue
			var half_w:=rng.randf_range(.5,1.35)
			var half_d:=rng.randf_range(.56,2.6)
			for j:int in [0,3,1,0,2,3]:
				var uv:Vector2=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)][j]
				var q:=center + side*(uv.x*2.-1.)*half_w + dir*(uv.y*2.-1.)*half_d
				st.set_uv(uv)
				st.add_vertex(Vector3(q.x,.066,q.y))
	for pond: Vector4 in [Vector4(0.8,7.8,1.19,2.0),Vector4(-.85,-.6,1.01,2.2),Vector4(.65,-14.5,1.18,2.33),Vector4(1.16,3.53,.66,1.74),Vector4(-1.53,2.26,.48,1.06),Vector4(1.92,-4.21,.68,1.70),Vector4(-.63,-7.34,.51,1.25),Vector4(4.53,-5.61,.64,1.21),Vector4(2.06,-6.58,.73,1.10),Vector4(-9.11,-7.46,.53,1.62),Vector4(11.62,-7.31,.44,1.33)]:
		for j:int in [0,3,1,0,2,3]:
			var uv:Vector2=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)][j]
			var q:=Vector2(pond.x,pond.y)+Vector2((uv.x*2.-1.)*pond.z,(uv.y*2.-1.)*pond.w)
			st.set_uv(uv)
			st.add_vertex(Vector3(q.x,.086,q.y))
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	puddle_shader=ShaderMaterial.new()
	puddle_shader.shader=PUDDLE
	node.material_override=puddle_shader
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _ground_pools() -> void:
	# Soft diffuse spill graded around the actual lamp positions. A single
	# vertex-alpha mesh supplements, but never substitutes for, light on props.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var footprints:Array[Vector4]=[
		Vector4(-2.64,6.12,2.78,2.58),Vector4(0.0,-4.93,3.3,4.1),
		Vector4(6.32,-5.08,2.44,2.29),Vector4(0.08,.61,1.71,2.18),
		Vector4(-9.88,-9.,2.34,2.62),Vector4(12.12,-9.,2.49,2.87)
	]
	var strengths:=PackedFloat32Array([.229,.195,.185,.074,.16,.16])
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
