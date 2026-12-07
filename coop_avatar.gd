extends Node3D
## Remote expedition member. Cosmetic rig; all game outcomes are host-owned.
var target_pos:=Vector3.ZERO
var target_yaw:=0.0
var body:Node3D
var arms:Array[Node3D]=[]
var title:Label3D
var gait:=0.0
var skin_mat:StandardMaterial3D
var coat_mat:StandardMaterial3D

func _mat(col:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=col
	m.roughness=.88
	return m

func _piece(parent:Node3D, shape:Mesh, at:Vector3, mat:StandardMaterial3D) -> MeshInstance3D:
	var g:=MeshInstance3D.new()
	g.mesh=shape
	g.position=at
	g.material_override=mat
	g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(g)
	return g

func _rod(p:Node3D,at:Vector3,r:float,h:float,mat:StandardMaterial3D) -> MeshInstance3D:
	var m:=CapsuleMesh.new()
	m.radius=r
	m.height=h
	m.radial_segments=9
	m.rings=4
	return _piece(p,m,at,mat)

func _box(p:Node3D,at:Vector3,sz:Vector3,mat:StandardMaterial3D) -> void:
	var m:=BoxMesh.new()
	m.size=sz
	_piece(p,m,at,mat)

func build(id:String, col:Color, descriptor:String) -> void:
	body=Node3D.new()
	add_child(body)
	skin_mat=_mat(Color("#a97450"))
	coat_mat=_mat(col)
	var boot:=_mat(Color("#323341"))
	var ring:=_mat(Color("#b89962"))
	var strap:=_mat(Color("#684d38"))
	_rod(body,Vector3(0,1.08,0),.285,.64,coat_mat)
	_rod(body,Vector3(0,1.59,0),.174,.39,skin_mat)
	_rod(body,Vector3(0,1.753,.006),.175,.16,boot)
	for side:float in [-1.,1.]:
		var leg:=Node3D.new();body.add_child(leg)
		leg.position=Vector3(side*.14,.69,0)
		_rod(leg,Vector3(0,-.29,0),.095,.58,strap)
		_box(leg,Vector3(0,-.59,-.058),Vector3(.16,.13,.25),boot)
		var arm:=Node3D.new();body.add_child(arm)
		arm.position=Vector3(side*.30,1.28,0)
		_rod(arm,Vector3(side*.015,-.213,0),.089,.45,coat_mat)
		_rod(arm,Vector3(side*.02,-.453,-.025),.060,.14,skin_mat)
		arms.append(arm);arms.append(leg)
	_box(body,Vector3(0,.80,-.035),Vector3(.49,.07,.39),strap)
	_box(body,Vector3(.08,.79,-.24),Vector3(.12,.10,.042),ring)
	_box(body,Vector3(0,1.125,.228),Vector3(.38,.47,.22),strap)
	for side:float in [-1.,1.]:
		_box(body,Vector3(.15*side,1.15,-.242),Vector3(.05,.43,.034),strap)
	_box(body,Vector3(.18,1.27,-.265),Vector3(.115,.12,.05),boot)
	title=Label3D.new()
	var u:=FontVariation.new()
	u.base_font=ThemeDB.fallback_font
	u.fallbacks=[preload("res://assets/NotoSansThai-Regular.ttf")]
	title.font=u
	title.font_size=32
	title.pixel_size=.005
	title.outline_size=7
	title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	title.position=Vector3(0,2.05,0)
	title.text=id.to_upper()+" · "+descriptor
	title.modulate=col.lightened(.28)
	add_child(title)

func move_to(where:Vector3,heading:float) -> void:
	target_pos=where
	target_yaw=heading

func _process(dt:float) -> void:
	var movement:=position.distance_to(target_pos)
	position=position.lerp(target_pos,minf(1.,dt*15.))
	rotation.y=lerp_angle(rotation.y,target_yaw,minf(1.,dt*12.))
	gait+=dt*minf(11.,movement*20.)
	for i in range(arms.size()):
		var swing:=sin(gait + (0. if i<2 else PI))*.55*minf(1.,movement*8.)
		arms[i].rotation.x=lerpf(arms[i].rotation.x,swing*(-1. if i%2==1 else 1.),minf(1.,dt*13.))
