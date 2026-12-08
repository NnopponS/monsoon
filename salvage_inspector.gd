extends Node3D
## Physical case rendered in a bounded inspection viewport. Its hit tests
## cast through this camera to the tilted case face; the reducer owns rewards.
const SIZE:=Vector2(380,252)
var camera:=Camera3D.new()
var object:=Node3D.new()
var knob:Node3D
var lever:Node3D
var pin:Node3D
var cable_parts:Array[MeshInstance3D]=[]
var polarity:StandardMaterial3D
var gauge_light:MeshInstance3D
var lid:Node3D
var target_rotation:=Vector3.ZERO
var is_built:=false
var front_panel:MeshInstance3D
var turn_pivot:Node3D

func _material(col:Color,metal:float=0.0,rough:float=.66,skin_path:String="")->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=col;m.metallic=metal;m.roughness=rough
	if not skin_path.is_empty() and ResourceLoader.exists(skin_path):
		m.albedo_texture=load(skin_path)
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _mesh(parent:Node3D,m:Mesh,at:Vector3,mat:Material,shadow:bool=true)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=m;part.material_override=mat;part.position=at
	if m.has_meta("handle_span"):
		part.rotation.x=PI*.5
		part.scale=Vector3(float(m.get_meta("handle_span"))/.216,1.,float(m.get_meta("handle_height"))/.216)
	if not shadow:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _xyz(p:Vector2,z:float=.14)->Vector3:
	return Vector3((p.x-190.)*.01,(126.-p.y)*.01,z)

func _box(parent:Node3D,p:Vector2,dim:Vector3,mat:Material,z:float=.14)->MeshInstance3D:
	var b:=BoxMesh.new();b.size=dim
	return _mesh(parent,b,_xyz(p,z),mat)

func _rounded(parent:Node3D,p:Vector2,dim:Vector3,bevel:float,mat:Material,z:float=0.0)->MeshInstance3D:
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outlines:Array[PackedVector3Array]=[]
	var rim_normals:=PackedVector3Array()
	for plane in range(4):
		var sign_z:float=-1. if plane<2 else 1.
		var outer:bool=plane==0 or plane==3
		var inset:float=bevel if outer else 0.
		var hw:=dim.x*.5-inset;var hh:=dim.y*.5-inset
		var rz:=dim.z*.5-(0. if outer else bevel)
		var roundness:=maxf(.01,bevel*1.9-inset*.4)
		var row:=PackedVector3Array()
		for corner in 4:
			var step:=TAU*float(corner)/4.
			var q:=Vector2(signf(cos(step+.78)),signf(sin(step+.78)))*Vector2(hw-roundness,hh-roundness)
			for i in 7:
				var angle:=step+PI*.5*i/6.
				var pos:=q+Vector2(cos(angle),sin(angle))*roundness
				row.append(Vector3(pos.x,pos.y,sign_z*rz))
				if plane==0:rim_normals.append(Vector3(cos(angle),sin(angle),0.))
		outlines.append(row)
	var n:=outlines[0].size()
	for i in n:
		var j:=posmod(i+1,n)
		for band in 3:
			var row0:=outlines[band];var row1:=outlines[band+1]
			for v:Vector2i in [Vector2i(i,0),Vector2i(i,1),Vector2i(j,1),Vector2i(i,0),Vector2i(j,1),Vector2i(j,0)]:
				var face:=band+v.y
				var x:=row0[v.x] if v.y==0 else row1[v.x]
				var side:=rim_normals[v.x]
				surf.set_normal((side*.58+Vector3.BACK*(-.82 if face==0 else .82)).normalized() if face==0 or face==3 else side)
				surf.set_uv(Vector2(.5+x.x/dim.x,.5-x.y/dim.y))
				surf.add_vertex(x)
		for end in [0,3]:
			var center:=Vector3(0,0,outlines[end][i].z)
			var coords:Array=[center,outlines[end][j],outlines[end][i]] if end==3 else [center,outlines[end][i],outlines[end][j]]
			for x in coords:
				surf.set_normal(Vector3.BACK if end==3 else Vector3.FORWARD)
				surf.set_uv(Vector2(.5+x.x/dim.x,.5-x.y/dim.y))
				surf.add_vertex(x)
	if mat is StandardMaterial3D:mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	return _mesh(parent,surf.commit(),_xyz(p,z),mat)

func _disk(parent:Node3D,p:Vector2,r:float,d:float,mat:Material,z:float=.18)->MeshInstance3D:
	var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=d;c.radial_segments=40;c.rings=1
	var part:=_mesh(parent,c,_xyz(p,z),mat)
	part.rotation.x=PI*.5
	return part

func _rod(parent:Node3D,a:Vector3,b:Vector3,r:float,mat:Material)->void:
	var length:=a.distance_to(b)
	if length<.001:return
	var cylinder:=CylinderMesh.new()
	cylinder.top_radius=r;cylinder.bottom_radius=r;cylinder.height=length;cylinder.radial_segments=10;cylinder.rings=1
	var m:=_mesh(parent,cylinder,(a+b)*.5,mat)
	m.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _pivot(p:Vector2,z:float=.16)->Node3D:
	var node:=Node3D.new()
	object.add_child(node)
	node.position=_xyz(p,z)
	return node

func _point_light(dir:Vector3,color:Color,power:float)->void:
	var it:=DirectionalLight3D.new()
	it.rotation_degrees=dir;it.light_color=color;it.light_energy=power;add_child(it)

func build(mode:String)->void:
	add_child(camera)
	camera.position=Vector3(0.,0.,5.4)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=SIZE.y*.01
	camera.near=.05;camera.far=15.;camera.current=true
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#9ebdc7");env.environment.ambient_light_energy=.66
	add_child(env)
	_point_light(Vector3(-26.,-31.,-8.),Color("#ffe1b3"),1.32)
	_point_light(Vector3(28.,148.,7.),Color("#a5dfe5"),.78)
	_point_light(Vector3(19.,24.,-20.),Color("#e8f5ff"),.23)
	add_child(object)
	var wood:=_material(Color("#a57954"),.0,.81,"res://assets/characters/teak-case.png")
	var dark_wood:=_material(Color("#4b3125"),.03,.73)
	var brass:=_material(Color("#c49b65"),.59,.39,"res://assets/characters/case-metal.png")
	var black:=_material(Color("#213338"),.29,.44,"res://assets/characters/case-metal.png")
	var trim:=_material(Color("#7b6351"),.50,.49)
	var porcelain:=_material(Color("#c3bd9b"),.14,.61)
	var jade:=_material(Color("#76c6ac"),.25,.35)
	polarity=_material(Color("#eaaf65"),.25,.31)
	polarity.emission_enabled=true;polarity.emission=Color("#eab871");polarity.emission_energy_multiplier=.70
	_rounded(object,Vector2(190,129),Vector3(3.04,1.46,.45),.067,dark_wood,-.173)
	_rounded(object,Vector2(190,126),Vector3(3.00,1.46,.166),.033,wood,.090)
	front_panel=_rounded(object,Vector2(190,129),Vector3(2.70,1.17,.054),.020,black,.170)
	for p in [Vector2(62,78),Vector2(318,78),Vector2(62,181),Vector2(318,181)]:
		_disk(object,p,.039,.028,brass,.216)
		_rod(object,_xyz(p+Vector2(-2,2),.235),_xyz(p+Vector2(2,-2),.235),.008,trim)
	for x in [77.,303.]:
		_box(object,Vector2(x,65),Vector3(.235,.068,.038),trim,.203)
		for j in 7:_box(object,Vector2(x+(j-3)*2.1,65),Vector3(.007,.035,.012),brass,.229)
	match mode:
		"tuner":
			var a:=Vector2(157,127)
			_disk(object,a,.486,.077,black,.228)
			_disk(object,a,.442,.056,brass,.289)
			_disk(object,a,.405,.036,black,.332)
			for i in 40:
				var turn:=TAU*float(i)/40.
				var direction:=Vector2.UP.rotated(turn)
				var part:=_box(object,a+direction*(37. if i%10 else 35.),Vector3(.008,.052 if i%10 else .084,.009),porcelain,.359)
				part.rotation.z=-turn
			turn_pivot=_pivot(a,.36)
			var tick:=BoxMesh.new();tick.size=Vector3(.052,.082,.026)
			_mesh(turn_pivot,tick,Vector3(0,.472,0),brass)
			knob=_pivot(a,.368)
			var target:=BoxMesh.new();target.size=Vector3(.034,.323,.028)
			_mesh(knob,target,Vector3(0,.130,0),jade)
			_disk(object,a,.082,.027,brass,.383)
			_disk(object,a,.040,.034,trim,.405)
			_disk(object,Vector2(284,132),.16,.060,trim,.236)
			_disk(object,Vector2(284,132),.111,.059,brass,.282)
			gauge_light=_disk(object,Vector2(284,105),.044,.029,polarity,.257)
			lid=_pivot(Vector2(192,187),.244)
			_mesh(lid,_handle(.49,.13),Vector3.ZERO,brass)
		"jumper":
			_rounded(object,Vector2(93,116),Vector3(.46,.57,.06),.02,trim,.228)
			lever=_pivot(Vector2(93,116),.295)
			var arm:=BoxMesh.new();arm.size=Vector3(.09,.24,.07)
			_mesh(lever,arm,Vector3(0,.07,0),brass)
			_disk(object,Vector2(93,116),.14,.033,black,.247)
			_disk(object,Vector2(197,104),.154,.077,brass,.253)
			_disk(object,Vector2(197,104),.091,.079,black,.280)
			_disk(object,Vector2(126,175),.08,.047,trim,.220)
			pin=_pivot(Vector2(131,176),.313)
			var plug:=CylinderMesh.new();plug.top_radius=.045;plug.bottom_radius=.060;plug.height=.12;plug.radial_segments=18
			_mesh(pin,plug,Vector3.ZERO,brass).rotation.x=PI*.5
			var linkmat:=_material(Color("#824b3d"),.05,.89)
			var tube:=CylinderMesh.new();tube.top_radius=.023;tube.bottom_radius=.023;tube.height=1.0;tube.radial_segments=10;tube.rings=1
			for j in 14:cable_parts.append(_mesh(object,tube,Vector3.ZERO,linkmat,false))
			_disk(object,Vector2(287,116),.164,.062,trim,.236)
			_disk(object,Vector2(287,116),.107,.068,brass,.286)
			gauge_light=_disk(object,Vector2(287,89),.048,.024,polarity,.265)
		"latch":
			_rounded(object,Vector2(191,127),Vector3(2.30,.75,.086),.026,wood,.247)
			lever=_pivot(Vector2(110,154),.316);_mesh(lever,_handle(.36,.17),Vector3.ZERO,brass)
			_box(object,Vector2(202,140),Vector3(.75,.177,.048),black,.307)
			knob=_pivot(Vector2(188,140),.36)
			_mesh(knob,_handle(.31,.075),Vector3.ZERO,brass)
			pin=_pivot(Vector2(259,108),.316)
			_mesh(pin,_handle(.40,.15),Vector3.ZERO,brass)
			for i in 4:_rod(object,_xyz(Vector2(153.+i*.14*100.,156),.330),_xyz(Vector2(153.+i*.14*100.,160),.330),.009,porcelain)
			gauge_light=_disk(object,Vector2(289,168),.042,.030,polarity,.285)
	is_built=true

func _handle(span:float,height:float)->TorusMesh:
	var m:=TorusMesh.new()
	m.inner_radius=.058;m.outer_radius=.108
	m.rings=22;m.ring_segments=8
	# A cached rounded handle shape will be transformed at draw attachment time.
	m.set_meta("handle_span",span);m.set_meta("handle_height",height)
	return m

func _process(dt:float)->void:
	if is_built:object.rotation=object.rotation.lerp(target_rotation,1.-exp(-16.*dt))

func orbit(delta:Vector2)->void:
	target_rotation=Vector3(clampf(target_rotation.x-delta.y*.006,-.36,.36),clampf(target_rotation.y+delta.x*.007,-.57,.57),0.)

func design_hit(p:Vector2)->Vector2:
	# Intersect the scene's actual front plane, not a flat screen hit map.
	var vp:=p*2.
	var normal:=object.global_transform.basis.z.normalized()
	var surface:=object.to_global(Vector3(0.,0.,.30))
	var hit:Variant=Plane(normal,surface).intersects_ray(camera.project_ray_origin(vp),camera.project_ray_normal(vp))
	if hit==null:return p
	var local:Vector3=object.to_local(hit)
	return Vector2(190.+100.*local.x,126.-100.*local.y)

func update_state(state:Dictionary,grab:String,mouse:Vector2,anchor:Vector2)->void:
	var stage:=int(state.get("stage",0))
	var wrong:=not String(state.get("feedback","")).is_empty()
	if is_instance_valid(gauge_light):
		polarity.emission=Color("#e58152") if wrong else (Color("#75e9bc") if stage>=1 else Color("#e9ac61"))
		polarity.albedo_color=polarity.emission.darkened(.2)
	match String(state.get("kind","")):
		"tuner":
			var d:=Vector2.UP.rotated(float(state.get("needle",0))*TAU*.25)
			if grab=="dial" and mouse.distance_to(Vector2(157,127))>12.:d=(mouse-Vector2(157,127)).normalized()
			knob.rotation.z=-Vector2.UP.angle_to(d)
			turn_pivot.rotation.z=-float(state.get("target",0))*TAU*.25
			lid.visible=stage==1
		"jumper":
			lever.rotation.x=-.63 if stage>=1 else .60
			var at:=Vector2(197,104) if stage>=2 else (mouse if grab=="return" else Vector2(131,176))
			pin.position=_xyz(at,.330)
			var a:=_xyz(Vector2(119,179),.283)
			var b:=_xyz(Vector2(172,198),.30)
			var c:=_xyz(at,.330)
			for i in cable_parts.size():
				var t0:=float(i)/cable_parts.size()
				var t1:=float(i+1)/cable_parts.size()
				var p0:=a.lerp(b,t0).lerp(b.lerp(c,t0),t0)
				var p1:=a.lerp(b,t1).lerp(b.lerp(c,t1),t1)
				var d:=p1-p0
				var seg:=cable_parts[i]
				seg.position=(p0+p1)*.5
				seg.quaternion=Quaternion(Vector3.UP,d.normalized())
				seg.scale.y=d.length()+.008

		"latch":
			var delta:=mouse-anchor
			lever.position=_xyz(Vector2(110,154)+Vector2(0.,clampf(delta.y,-25.,0.) if grab=="lift" else (-18. if stage>=1 else 0.)),.316)
			knob.position=_xyz(Vector2(188,140)+Vector2(clampf(delta.x,0.,27.) if grab=="slide" else (22. if stage>=2 else 0.),0.),.36)
			pin.position=_xyz(Vector2(259,108)+Vector2(0.,clampf(delta.y,0.,26.) if grab=="pull" else 0.),.316)
