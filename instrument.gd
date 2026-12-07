extends Node3D
## Original field recorder. View-mounted geometry, not a drawn overlay.
var wheels: Array[Node3D] = []
var meter: MeshInstance3D
var offset := Vector3(0.27,-0.245,-0.68)
var sway := 0.0
var recoil := 0.0
var charge := 1.0
var tool_id := "recorder"
var attachment: Node3D

func _material(tone: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.roughness = 0.74
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow>0.0:
		m.emission_enabled=true
		m.emission=tone
		m.emission_energy_multiplier=glow
	return m

func _rect(parent: Node3D, at: Vector3, size: Vector3, tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	node.mesh = m
	node.material_override = _material(tone)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	return node

func _disc(parent: Node3D, at: Vector3, radius: float, height: float, tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.radial_segments=18
	m.height=height
	m.top_radius=radius
	m.bottom_radius=radius
	node.mesh=m
	node.material_override=_material(tone)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	node.rotation.x=PI/2.0
	return node

func _case(parent:Node3D, at:Vector3, size:Vector3, radius:float, cut:float, color:Color) -> MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outlines: Array[PackedVector3Array]=[]
	for s in range(4):
		var z:float=[-.5,-.5+cut/size.z,.5-cut/size.z,.5][s]*size.z
		var inset:float=cut if s==0 or s==3 else 0.0
		var line:=PackedVector3Array()
		var w:=size.x*.5-inset
		var h:=size.y*.5-inset
		var r:=maxf(.002,radius-inset)
		for n in range(4):
			var center:=Vector2(signf(cos(PI*(float(n)+.5)/2.0))*(w-r),signf(sin(PI*(float(n)+.5)/2.0))*(h-r))
			for k in range(7):
				var a:=float(n)*PI/2.0+float(k)*PI/12.0
				line.append(Vector3(center.x+cos(a)*r,center.y+sin(a)*r,z))
		outlines.append(line)
	for n in range(outlines[0].size()):
		var j: int = (n+1)%outlines[0].size()
		for s in range(3):
			var a:Vector3=outlines[s][n];var b:Vector3=outlines[s][j]
			var c:Vector3=outlines[s+1][j];var d:Vector3=outlines[s+1][n]
			for x in [a,b,c,a,c,d]:
				st.set_color(Color("#d9d9d9") if s==0 else (Color("#f7f7f7") if s==1 else Color("#f0f0f0")))
				st.add_vertex(x)
		for s in [0,3]:
			var a:Vector3=outlines[s][n]
			var b:Vector3=outlines[s][j]
			var center:=Vector3(0,0,a.z)
			for x in ([center,b,a] if s==0 else [center,a,b]):
				st.set_color(Color.WHITE)
				st.add_vertex(x)
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	var mat:=_material(color)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _perforations(host:Node3D) -> void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8):
		for j in range(10):
			var p:=Vector3(.079+float(i)*.0069,.053-float(j)*.0071,.0544)
			for n in range(8):
				var a:=TAU*float(n)/8.
				var b:=TAU*float(n+1)/8.
				mesh.add_vertex(p)
				mesh.add_vertex(p+Vector3(cos(b),sin(b),0)*.00168)
				mesh.add_vertex(p+Vector3(cos(a),sin(a),0)*.00168)
	var node:=MeshInstance3D.new()
	node.mesh=mesh.commit()
	var mat:=_material(Color("#100f0f"))
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)

func _print(parent:Node3D, at:Vector3, line:String, size:int=20, scale_factor:float=.00032, tone:Color=Color("#d1c1a0")) -> void:
	var tag:=Label3D.new()
	tag.text=line
	tag.font_size=size
	tag.pixel_size=scale_factor
	tag.outline_size=0
	tag.modulate=tone
	tag.position=at
	tag.shaded=false
	tag.double_sided=true
	parent.add_child(tag)

func _fastener(parent:Node3D, at:Vector3) -> void:
	_disc(parent,at,.0046,.0016,Color("#131b1b"))
	_disc(parent,at+Vector3.BACK*.001,.0029,.001,Color("#aca38d"))
	var notch:=_rect(parent,at+Vector3.BACK*.0018,Vector3(.0036,.0007,.001),Color("#3f3a2c"))
	notch.rotation.z=.28+at.x*12.0

func _ready() -> void:
	position=offset
	rotation=Vector3(deg_to_rad(-9.0),deg_to_rad(-13.0),deg_to_rad(-7.0))
	_case(self,Vector3.ZERO,Vector3(.324,.191,.069),.026,.009,Color("#252824"))
	_case(self,Vector3(0,.005,.038),Vector3(.315,.181,.015),.024,.004,Color("#565747"))
	_case(self,Vector3(-.035,.017,.048),Vector3(.205,.110,.013),.011,.003,Color("#bca77b"))
	_case(self,Vector3(-.035,.016,.056),Vector3(.179,.086,.006),.009,.002,Color("#152627"))
	_rect(self,Vector3(-.036,-.006,.061),Vector3(.137,.015,.004),Color("#9d8a67"))
	for x in [-.087,.018]:
		var hub := Node3D.new()
		hub.position=Vector3(x,.029,.063)
		add_child(hub)
		wheels.append(hub)
		_disc(hub,Vector3.ZERO,.021,.007,Color("#8b846e"))
		_disc(hub,Vector3(0,0,.005),.015,.003,Color("#282b25"))
		_disc(hub,Vector3(0,0,.007),.005,.002,Color("#ad9970"))
		for n in range(3):
			var beat := TAU*float(n)/3.0
			_rect(hub,Vector3(cos(beat)*.009,sin(beat)*.009,.008),Vector3(.005,.005,.002),Color("#bca77b"))
	_rect(self,Vector3(.104,.015,.047),Vector3(.061,.12,.012),Color("#292d28"))
	_perforations(self)
	_rect(self,Vector3(.110,.065,.055),Vector3(.048,.004,.002),Color("#a18c64"))
	for y in [-.076,.077]:
		for x in [-.143,.141]: _fastener(self,Vector3(x,y,.047))
	for j in range(9):
		_rect(self,Vector3(-.121+float(j)*.0173,-.054,.054),Vector3(.0009,.0035+float(j%4==0)*.002,.002),Color("#a99164"))
	_rect(self,Vector3(-.045,-.008,.063),Vector3(.083,.0009,.001),Color("#6f5943"))
	_print(self,Vector3(-.034,-.004,.066),"FIELD  ·  C-04",18,.00023,Color("#332723"))
	_print(self,Vector3(.091,-.061,.057),"SIGNAL",18,.00022)
	_print(self,Vector3(-.101,.081,.047),"RV-04",18,.00027)
	_print(self,Vector3(-.074,.083,.047),"MONO",18,.00020)
	for j in range(13):
		_rect(self,Vector3(-.106+float(j)*.014,.083,-.029),Vector3(.0022,.007,.024),Color("#34382d"))
	# Recessed jack sockets and the pinned woven carrying strap.
	for i in range(2):
		_disc(self,Vector3(.128-float(i)*.011,-.037,.053),.0039,.003,Color("#151a1a"))
		_disc(self,Vector3(.128-float(i)*.011,-.037,.055),.0018,.002,Color("#b59460"))
	_case(self,Vector3(.145,-.077,-.007),Vector3(.047,.018,.054),.006,.003,Color("#494038"))
	for j in range(7):
		_rect(self,Vector3(.150+float(j)*.0021,-.066,-.010),Vector3(.001,.001,.030),Color("#9a7858"))
	_rect(self,Vector3(-.051,-.064,.048),Vector3(.171,.017,.008),Color("#151e1e"))
	meter=_rect(self,Vector3(-.050,-.064,.055),Vector3(.157,.009,.005),Color("#82e9b7"))
	meter.material_override=_material(Color("#82e9b7"),0.6)
	for i in range(3):
		_rect(self,Vector3(-.102+float(i)*.041,.104,-.006),Vector3(.028,.012,.029),Color("#9e8462"))
	_disc(self,Vector3(.111,-.053,.055),.011,.008,Color("#cb8969"))

func tick(dt: float, moving: float, signal_charge: float) -> void:
	charge=clampf(signal_charge/100.0,0.01,1.0)
	sway+=dt*moving*1.15
	recoil=move_toward(recoil,0.0,dt*3.1)
	position=offset+Vector3(sin(sway)*0.006,cos(sway*2.0)*0.005-recoil*0.062,recoil*.04)
	rotation.x=deg_to_rad(-9.0)+recoil*.20
	meter.scale.x=charge
	meter.position.x=-.128+.078*charge
	for wheel in wheels: wheel.rotation.z+=dt*(2.6+recoil*14.0)

func change_tool(id: String, tint: Color) -> void:
	if id==tool_id: return
	tool_id=id
	meter.material_override=_material(tint,0.6)
	if is_instance_valid(attachment): attachment.queue_free()
	if id=="recorder": return
	attachment=Node3D.new()
	attachment.position=Vector3(-.082,.116,0.027)
	add_child(attachment)
	match id:
		"bell":
			_disc(attachment,Vector3.ZERO,.043,.038,Color("#aa8050"))
			_disc(attachment,Vector3(0,0,.022),.033,.008,tint)
			_disc(attachment,Vector3(0,0,.027),.026,.0012,Color("#4b392b"))
			for k in range(10):
				var a:=TAU*float(k)/10.
				_disc(attachment,Vector3(cos(a)*.032,sin(a)*.032,.028),.0022,.0012,Color("#d6b184"))
			_disc(attachment,Vector3(0,0,.031),.011,.004,tint)
		"lantern":
			_rect(attachment,Vector3.ZERO,Vector3(.097,.057,.048),Color("#322a39"))
			_case(attachment,Vector3(.0,.0,.027),Vector3(.068,.034,.009),.006,.002,tint)
			for k in range(7):
				_rect(attachment,Vector3(-.024+float(k)*.008,.000,.033),Vector3(.0017,.027,.0025),Color("#2c2537"))
			_print(attachment,Vector3(.028,.018,.034),"L2",15,.00020)
		"thread":
			_disc(attachment,Vector3.ZERO,.035,.025,Color("#27453d"))
			_disc(attachment,Vector3(0,0,.012),.021,.012,tint)
			for k in range(5): _disc(attachment,Vector3(0,0,.019+float(k)*.0013),.027-float(k)*.0032,.0015,Color("#9cbf8c") if k%2==0 else Color("#426f60"))
			_fastener(attachment,Vector3(0,0,.028))

func flash() -> void:
	recoil=1.0
