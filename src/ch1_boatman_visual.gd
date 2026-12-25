extends Node3D
## SCN-M05, physical art only; feet at origin, deck at y=0, faces local +Z.
## present() never advances the encounter, triggers damage, or emits audio.
const DONOR = preload("res://assets/ch1_boatman/boat_hauler.glb")
const HAWSE_SHADER = preload("res://assets/ch1_boatman/hawser.gdshader")
const HALF_WIDTH := .82
const REACH := 4.2
const BELL_POST := Vector3(1.26, 0.0, 2.9)
var phase := "approach"
var elapsed := 0.
var crew: Node3D
var rig: Skeleton3D
var bones := {}
var rope := MeshInstance3D.new()
var rope_mat := ShaderMaterial.new()
var bell_pivot := Node3D.new()
var bell_strike:=AudioStreamPlayer3D.new()
var iron := StandardMaterial3D.new()
var oak := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var cloth := StandardMaterial3D.new()
var knots := StandardMaterial3D.new()
var post_collision := CollisionShape3D.new()
var tether := Node3D.new()
var fixture_only := false
var tether_left := true
var built := false
var left_grip := Vector3.ZERO
var right_grip := Vector3.ZERO
var front := 0.
var rise := 0.
var _prev_phase := ""
var _prev_tick := -1

func release_bell_audio():
	if is_instance_valid(bell_strike):
		bell_strike.stop()
		bell_strike.stream=null

func _exit_tree():
	release_bell_audio()

func _ready() -> void:
	crew=DONOR.instantiate()
	crew.name="Hauler"; crew.rotation.y=PI; add_child(crew)
	rig=crew.find_children("*","Skeleton3D",true,false)[0]
	for i in rig.get_bone_count():
		bones[rig.get_bone_name(i)]=i
	rope.name="BlackMooringBight";rope_mat.shader=HAWSE_SHADER;rope.material_override=rope_mat
	add_child(rope)
	_material(oak,Color("#544738"),.75)
	_material(iron,Color("#494442"),.55,.45)
	_material(brass,Color("#99805a"),.44,.62)
	_material(cloth,Color("#8f8472"),.85)
	_material(knots,Color("#6f604e"),.8)
	_fixture()
	# the drag-lane must be READABLE before the first sweep: years of wet rope
	# leave a blackened wear-strip on the deck exactly where it is unsafe to stand
	var lane := MeshInstance3D.new()
	var lmesh := PlaneMesh.new()
	lmesh.size = Vector2(HALF_WIDTH * 2.0, REACH - 0.2)
	lane.mesh = lmesh
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(0.05, 0.04, 0.05, 0.42)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lane.material_override = lmat
	lane.name = "RopeDragLane"
	lane.position = Vector3(0, 0.015, (REACH + 0.28) / 2.0)
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lane)
	built=true
	if fixture_only:
		present_fixture(tether_left)
	else:
		present(phase,elapsed)

func _material(m:StandardMaterial3D, color:Color, r:float, metal:float=0.) -> void:
	m.albedo_color=color;m.roughness=r;m.metallic=metal

func _part(p:Node3D, id:String, m:Mesh, material:Material, at:Vector3) -> MeshInstance3D:
	var out:=MeshInstance3D.new();out.name=id;out.mesh=m;out.material_override=material;out.position=at;p.add_child(out)
	return out

func _shaft(p:Node3D,id:String,a:Vector3,b:Vector3,r1:float,r2:float,mat:Material,n:int=12) -> MeshInstance3D:
	var cyl:=CylinderMesh.new();cyl.bottom_radius=r1;cyl.top_radius=r2;cyl.height=a.distance_to(b);cyl.radial_segments=n;cyl.rings=0
	var out:=_part(p,id,cyl,mat,(a+b)*.5);out.quaternion=Quaternion(Vector3.UP,(b-a).normalized());return out

func _box(p:Node3D,id:String,at:Vector3,size:Vector3,mat:Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new();mesh.size=size;return _part(p,id,mesh,mat,at)

func _fixture() -> void:
	# A real timber bell-post, deliberately on the safe side of the slipway.
	var post:=Node3D.new();post.name="SlipBellPost";post.position=BELL_POST;add_child(post)
	var timber_body:=StaticBody3D.new();timber_body.name="TimberCollision";timber_body.collision_layer=1;timber_body.collision_mask=0;post.add_child(timber_body)
	var cylinder:=CylinderShape3D.new();cylinder.radius=.08;cylinder.height=1.78
	post_collision.shape=cylinder;post_collision.position=Vector3(0,.89,0);timber_body.add_child(post_collision)
	visibility_changed.connect(_fixture_visibility_changed)
	_fixture_visibility_changed()
	_shaft(post,"Timber",Vector3.ZERO,Vector3(-.018,1.87,.016),.076,.071,oak,8)
	_shaft(post,"TenonedArm",Vector3(-.38,1.72,.02),Vector3(.095,1.77,.02),.047,.042,oak,8)
	_shaft(post,"Brace",Vector3(-.01,1.50,.02),Vector3(-.25,1.73,.02),.025,.030,oak,8)
	for i in 5:
		_shaft(post,"Whipping%d"%i,Vector3(-.018,1.74+i*.012,.016),Vector3(-.018,1.751+i*.012,.016),.075,.075,knots)
	_shaft(post,"IronEye",Vector3(-.32,1.66,.02),Vector3(-.32,1.73,.02),.014,.015,iron)
	bell_pivot.name="SwingingCastBell";bell_pivot.position=Vector3(-.32,1.66,.02);post.add_child(bell_pivot)
	# A real recorded impact. Only the accepted input plays it; animation never triggers it.
	bell_strike.name="RecordedBellStrike"
	bell_strike.stream=preload("res://assets/ch1_boatman/brass_bell_strike.ogg")
	bell_strike.max_polyphony=1;bell_strike.unit_size=3.;bell_strike.max_distance=18.
	bell_strike.volume_db=-6.;bell_strike.position=Vector3(0,-.15,0)
	bell_strike.bus=AudioMix.bus_name("SFX")
	bell_pivot.add_child(bell_strike)
	# Lathed reverse profile leaves a true hollow mouth, not a solid cylinder cap.
	var sections=[Vector2(.017,0),Vector2(.020,-.035),Vector2(.062,-.048),Vector2(.072,-.083),Vector2(.084,-.15),Vector2(.115,-.206),Vector2(.132,-.218),Vector2(.131,-.231),Vector2(.12,-.237),Vector2(.106,-.211),Vector2(.076,-.16),Vector2(.057,-.09),Vector2(.033,-.07)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(sections.size()-1):
		for i in 32:
			var a:float=TAU*i/32.;var b:float=TAU*(i+1)/32.
			var q:Vector2=sections[j];var r:Vector2=sections[j+1]
			var pts:=[Vector3(q.x*cos(a),q.y,q.x*sin(a)),Vector3(q.x*cos(b),q.y,q.x*sin(b)),Vector3(r.x*cos(b),r.y,r.x*sin(b)),Vector3(r.x*cos(a),r.y,r.x*sin(a))]
			for k in [0,2,1,0,3,2]:
				st.add_vertex(pts[k])
	st.generate_normals()
	brass.cull_mode=BaseMaterial3D.CULL_DISABLED
	_part(bell_pivot,"FlaredBronzeShell",st.commit(),brass,Vector3.ZERO)
	_shaft(bell_pivot,"BellClapper",Vector3(0,-.058,0),Vector3(0,-.252,0),.009,.018,iron)
	var pull:=_shaft(bell_pivot,"LinenPull",Vector3(0,-.24,0),Vector3(.015,-.42,.008),.01,.011,cloth)
	pull.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fixed mooring line, separate from the hauler's moving bight: seat two
	# turns around the actual timber and a half-hitch locking the tail.
	tether.name="KnottedMarkedEvidence";post.add_child(tether)
	var path:=PackedVector3Array()
	for i in 84:
		var q:=i/83.;var a:float=-.4+q*TAU*2.3
		path.push_back(Vector3(.083*cos(a)-.012,.81+.115*q,.083*sin(a)+.01))
	var end:=path[path.size()-1]
	for i in range(1,21):
		var q:=i/20.;var a:=TAU*q
		path.push_back(end+Vector3(-.020*sin(a),-.025*(1.-cos(a))-.04*q,.032*sin(a)+.035*q))
	var tail:=path[path.size()-1]
	for i in range(1,21):
		var q:=i/20.
		path.push_back(tail+Vector3(-.022*sin(PI*q),-.32*q,.028*sin(PI*q)+.012*q))
	var loop:=MeshInstance3D.new();loop.name="CirclingTimber";loop.material_override=rope_mat;tether.add_child(loop)
	loop.mesh=_tube(path,.017)
	var token:=_box(tether,"NotchedMarker",path[path.size()-1]-Vector3(0,.036,0),Vector3(.067,.094,.016),oak)
	token.rotation.z=.13
	for i in 3:
		var score:=_box(token,"IncisedLine",Vector3(-.015+i*.013,0,.008),Vector3(.003,.046,.002),cloth)
		score.rotation.z=.15
	# Recessed boat-runner cheeks: dark, narrow, and visible BEFORE the bight rises.
	for side in [-1.,1.]:
		for k in 3:
			var z:=.30+k*1.30
			var shoe:=_box(self,"SlipRunner",Vector3(side*(HALF_WIDTH+.075),.013,z+.62),Vector3(.056,.028,1.23),oak)
			shoe.rotation.y=side*.005*sin(k)
			for off in [.12,1.12]:
				_shaft(self,"IronPin",Vector3(side*(HALF_WIDTH+.075),.027,z+off),Vector3(side*(HALF_WIDTH+.075),.032,z+off),.012,.012,iron,8)

func _rot(id:String, pitch:float, yaw:float, roll:float) -> void:
	var idx:int=bones[id]
	rig.set_bone_pose_rotation(idx,rig.get_bone_rest(idx).basis.get_rotation_quaternion()*Quaternion.from_euler(Vector3(pitch,yaw,roll)))

func _hand(id:String) -> Vector3:
	var idx:int=bones[id]
	# Curled donor fingers extend along -Y, palm points inwards from wrist.
	var sx:=1. if id.ends_with("_L") else -1.
	return to_local(rig.to_global(rig.get_bone_global_pose(idx)*Vector3(.015*sx,-.073,-.005)))

func _fixture_visibility_changed() -> void:
	if is_instance_valid(post_collision):
		post_collision.set_deferred("disabled",not is_visible_in_tree())

func present_fixture(rope_left:bool) -> void:
	fixture_only=true;tether_left=rope_left;phase="cleared";elapsed=1.
	if not built:return
	visible=true;crew.visible=false;rope.visible=false;tether.visible=rope_left
	_prev_phase="";_prev_tick=-1;bell_pivot.rotation.z=0.

var _sweep_spray: MeshInstance3D = null
var _bell_wave: MeshInstance3D = null

func _ensure_vfx_nodes() -> void:
	if _sweep_spray == null and built:
		_sweep_spray = MeshInstance3D.new()
		_sweep_spray.name = "SweepSprayLine"
		var pm := BoxMesh.new()
		pm.size = Vector3(HALF_WIDTH * 1.9, 0.08, 0.22)
		_sweep_spray.mesh = pm
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color = Color(0.86, 0.94, 0.96, 0.0)
		_sweep_spray.material_override = sm
		_sweep_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sweep_spray)
	if _bell_wave == null and built:
		_bell_wave = MeshInstance3D.new()
		_bell_wave.name = "BellShockwave"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22; tm.outer_radius = 0.28; tm.rings = 24
		_bell_wave.mesh = tm
		var wm := StandardMaterial3D.new()
		wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.albedo_color = Color(1.0, 0.84, 0.38, 0.0)
		_bell_wave.material_override = wm
		_bell_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bell_wave.position = BELL_POST + Vector3(-0.32, 1.50, 0.02)
		_bell_wave.visible = false
		add_child(_bell_wave)

func play_bell_ring_vfx() -> void:
	_ensure_vfx_nodes()
	if _bell_wave == null or not is_inside_tree(): return
	_bell_wave.visible = true
	_bell_wave.scale = Vector3.ONE * 0.4
	var wm := _bell_wave.material_override as StandardMaterial3D
	if wm: wm.albedo_color.a = 0.85
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bell_wave, "scale", Vector3.ONE * 5.2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if wm: tw.tween_property(wm, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(func():
		if is_instance_valid(_bell_wave): _bell_wave.visible = false)

func present(state:String, progress:float) -> void:
	fixture_only=false;tether_left=true
	phase=state;elapsed=clampf(progress,0.,1.)
	if not built: return
	_ensure_vfx_nodes()
	visible=true;tether.visible=true
	# Clear diegetic bell cue during recovery (readable even muted)
	if state == "recovery":
		brass.emission_enabled = true
		brass.emission = Color(1.0, 0.78, 0.28)
		brass.emission_energy_multiplier = 0.9 + 1.2 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.014))
	elif brass.emission_enabled:
		brass.emission_enabled = false
	# Deterministic 96-sample movement (no idle redraw when state is unchanged).
	var t:=elapsed;var tick:=roundi(t*96.)
	if _prev_phase==state and _prev_tick==tick: return
	_prev_phase=state;_prev_tick=tick
	crew.visible=state!="cleared";rope.visible=crew.visible
	bell_pivot.rotation.z=.25*sin(t*TAU*2.3)*(1.-t) if state=="stagger" else 0.
	if not crew.visible:
		if _sweep_spray: _sweep_spray.visible = false
		return
	var wind:=0.;var bow:=.22;var twist:=.1;var pull:=0.;front=.28;rise=.13
	match state:
		"approach":
			bow=.46+.08*sin(t*PI);front=.28+.22*(1.-t)
		"warning":
			wind=smoothstep(0.,.75,t);bow=lerpf(.46,.18,wind);twist=lerpf(.1,-.55,wind)
			rise=lerpf(.13,.70,wind)
		"sweep":
			wind=1.-smoothstep(0.,.65,t);pull=sin(t*PI);bow=lerpf(.18,.58,smoothstep(0.,.6,t));twist=lerpf(-.55,.39,t)
			front=lerpf(.28,REACH,t);rise=lerpf(.70,.36,t)+.13*pull
		"recovery":
			front=lerpf(REACH,.28,smoothstep(0.,1.,t));rise=lerpf(.36,.13,t);bow=lerpf(.58,.46,t);twist=lerpf(.39,.1,t)
		"stagger":
			front=lerpf(1.30,.28,t);rise=.13;bow=-.18+.42*t;twist=-.22*(1.-t);wind=.25*(1.-t)
	if _sweep_spray:
		var sp_on := (state == "sweep")
		_sweep_spray.visible = sp_on
		if sp_on:
			_sweep_spray.position = Vector3(0.0, 0.06, front)
			var sm := _sweep_spray.material_override as StandardMaterial3D
			if sm: sm.albedo_color.a = 0.42 * sin(t * PI)
	_rot("spine",-bow*.45,twist*.30,wind*.09)
	_rot("chest",-bow*.55,twist*.70,wind*.07)
	_rot("neck",-.20,0.,.04)
	_rot("head",-.23+wind*.23,-twist*.45,-wind*.10)
	_rot("arm_L",.39+wind*.34+pull*.36,-.08,.15+wind*.06)
	_rot("elbow_L",.56+wind*.36,-.06,.12)
	_rot("wrist_L",-.27,0.,.09)
	_rot("arm_R",.68+wind*1.08+pull*.35,.04,-.17)
	_rot("elbow_R",.44+wind*.61,.08,-.10)
	_rot("wrist_R",-.21,.0,-.12)
	_rot("thigh_L",.23,0.,-.09);_rot("knee_L",-.35,0.,0.);_rot("ankle_L",.12,0.,0.)
	_rot("thigh_R",-.14,0.,.13);_rot("knee_R",-.11,0.,0.);_rot("ankle_R",.25,0.,0.)
	crew.position.y=-.024
	left_grip=_hand("wrist_R");right_grip=_hand("wrist_L")
	_geometry(t)

func _geometry(t:float) -> void:
	# A single continuous bight runs from one gripping palm, crosses the lane at
	# the encounter's traveling front, and returns to the opposite palm.
	var points:=PackedVector3Array()
	for j in 2:
		var signx:float=-1. if j==0 else 1.
		var hand:Vector3=left_grip if j==0 else right_grip
		var row:=PackedVector3Array()
		var bottom:=Vector3(signx*HALF_WIDTH,rise+.08*signx,front)
		for i in 25:
			var q:=i/24.;var p:=hand.lerp(bottom,q);p.x=lerpf(hand.x,signx*HALF_WIDTH,sin(q*PI*.5))
			p.y=maxf(.034,p.y-(.21+.44*maxf(0.,front-.8)/REACH)*sin(q*PI))
			p.z+=.10*sin(q*PI)
			row.push_back(p)
		if j==0:
			points.append_array(row)
			for i in range(1,17):
				var q:=i/16.
				points.push_back(Vector3(lerpf(-HALF_WIDTH,HALF_WIDTH,q),maxf(.04,rise+lerpf(-.08,.08,q)-.14*sin(q*PI)),front+.13*sin(q*PI)))
		else:
			row.reverse();row.remove_at(0);points.append_array(row)
	# Round the corners where the rope turns back; it has no rigid elbow.
	for j in 4:
		var soft:=points.duplicate()
		for i in range(1,points.size()-1): soft[i]=points[i-1]*.24+points[i]*.52+points[i+1]*.24
		points=soft
	rope.mesh=_tube(points,.029)

func _tube(points:PackedVector3Array,radius:float) -> ArrayMesh:
	var verts:=PackedVector3Array();var norms:=PackedVector3Array();var uvs:=PackedVector2Array();var faces:=PackedInt32Array()
	var distance:=0.;const SIDES:=9
	for i in points.size():
		if i:distance+=points[i].distance_to(points[i-1])
		var axis:=(points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
		var u:=axis.cross(Vector3.UP)
		if u.length_squared()<.001:u=axis.cross(Vector3.RIGHT)
		u=u.normalized();var v:=axis.cross(u).normalized()
		for k in SIDES+1:
			var a:=k*TAU/SIDES;var normal:=u*cos(a)+v*sin(a)
			verts.push_back(points[i]+normal*(radius+radius*.07*cos(3.*a+58.*distance)));norms.push_back(normal);uvs.push_back(Vector2(float(k)/SIDES,distance))
			if i and k:
				var e:=i*(SIDES+1)+k;faces.append_array(PackedInt32Array([e-SIDES-2,e,e-SIDES-1,e-SIDES-2,e-1,e]))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms;arrays[Mesh.ARRAY_TEX_UV]=uvs;arrays[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh
