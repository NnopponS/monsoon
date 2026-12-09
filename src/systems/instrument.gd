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
var fire_keys: Array[MeshInstance3D] = []
var signal_glass: MeshInstance3D
var signal_mat: StandardMaterial3D
var pulse_rings: Array[MeshInstance3D] = []
var ring_mats: Array[StandardMaterial3D] = []
var pulse_t := 1.0
var display_charge := 1.0
var fire_tint := Color("#82e9b7")
var _windup_angle:=0.0
var _motion_reduced:=false
var hands:Node3D
var lowered:=false
var lower_progress:=0.
var cell_tray:Node3D
var overload_style:Node3D
var regular_parts:Array[Node3D]=[]
var base_parts:Array[Node]=[]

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

func _cyl(parent: Node3D, at: Vector3, top_radius: float, bottom_radius: float, height: float, tone: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.radial_segments=20
	m.height=height
	m.top_radius=top_radius
	m.bottom_radius=bottom_radius
	node.mesh=m
	node.material_override=_material(tone)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	node.rotation=rot
	return node

func _sphere(parent: Node3D, at: Vector3, radius: float, tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius=radius
	m.height=radius*2.0
	m.radial_segments=16
	m.rings=8
	node.mesh=m
	node.material_override=_material(tone)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	return node

func _hoop(parent: Node3D, at: Vector3, inner: float, outer: float, tone: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius=inner
	m.outer_radius=outer
	m.rings=20
	m.ring_segments=8
	node.mesh=m
	node.material_override=_material(tone)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	node.rotation=rot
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
	var holder:=get_parent().get_parent()
	_motion_reduced=bool(holder.reduced_motion) if holder!=null and "reduced_motion" in holder else false
	rotation=Vector3(deg_to_rad(-9.0),deg_to_rad(-13.0),deg_to_rad(-7.0))
	hands=preload("res://src/systems/recorder_hands.gd").new()
	add_child(hands)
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
	# An external field-pack: two ceramic insulators, brass contacts and a
	# ribbed pull-tab. It slides free of its fixed cradle on a cell change.
	var cradle:=_case(self,Vector3(.002,-.107,.007),Vector3(.147,.035,.075),.009,.002,Color("#353a35"))
	cell_tray=Node3D.new()
	cradle.add_child(cell_tray)
	_case(cell_tray,Vector3(0,-.009,.014),Vector3(.133,.031,.076),.008,.002,Color("#867550"))
	for x:float in [-.044,.044]:
		_disc(cell_tray,Vector3(x,-.008,.055),.010,.006,Color("#c5bfa2"))
		_disc(cell_tray,Vector3(x,-.008,.059),.005,.004,Color("#b79355"))
	for n in range(5):
		_rect(cell_tray,Vector3((n-2)*.008,-.010,.055),Vector3(.003,.015,.005),Color("#404640"))
	for i in range(3):
		fire_keys.append(_rect(self,Vector3(-.102+float(i)*.041,.104,-.006),Vector3(.028,.012,.029),Color("#9e8462")))
	signal_glass=_disc(self,Vector3(.111,-.053,.055),.011,.008,Color("#cb8969"))
	signal_mat=_material(Color("#bd765b"),.22)
	signal_glass.material_override=signal_mat
	if not _motion_reduced:
		# Two pooled local wavefronts; no camera shake and no full-screen flash.
		var hoop:=TorusMesh.new();hoop.inner_radius=.115;hoop.outer_radius=.120
		hoop.rings=32;hoop.ring_segments=8
		for i in range(2):
			var ring:=MeshInstance3D.new();ring.mesh=hoop;ring.visible=false
			ring.rotation.x=PI*.5
			ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tone:=StandardMaterial3D.new();tone.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			tone.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			tone.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
			ring.material_override=tone
			get_parent().add_child.call_deferred(ring)
			pulse_rings.append(ring);ring_mats.append(tone)

	for item:Node in get_children():
		if item!=hands:base_parts.append(item)

func set_overload_style(enabled:bool) -> void:
	if not is_instance_valid(overload_style):
		if not enabled:return
		for item:Node in get_children():
			if item is Node3D and item!=hands:regular_parts.append(item)
		overload_style=preload("res://src/systems/signal_cast_viewmodel.gd").new()
		add_child(overload_style)
		overload_style.set_tint(fire_tint)
	if overload_style.visible==enabled and enabled and not regular_parts[0].visible:return
	overload_style.visible=enabled
	for item:Node3D in regular_parts:
		if is_instance_valid(item):item.visible=not enabled
	if is_instance_valid(attachment):attachment.visible=not enabled

func flare_socket() -> Vector3:
	if is_instance_valid(overload_style) and overload_style.visible and is_instance_valid(overload_style.tip):
		return overload_style.tip.global_position
	return Vector3.INF

func set_holster(state:bool,instant:bool=false)->void:
	lowered=state
	if instant or _motion_reduced:lower_progress=1. if state else 0.

func tick(dt: float, moving: float, signal_charge: float, refit_progress:float=-1.) -> void:
	var pull:=sin(PI*clampf(refit_progress,0.,1.)) if refit_progress>=0. and not _motion_reduced else 0.
	cell_tray.position=Vector3(0,-pull*.042,pull*.052)
	cell_tray.rotation.x=-.26*pull
	charge=clampf(signal_charge/100.0,0.01,1.0)
	display_charge=lerpf(display_charge,charge,1.-exp(-15.*dt))
	pulse_t=minf(1.0,pulse_t+dt)
	var fired:=pulse_t<.49
	recoil=(pulse_t/.085)*exp(1.0-pulse_t/.085) if fired and not _motion_reduced else 0.
	var walking:=clampf(moving/8.,0.,1.) if not _motion_reduced else 0.
	sway=fposmod(sway+dt*(1.3+minf(moving,11.)*1.55),TAU)
	var bias:=Vector3(sin(sway)*.007,(cos(sway*2.)-.5)*.005,0.)*walking
	lower_progress=move_toward(lower_progress,1. if lowered else 0.,dt*3.5) if not _motion_reduced else (1. if lowered else 0.)
	position=offset+bias+Vector3(-recoil*.011,-recoil*.035-.71*smoothstep(0.,1.,lower_progress),recoil*.035)
	rotation.x=deg_to_rad(-9.0)+recoil*.11
	rotation.z=deg_to_rad(-7.0)+sin(sway)*.015*walking
	if is_instance_valid(hands):hands.pose(sway,walking,recoil,_motion_reduced)
	if is_instance_valid(overload_style) and overload_style.visible:overload_style.present(charge,refit_progress,recoil,_motion_reduced)
	meter.scale.x=display_charge
	meter.position.x=-.128+.078*display_charge
	_windup_angle=fposmod(_windup_angle+dt*(.1+(9.0*exp(-pulse_t*6.6) if fired else .1)),TAU)
	if not _motion_reduced:
		for wheel in wheels: wheel.rotation.z=-_windup_angle
	var electrical:=exp(-pulse_t*9.2) if not _motion_reduced else 0.
	signal_mat.emission_energy_multiplier=.19+electrical*.61
	for idx in fire_keys.size():
		fire_keys[idx].position.y=.104-recoil*.007 if idx==0 else .104
	for i in pulse_rings.size():
		var ring:=pulse_rings[i]
		ring.visible=visible and (not is_instance_valid(overload_style) or not overload_style.visible) and pulse_t>=.028+i*.058 and pulse_t<.37+i*.044
		if not ring.visible: continue
		var u:=clampf((pulse_t-.028-i*.058)/.32,0.,1.)
		var spread:=1.7 if tool_id=="bell" else (.54 if tool_id=="lantern" else 1.)
		ring.position=Vector3(lerpf(.14,0.,u),lerpf(-.11,0.,u),-.77-u*2.26)
		ring.scale=Vector3.ONE*(.26+u*(3.1 if i==0 else 2.8))*spread
		ring_mats[i].albedo_color=Color(fire_tint,.32*(1.-u)*(1.-u))
	if not visible:
		for ring in pulse_rings: ring.hide()

func _exit_tree() -> void:
	for ring in pulse_rings:
		if is_instance_valid(ring): ring.queue_free()

func change_tool(id: String, tint: Color) -> void:
	if id==tool_id: return
	tool_id=id
	fire_tint=tint
	if is_instance_valid(overload_style):overload_style.set_tint(tint)
	meter.material_override=_material(tint,0.6)
	if is_instance_valid(attachment):
		attachment.queue_free()
		attachment=null
	for item:Node in base_parts:
		if item is Node3D:item.visible=id=="recorder"
	if id=="recorder": return
	attachment=Node3D.new()
	attachment.position=Vector3(0,-.002,.018)
	add_child(attachment)
	attachment.visible=not is_instance_valid(overload_style) or not overload_style.visible
	match id:
		"bell":
			# A hand-held storm bell is a different silhouette, not a recorder skin.
			_cyl(attachment,Vector3(0,-.012,.008),.050,.067,.105,Color("#8f6534"))
			_cyl(attachment,Vector3(0,-.067,.008),.071,.075,.018,Color("#c09052"))
			_cyl(attachment,Vector3(0,.049,.008),.017,.021,.026,Color("#5d3d25"))
			_sphere(attachment,Vector3(0,-.083,.008),.017,tint)
			_cyl(attachment,Vector3(0,-.052,.008),.006,.006,.055,Color("#33251f"))
			_hoop(attachment,Vector3(0,.094,.002),.025,.031,Color("#7a5330"),Vector3(PI/2.0,0,0))
			_rect(attachment,Vector3(0,.067,.008),Vector3(.022,.035,.018),Color("#503524"))
			for k in range(12):
				var a:=TAU*float(k)/12.
				_cyl(attachment,Vector3(cos(a)*.058,-.071,.008+sin(a)*.058),.0022,.0022,.008,Color("#d3a96f"),Vector3(PI/2.0,0,-a))
			_print(attachment,Vector3(-.026,.005,.070),"STORM",15,.00018,Color("#2b1f18"))
		"lantern":
			# Mirror lantern: a caged reflector and handle, with the lens facing the player.
			_rect(attachment,Vector3(0,-.008,.002),Vector3(.112,.128,.074),Color("#272733"))
			_case(attachment,Vector3(0,-.006,.043),Vector3(.086,.094,.012),.009,.002,Color("#715b45"))
			_disc(attachment,Vector3(0,-.006,.052),.038,.007,tint)
			_disc(attachment,Vector3(0,-.006,.057),.026,.003,Color("#f3d9ff"))
			for x in [-.047,.047]: _rect(attachment,Vector3(x,-.006,.050),Vector3(.006,.104,.008),Color("#1a1d24"))
			for y in [-.052,.040]: _rect(attachment,Vector3(0,y,.050),Vector3(.102,.006,.008),Color("#1a1d24"))
			_hoop(attachment,Vector3(0,.091,.000),.029,.035,Color("#4a3c35"),Vector3(PI/2.0,0,0))
			_rect(attachment,Vector3(0,.059,.000),Vector3(.026,.031,.022),Color("#342b2d"))
			for k in range(6):
				var x:=-.032+float(k)*.0128
				_rect(attachment,Vector3(x,-.006,.061),Vector3(.002,.075,.002),Color("#3c3145"))
			_print(attachment,Vector3(.032,-.067,.047),"MIRROR",14,.00017,Color("#d6c1de"))
		"thread":
			# Jade spool and copper binding kit: broad spool, wound thread, wire spurs.
			_cyl(attachment,Vector3(0,-.006,.008),.035,.035,.092,Color("#24443d"),Vector3(PI/2.0,0,0))
			_cyl(attachment,Vector3(0,-.006,.061),.052,.052,.012,Color("#6f5a3d"),Vector3(PI/2.0,0,0))
			_cyl(attachment,Vector3(0,-.006,-.045),.052,.052,.012,Color("#6f5a3d"),Vector3(PI/2.0,0,0))
			for k in range(8):
				var z:=-.027+float(k)*.010
				_hoop(attachment,Vector3(0,-.006,z),.034+float(k%3)*.0015,.037+float(k%3)*.0015,tint if k%2==0 else Color("#8aa883"),Vector3(PI/2.0,0,0))
			_cyl(attachment,Vector3(.064,.020,.010),.008,.008,.092,Color("#9b6c42"),Vector3(0,0,.72))
			_cyl(attachment,Vector3(-.064,.020,.010),.008,.008,.092,Color("#9b6c42"),Vector3(0,0,-.72))
			for side in [-1.,1.]:
				_rect(attachment,Vector3(side*.061,-.020,.044),Vector3(.006,.071,.006),Color("#b9854d"))
				_sphere(attachment,Vector3(side*.061,-.060,.044),.009,tint)
			_print(attachment,Vector3(-.031,.047,.055),"JADE",15,.00018,Color("#d8e8c8"))

func flash() -> void:
	pulse_t=0.0
