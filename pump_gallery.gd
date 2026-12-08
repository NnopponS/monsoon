extends Node3D
## Enterable 2004 twin-impeller station. Static geometry batched by material.
## The amber operator handle mechanically primes the bypass, exposing green.
const TEX:=[preload("res://assets/pump/salt_concrete.jpg"),preload("res://assets/pump/flaked_jade.jpg"),preload("res://assets/pump/oxide_iron.jpg"),preload("res://assets/pump/floor_units.jpg")]
const GREY:=Color("#c2c6b6")
const JADE:=Color("#689586")
const DARK:=Color("#495651")
const OCHRE:=Color("#bc8159")
const MILK:=Color("#ded6ae")
const INK:=Color("#323b38")
const TEAL:=Color("#b9eee0")
const AMBER:=Color("#ffbe70")
const CTRL:=Vector3(2.59,1.33,-2.45)
var batches:Array[SurfaceTool]=[]
var rigid:=StaticBody3D.new()
var wheel:=Node3D.new()
var lamp:=MeshInstance3D.new()
var gauge:=MeshInstance3D.new()
var engaged:=false
var started:=false
var bypass_tween:Tween

func build()->void:
	if started:return
	started=true;rigid.name="Structure";add_child(rigid)
	for i in 5:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true
		m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.roughness=.78
		if i<4:m.albedo_texture=TEX[i]
		if i==2:m.metallic=.37
		if i==4:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		st.set_material(m);batches.append(st)
	_shell()
	_pumps()
	_flood_marks()
	_control()
	for i in batches.size():
		batches[i].index()
		var geo:=MeshInstance3D.new();geo.name="GalleryBatch"+str(i);geo.mesh=batches[i].commit()
		geo.layers=8;geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(geo)
	_lighting(Vector3(-2.58,3.32,1.6),Color("#abefde"),2.5,7.8)
	_lighting(Vector3(1.9,2.9,-3.0),Color("#ffbd77"),2.88,7.4)
func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,k:int)->void:
	var st:=batches[k];var n:=(b-a).cross(c-a).normalized()
	if n.length_squared()<.5:return
	for p:Vector3 in [a,c,b]:
		var uv:=Vector2(p.x,p.z)
		if absf(n.y)<.61:uv=Vector2(p.x if absf(n.z)>absf(n.x) else p.z,-p.y)
		st.set_uv(uv*.62);st.set_normal(n);st.set_color(col);st.add_vertex(p)
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,k:int)->void:
	_tri(a,b,c,col,k);_tri(a,c,d,col,k)
func _box(p:Vector3,sz:Vector3,c:Color,k:int,solid:=false)->void:
	var h:=sz*.5
	var v:=[p+Vector3(-h.x,-h.y,-h.z),p+Vector3(h.x,-h.y,-h.z),p+Vector3(h.x,h.y,-h.z),p+Vector3(-h.x,h.y,-h.z),p+Vector3(-h.x,-h.y,h.z),p+Vector3(h.x,-h.y,h.z),p+Vector3(h.x,h.y,h.z),p+Vector3(-h.x,h.y,h.z)]
	for f:Array in [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]]:_quad(v[f[0]],v[f[1]],v[f[2]],v[f[3]],c,k)
	if solid:
		var shape:=BoxShape3D.new();shape.size=sz
		var node:=CollisionShape3D.new();node.shape=shape;node.position=p;rigid.add_child(node)
func _pipe(a:Vector3,b:Vector3,r:float,c:Color,k:int,sides:=10,rad:float=-1.)->void:
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.85 else Vector3.RIGHT).normalized()
	var z:=axis.cross(x);var r2:=r if rad<0. else rad
	for j in sides:
		var t:=TAU*j/sides;var u:=TAU*(j+1)/sides
		var v:=x*cos(t)+z*sin(t);var w:=x*cos(u)+z*sin(u)
		_quad(a+v*r,a+w*r,b+w*r2,b+v*r2,c,k)
		_tri(b,b+v*r2,b+w*r2,c,k)
func _shell()->void:
	_box(Vector3(0,.063,0),Vector3(10,.126,16),GREY,3,true)
	for x:float in [-4.90,4.90]:
		_box(Vector3(x,2.35,0),Vector3(.20,4.7,16),GREY,0,true)
		_box(Vector3(x-signf(x)*.112,.84,0),Vector3(.04,1.53,15.94),JADE,1)
		for z:float in [-5.6,-.72,3.87]:
			_box(Vector3(x-signf(x)*.14,2.29,z),Vector3(.26,4.56,.19),DARK,2)
			# Rolled steel wall bracket with two anchor bolts at eye level.
			_box(Vector3(x-signf(x)*.25,2.17,z),Vector3(.24,.20,.35),OCHRE,2)
	for z:float in [-7.90,7.90]:
		if z<0:_box(Vector3(0,2.35,z),Vector3(9.8,4.7,.20),GREY,0,true)
		else:
			for side:float in [-1.,1.]:
				_box(Vector3(3.175*side,2.35,z),Vector3(3.65,4.7,.20),GREY,0,true)
				_box(Vector3(1.43*side,1.46,z+.10),Vector3(.15,2.92,.18),JADE,1)
			_box(Vector3(0,3.87,z),Vector3(2.72,1.66,.20),GREY,0,true)
	_box(Vector3(0,4.66,0),Vector3(10,.18,16),DARK,2,true)
	# Lamp-lit overhead trunk; elbow hangers survive multiple flood years.
	for z:float in [-6.5,-2.3,2.2,6.3]:
		_box(Vector3(0,4.39,z),Vector3(9.72,.36,.16),DARK,2)
		for x:float in [-3.7,3.7]:
			_pipe(Vector3(x,4.25,z),Vector3(x,3.72,z),.026,MILK,2,6)
	for x:float in [-3.87,-3.52]:
		_pipe(Vector3(x,3.72,-7.2),Vector3(x,3.72,7.2),.13,JADE,1)
		for z:float in [-5.5,-2.2,2.1,5.4]:_pipe(Vector3(x,3.72,z-.07),Vector3(x,3.72,z+.07),.164,OCHRE,2)
	# Rear clerestory slats with cool daylight, drain grates in the central aisle.
	for j in 5:
		var cx:=-3.75+j*1.43
		_box(Vector3(cx,3.19,-7.76),Vector3(1.21,.72,.07),INK,2)
		for row in 4:_box(Vector3(cx,2.94+row*.146,-7.71),Vector3(1.10,.047,.06),TEAL.darkened(.26),4)
	for i in 16:
		_box(Vector3(-.43,.134,-6.82+i*.84),Vector3(.42,.015,.60),INK,2)
		for j in 5:_box(Vector3(-.43,.152,-7.06+i*.84+j*.12),Vector3(.38,.025,.038),DARK.lightened(.16),2)
	# Two service bollards flank the approach; low guards are real solids.
	for side:float in [-1.,1.]:
		_pipe(Vector3(side*1.72,.08,7.38),Vector3(side*1.72,.89,7.38),.14,JADE,1)
		_pipe(Vector3(side*1.72,.64,7.38),Vector3(side*1.72,.72,7.38),.15,MILK,0)
func _pumps()->void:
	# Flood-bleached raised footings to the west of the clear pedestrian aisle.
	for z:float in [-4.2,2.08]:
		var x:=-2.85
		_box(Vector3(x,.30,z),Vector3(2.95,.38,2.35),GREY,0,true)
		_box(Vector3(x,.561,z),Vector3(2.65,.17,1.90),DARK,2)
		# Round volute, stepped housing seam, radial bolts and motor fins.
		var a:=Vector3(x+.34,1.30,z)
		_pipe(a+Vector3(0,0,-.44),a+Vector3(0,0,.49),.65,JADE,1,20)
		_pipe(a+Vector3(0,0,.47),a+Vector3(0,0,.58),.718,JADE.darkened(.14),1,20)
		_pipe(a+Vector3(0,0,.57),a+Vector3(0,0,.69),.58,JADE.lightened(.17),1,20,.38)
		for j in 10:
			var t:=TAU*j/10.;var h:=a+Vector3(cos(t)*.638,sin(t)*.638,.58)
			_pipe(h,h+Vector3.BACK*.09,.046,MILK,2,6)
		var motor:=a+Vector3(-1.06,-.13,-.08)
		_pipe(motor-Vector3.BACK*.50,motor+Vector3.BACK*.45,.45,DARK,1,16)
		for fin in 7:_pipe(motor+Vector3.BACK*(-.43+fin*.123),motor+Vector3.BACK*(-.40+fin*.123),.49,JADE.darkened(.14),1,16)
		_pipe(a+Vector3(-.01,.52,0),a+Vector3(-.01,1.18,0),.216,JADE,1,14)
		_pipe(a+Vector3(-.01,1.16,0),Vector3(-4.58,2.46,z),.23,JADE,1,14)
		# Centerline oil drips from the shaft; no ankle-high collision traps.
		_box(Vector3(x-.27,.663,z+.49),Vector3(.43,.013,.45),INK,2)
		_box(Vector3(x,.94,z-.04),Vector3(2.16,.71,1.12),DARK,2,true)
func _flood_marks()->void:
	# Handwritten flood line is a broken silt edge, not a perfectly clean stripe.
	for side:float in [-1.,1.]:
		var x:=side*4.77
		for i in 22:
			var z:=-7.70+i*.70
			var dz:=.70;var h:=1.37+.035*sin(i*.73)+.016*cos(i*2.27)
			var h2:=1.37+.035*sin((i+1)*.73)+.016*cos((i+1)*2.27)
			_quad(Vector3(x,h,z),Vector3(x,h2,z+dz),Vector3(x,h2+.033,z+dz),Vector3(x,h+.049,z),MILK.darkened(.33),0)
			if i%4==1:
				_tri(Vector3(x,h+.045,z),Vector3(x,h+.045,z+.18),Vector3(x,h-.16,z+.09),OCHRE.darkened(.19),0)
	# Readable service plaque, real pipe clamps and bundled lower return lines.
	for z:float in [-4.2,2.08]:
		var top:=Vector3(-1.46,.91,z+.55)
		_box(top,Vector3(.050,.25,.46),MILK,0)
		var mark:=Label3D.new();mark.font_size=64;mark.pixel_size=.0024;mark.outline_size=0;mark.modulate=INK;mark.text="02" if z<0 else "01";mark.rotation.y=PI*.5;mark.position=top+Vector3.RIGHT*.032;add_child(mark)
	for i in 2:
		var y:=.67+i*.27
		_pipe(Vector3(4.58,y,-7.40),Vector3(4.58,y,7.16),.067,JADE,1,8)
		for z:float in [-6.85,-4.18,-1.07,2.60,6.3]:
			_pipe(Vector3(4.58,y,z-.06),Vector3(4.58,y,z+.06),.092,OCHRE,2,8)
	for j in 7:
		var z:=-7.68;var x:=-3.85+.30*j
		_box(Vector3(x,.75,z),Vector3(.12,1.24,.13),DARK,2)
		_box(Vector3(x,.82,z+.08),Vector3(.088,.13,.045),OCHRE,2)
	# Meter plate; the engine itself stays clear and is not traversable cover.
	for k in 3:
		_pipe(Vector3(-3.22+float(k)*.16,1.70,-4.18),Vector3(-3.22+float(k)*.16,2.08,-4.18),.032,OCHRE,2,8)
		_pipe(Vector3(-3.22+float(k)*.16,2.08,-4.18),Vector3(-3.22+float(k)*.16,2.08,-4.65),.034,DARK,2,8)

func _control()->void:
	# Recessed switchgear anchors one warm decision point in a cool room.
	_box(Vector3(3.48,1.17,-3.0),Vector3(2.24,2.10,1.0),DARK,2,true)
	for i in 2:
		var x:=2.97+i*1.06
		_box(Vector3(x,1.20,-2.47),Vector3(1.04,1.87,.08),JADE.lightened(.1*i),1)
		_box(Vector3(x,1.60,-2.408),Vector3(.64,.32,.055),INK,2)
		_box(Vector3(x,1.61,-2.372),Vector3(.54,.239,.022),MILK,0)
		for j in 7:_box(Vector3(x-.21+j*.069,1.67,-2.352),Vector3(.013,.039,.012),INK,2)
		_pipe(Vector3(x-.12,1.557,-2.352),Vector3(x+.04,1.673,-2.35),.011,OCHRE,2,5)
		for j in 4:_box(Vector3(x,.61+j*.065,-2.41),Vector3(.56,.022,.042),DARK,2)
		_pipe(Vector3(x,2.08,-3.0),Vector3(x,3.77,-3.0),.071,DARK,2,9)
		_box(Vector3(x,2.26,-2.77),Vector3(.55,.074,.15),AMBER,4)
	_box(Vector3(2.61,1.15,-2.40),Vector3(.24,.34,.11),INK,2)
	wheel.name="BypassLever";wheel.position=Vector3(2.61,1.07,-2.30);add_child(wheel)
	var arm:=MeshInstance3D.new();var bar:=BoxMesh.new();bar.size=Vector3(.077,.36,.095);arm.mesh=bar
	arm.position=Vector3(0,.15,.04);var red:=StandardMaterial3D.new();red.albedo_color=Color("#d98a4d");arm.material_override=red;wheel.add_child(arm);wheel.rotation.x=-.51
	lamp.name="PressureIndicator";var bulb:=SphereMesh.new();bulb.radius=.07;bulb.height=.14;bulb.radial_segments=12;bulb.rings=5;lamp.mesh=bulb
	lamp.position=Vector3(2.91,1.16,-2.375);add_child(lamp)
	# Float gauge climbs under the glass; light changes at the same time. The
	# rectangular visual column and pointer are distinct even without color.
	_box(Vector3(3.94,1.15,-2.399),Vector3(.18,.67,.08),INK,2)
	for i in 5:_box(Vector3(4.076,.88+.12*i,-2.344),Vector3(.09,.02,.015),MILK,0)
	gauge.name="PressureFloat";var fu:=BoxMesh.new();fu.size=Vector3(.147,.056,.041);gauge.mesh=fu
	var gm:=StandardMaterial3D.new();gm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;gm.albedo_color=TEAL;gauge.material_override=gm
	gauge.position=Vector3(3.94,.91,-2.338);add_child(gauge);_set_indicator()
	var label:=Label3D.new();label.font=preload("res://assets/NotoSansThai-Regular.ttf");label.text="สูบน้ำ ๒";label.font_size=48;label.pixel_size=.0038;label.outline_size=0;label.modulate=MILK;label.position=Vector3(3.48,2.02,-2.41);add_child(label)
	for x:float in [-4.76,4.76]:
		var c:=TEAL if x<0 else AMBER
		var z:=1.4 if x<0 else -3.1
		_box(Vector3(x,2.77,z),Vector3(.16,.29,1.13),DARK,2)
		_box(Vector3(x-signf(x)*.095,2.77,z),Vector3(.11,.157,.94),c,4)
func _lighting(pos:Vector3,color:Color,power:float,reach:float)->void:
	var l:=OmniLight3D.new();l.position=pos;l.light_color=color;l.light_energy=power;l.omni_range=reach
	l.shadow_enabled=false;l.light_cull_mask=8;add_child(l)
func _set_indicator()->void:
	var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color("#9fe4bd") if engaged else AMBER;lamp.material_override=m
func restore_bypass(state:bool)->void:
	if state==engaged:return
	engaged=state
	if bypass_tween and bypass_tween.is_valid():bypass_tween.kill()
	wheel.rotation.x=.80 if engaged else -.51
	gauge.position.y=1.40 if engaged else .91
	_set_indicator()

func can_use(pos:Vector3,forward:Vector3)->bool:
	var target:=to_global(CTRL)
	return pos.distance_to(target)<=2.1 and forward.normalized().dot(pos.direction_to(target))>=.67

func use_bypass(pos:Vector3,forward:Vector3)->bool:
	if not can_use(pos,forward) or engaged:return false
	engaged=true;_set_indicator()
	bypass_tween=create_tween().set_parallel(true)
	bypass_tween.tween_property(wheel,"rotation:x",.80,.29).set_trans(Tween.TRANS_SINE)
	bypass_tween.tween_property(gauge,"position:y",1.40,.72).set_trans(Tween.TRANS_SINE)
	return true
