extends Node3D
## Tha Khit's working street: an original modelled radio repair counter opposite
## a net-mender's loft. All surfaces share four batches; road edges stay clear.
const INK=Color("#263737")
const TEAK=Color("#81533d")
const CANE=Color("#c39767")
const BRASS=Color("#caa765")
const CREAM=Color("#e5d6ac")
const TEAL=Color("#488981")
const LAMP=Color("#ffd992")
var skin:=SurfaceTool.new()
var signs:=SurfaceTool.new()
var bulbs:=SurfaceTool.new()
var pavers:=SurfaceTool.new()
var origin:=Vector3.ZERO
var heading:=0.0
var complete:=false

func build() -> void:
	if complete:return
	complete=true
	name="ThaKhitWorkingStreet"
	for tool:SurfaceTool in [skin,signs,bulbs,pavers]:tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_frame(Vector3(9.4,0,-22.0),-.25)
	_radio_shop()
	_frame(Vector3(-9.8,0,-17.2),.24)
	_net_house()
	_frame(Vector3(4.22,0,-13.55),.39)
	_motorbike()
	_frame(Vector3(5.91,0,-9.64),-.57)
	_fish_basket(Vector3.ZERO, .49,.65)
	_fish_basket(Vector3(.63,0,-.34), .32,.46)
	_jar(Vector3(1.12,0,-.2),.36,.77,Color("#797057"))
	_frame(Vector3(-5.1,0,-6.15),.37)
	_radio_table()
	_frame(Vector3(-6.6,0,-2.15),.28)
	_banana(2.55)
	_frame(Vector3(6.8,0,-16.3),1.78)
	_banana(3.25)
	_frame(Vector3(6.2,0,-11.1),-.04)
	_power_pole(5.75)
	_frame(Vector3(6.6,0,-29.4),.04)
	_power_pole(5.4)
	_frame(Vector3.ZERO,0)
	for i in 3:
		var off:float=(i-1)*.28
		_cable(Vector3(6.2+off,5.61,-11.1), Vector3(6.6+off,5.27,-29.4),.64,.022)
		_cable(Vector3(6.2+off,5.61,-11.1),Vector3(7.0+off,5.34,12.9),.91,.022)
	_cable(Vector3(6.35,5.42,-11.1),Vector3(8.5,3.3,-19.55),1.0,.03)
	# A ferry sign and child-height silt mark beside the riverside footway.
	_frame(Vector3(-3.53,0,-11.7),.31)
	_post_sign(1,1.23,.79,1.38)
	_frame(Vector3(6.0,0,-7.18),-.43)
	_tea_stand()
	_frame(Vector3.ZERO,0)
	_footways()
	_frame(Vector3(-3.95,0,-8.3),.28)
	_flood_staff()
	# Secondary, site-specific repeats instead of duplicating entire houses.
	_frame(Vector3(-89.1,0,-81.3),.62)
	_fish_basket(Vector3.ZERO,.47,.76); _jar(Vector3(.75,0,-.21),.41,.9,Color("#86724c"))
	_frame(Vector3(-88.5,0,-89.5),.25)
	_market_counter()
	_frame(Vector3(-81.4,0,-90.3),-.15)
	_fruit_crates()
	_frame(Vector3(-41.6,0,9.8),.96)
	_basket_and_oars()
	_frame(Vector3(87,0,91),-.61)
	_power_pole(4.52)
	_frame(Vector3(88.7,0,-92.1),-.2)
	_flood_staff()
	_frame(Vector3(-98.7,0,77.4),-.59)
	_jar(Vector3.ZERO,.43,.92,Color("#616e6b"))
	_frame(Vector3(4.55,0,-150.0),.03)
	_basket_and_oars()
	_frame(Vector3.ZERO,0.0)
	_finish(skin,0,"YardFurniture")
	_finish(signs,1,"HandPaintedShopBoards")
	_finish(bulbs,2,"WarmLamplight")
	_finish(pavers,3,"HandLaidLanes")

func _finish(tool:SurfaceTool,mode:int,label:String)->void:
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.84
	if mode==1:
		m.albedo_texture=load("res://assets/world/street-enamel.jpg")
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if mode==2:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if mode==3:
		m.albedo_texture=load("res://assets/world/street-lane-brick.jpg")
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness=.63
	tool.set_material(m); tool.index()
	var visual:=MeshInstance3D.new()
	visual.name=label;visual.mesh=tool.commit()
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)

func _frame(p:Vector3,y:float)->void:
	origin=p;heading=y
func _point(p:Vector3)->Vector3:return origin+p.rotated(Vector3.UP,heading)
func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,tool:SurfaceTool=null)->void:
	var surface:=skin if tool==null else tool
	var n:Vector3=(b-a).cross(c-a).normalized().rotated(Vector3.UP,heading)
	for v:Vector3 in [a,b,c]:
		surface.set_color(col);surface.set_normal(n);surface.add_vertex(_point(v))
func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,tool:SurfaceTool=null)->void:
	_tri(a,b,c,col,tool);_tri(a,c,d,col,tool)
func _block(p:Vector3,sz:Vector3,col:Color,tool:SurfaceTool=null)->void:
	var m:=p-sz*.5;var n:=p+sz*.5
	var f:=Vector3(m.x,m.y,n.z);var g:=Vector3(n.x,m.y,n.z)
	var h:=Vector3(n.x,n.y,n.z);var j:=Vector3(m.x,n.y,n.z)
	var a:=m;var b:=Vector3(n.x,m.y,m.z);var c:=Vector3(n.x,n.y,m.z);var d:=Vector3(m.x,n.y,m.z)
	_q(f,g,h,j,col,tool);_q(b,a,d,c,col.darkened(.07),tool)
	_q(g,b,c,h,col.darkened(.08),tool);_q(a,f,j,d,col.darkened(.03),tool)
	_q(j,h,c,d,col.lightened(.045),tool);_q(a,b,g,f,col.darkened(.14),tool)
func _tube(a:Vector3,b:Vector3,r0:float,r1:float,col:Color,steps:int=7)->void:
	var dir:=(b-a).normalized()
	var u:=Vector3.RIGHT if absf(dir.x)<.75 else Vector3.BACK
	u=dir.cross(u).normalized();var v:=dir.cross(u)
	for i in steps:
		var aa:=TAU*i/steps;var bb:=TAU*(i+1)/steps
		var d:=u*cos(aa)+v*sin(aa);var e:=u*cos(bb)+v*sin(bb)
		_q(a+d*r0,a+e*r0,b+e*r1,b+d*r1,col)
		_tri(b,b+d*r1,b+e*r1,col)
func _rod(a:Vector3,b:Vector3,r:float,col:Color)->void:_tube(a,b,r,r,col,6)
func _cable(a:Vector3,b:Vector3,sag:float,r:float)->void:
	var last:=a
	for j in range(1,9):
		var f:=j/8.;var p:=a.lerp(b,f)-Vector3.UP*sag*4.*f*(1.-f)
		_rod(last,p,r,INK);last=p
func _board(p:Vector3,w:float,h:float,idx:int)->void:
	var u:=Vector3.RIGHT*w*.5;var v:=Vector3.UP*h*.5
	var x:=float(idx%2)*.5;var y:=floorf(idx/2.)*.5
	var pts:=[p-u+v,p+u+v,p+u-v,p-u-v]
	var uv:=[Vector2(x+.001,y+.001),Vector2(x+.499,y+.001),Vector2(x+.499,y+.499),Vector2(x+.001,y+.499)]
	for ix:int in [0,3,1,1,3,2]:
		signs.set_normal(Vector3.BACK.rotated(Vector3.UP,heading))
		signs.set_color(Color.WHITE);signs.set_uv(uv[ix]);signs.add_vertex(_point(pts[ix]))
func _post_sign(idx:int,w:float,h:float,y:float)->void:
	_block(Vector3(0,y*.5,0),Vector3(.095,y,.1),TEAK)
	_block(Vector3(0,y,.015),Vector3(w+.06,h+.06,.085),INK)
	_board(Vector3(0,y,.062),w,h,idx)

func _radio_shop()->void:
	# 1970s shophouse, cement plinth, vents, old shutter and a pitched shed extension.
	_block(Vector3(0,.19,0),Vector3(6.4,.38,4.65),Color("#686c63"))
	_block(Vector3(-3.01,1.86,-.2),Vector3(.28,3.0,4.2),Color("#738877"))
	_block(Vector3(3.01,1.86,-.2),Vector3(.28,3.0,4.2),Color("#738877"))
	_block(Vector3(0,1.9,-2.08),Vector3(6.25,3.05,.25),Color("#9b9b84"))
	_block(Vector3(0,3.64,-.1),Vector3(6.5,.47,4.5),Color("#bbac89"))
	_block(Vector3(0,3.98,-.14),Vector3(6.74,.16,4.69),Color("#5b7168"))
	# Roll-up shutter occupies half of front: the other half is visibly open.
	for j in 21:
		_block(Vector3(-1.74,.48+j*.133,1.96),Vector3(2.45,.113,.092),Color("#6a827a").lightened(.035*(j%3)))
	for sx:float in [-2.93,-.49,2.98]:
		_block(Vector3(sx,1.87,2.0),Vector3(.14,3.04,.17),Color("#6b7563"))
	_block(Vector3(1.3,.85,1.96),Vector3(2.72,.95,.4),TEAK)
	_block(Vector3(1.3,1.37,2.04),Vector3(2.96,.11,.68),CANE)
	_radio(Vector3(1.0,1.43,2.12),.86)
	_jar(Vector3(2.32,1.43,2.06),.17,.29,Color("#997c51"))
	for z:float in [-1.3,-.6]:
		_block(Vector3(1.24,1.85,z),Vector3(2.75,.08,.35),TEAK)
		for j in 6:
			_block(Vector3(.13+j*.395,2.06,z),Vector3(.22,.33,.20),Color("#8e7866").lightened(.043*(j%3)))
	var a:=Vector3(-3.35,2.91,3.38);var b:=Vector3(3.35,2.91,3.38)
	var c:=Vector3(3.35,3.38,1.81);var d:=Vector3(-3.35,3.38,1.81)
	for j in 13:
		var v0:=j/13.;var v1:=(j+1)/13.
		var col:=Color("#58776e") if j%3 else Color("#b8ad8a")
		_q(a.lerp(b,v0),a.lerp(b,v1),d.lerp(c,v1),d.lerp(c,v0),col)
		_q(a.lerp(b,v0),a.lerp(b,v1),a.lerp(b,v1)-Vector3.UP*.19,a.lerp(b,v0)-Vector3.UP*.18,col.darkened(.1))
	for sx:float in [-2.93,2.93]:
		_rod(Vector3(sx,2.02,1.92),Vector3(sx,2.9,3.32),.044,INK)
	_block(Vector3(.85,3.9,2.1),Vector3(3.65,1.14,.14),TEAK)
	_board(Vector3(.85,3.9,2.175),3.59,1.10,0)
	for j in 8:
		_block(Vector3(-2.72+.245*j,3.64,2.155),Vector3(.17,.15,.025),INK)
	# Meter, cable chase, a galvanized overflow downpipe and visible silt lines.
	_rod(Vector3(-3.19,3.6,2.28),Vector3(-3.19,.43,2.28),.072,Color("#78847c"))
	_rod(Vector3(-3.19,.43,2.28),Vector3(-3.49,.26,2.48),.073,Color("#78847c"))
	for j in 3: _block(Vector3(-2.46,.65+j*.073,2.043),Vector3(.88-j*.10,.022,.04),Color("#aa9b78"))
	_solid(Vector3(0,1.58,-1.8),Vector3(6.2,3.1,.6))
	_solid(Vector3(-1.75,1.38,1.92),Vector3(2.45,2.7,.18))

func _net_house()->void:
	# Plank loft with open undercroft; split reed screens, asymmetrical roof, tied net.
	for x:float in [-2.55,0,2.55]:
		for z:float in [-1.67,1.58]:
			_block(Vector3(x,.94,z),Vector3(.24,1.87,.25),TEAK.darkened(.18))
			_block(Vector3(x,.25,z),Vector3(.35,.5,.35),Color("#686659"))
	for j in 18:
		_block(Vector3(-2.55+j*.3,1.62,0),Vector3(.286,.14,4.35),CANE.darkened(.19+.025*(j%4)))
	for j in 12:
		_block(Vector3(0,1.82+j*.17,-1.74),Vector3(5.49,.157,.18),TEAK.lightened(.02*(j%5)))
		_block(Vector3(-2.64,1.82+j*.17,0),Vector3(.18,.157,3.53),TEAK.darkened(.025*(j%4)))
	for side:float in [-1.,1.]:
		var e:=Vector3(0,4.77,-.3);var edge:=Vector3(0,3.66,side*2.48)
		_q(e+Vector3(-3.32,0,0),e+Vector3(3.32,0,0),edge+Vector3(3.32,0,0),edge+Vector3(-3.32,0,0),Color("#725143"))
		for j in 15:
			var x:float=-3.16+j*.45
			_rod(e+Vector3(x,.022,0),edge+Vector3(x,.022,0),.025,Color("#987459"))
	for j in 7:
		_block(Vector3(-2.22+j*.4,2.24,1.71),Vector3(.13,1.07,.11),CANE.darkened(.18))
	_block(Vector3(-1.11,2.81,1.71),Vector3(2.65,.13,.16),CANE)
	_block(Vector3(1.52,3.10,1.73),Vector3(1.69,1.08,.11),INK)
	_board(Vector3(1.52,3.10,1.79),1.63,1.02,2)
	# Black/teal hand-mended net bows under its own weight.
	for j in 12:
		var x:float=-2+j*.32
		var sag:=.21*sin(PI*j/11.)
		_rod(Vector3(x,2.97-sag,1.89),Vector3(x+.32,1.84-sag,2.19),.012,Color("#536c65"))
	for j in 6:
		var f:=j/5.;_cable(Vector3(-2+.32*f,2.97-1.13*f,1.89+.3*f),Vector3(1.52+.32*f,2.97-1.13*f,1.89+.3*f),.20,.012)
	for j in 6:
		_block(Vector3(2.15,.15+j*.23,3.55-j*.31),Vector3(1.13,.10,.36),TEAK)
	_fish_basket(Vector3(-1.5,0,1.1),.53,.95)
	_jar(Vector3(1.21,0,.81),.44,.91,Color("#68594c"))
	_solid(Vector3(-2.64,2.5,0),Vector3(.25,1.9,3.6))
func _solid(c:Vector3,sz:Vector3)->void:
	var b:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=sz;shape.shape=box;b.add_child(shape)
	b.position=_point(c);b.rotation.y=heading;add_child(b)
func _motorbike()->void:
	# Thai underbone commuter, original body: twin spoked wheels, a step-through
	# frame, single saddle, rear parcel rack and the rider's mesh shopping basket.
	var ruby:=Color("#a43f36")
	var chrome:=Color("#b6b6a2")
	for sx:float in [-.72,.72]:
		var c:=Vector3(sx,.37,0)
		for j in 22:
			var a:=TAU*j/22.;var b:=TAU*(j+1)/22.
			var l:=Vector3(cos(a),sin(a),0);var r:=Vector3(cos(b),sin(b),0)
			for side:float in [-1.,1.]:
				var dz:=Vector3(0,0,side*.085)
				_q(c+l*.34+dz*.63,c+r*.34+dz*.63,c+r*.285+dz,c+l*.285+dz,INK)
				_q(c+l*.285+dz,c+r*.285+dz,c+r*.253+dz*.88,c+l*.253+dz*.88,chrome)
			_q(c+l*.34+Vector3(0,0,-.054),c+r*.34+Vector3(0,0,-.054),c+r*.34+Vector3(0,0,.054),c+l*.34+Vector3(0,0,.054),Color("#363d38"))
			if j%2==0:
				_rod(c+Vector3(0,0,.046),c+l*.257+Vector3(0,0,.053),.009,chrome)
		_tube(c+Vector3(0,0,-.10),c+Vector3(0,0,.105),.083,.083,chrome,10)
		for k in 9:
			var a:=.36+2.43*k/9.;var b:=.36+2.43*(k+1)/9.
			var l:=Vector3(cos(a),sin(a),0);var r:=Vector3(cos(b),sin(b),0)
			_q(c+l*.363+Vector3(0,0,-.11),c+r*.363+Vector3(0,0,-.11),c+r*.363+Vector3(0,0,.11),c+l*.363+Vector3(0,0,.11),ruby)
	# Front is left, rear is right. Touchable details read from both sides.
	for side:float in [-1.,1.]:
		var z:float=.09*side
		_rod(Vector3(-.72,.37,z),Vector3(-.48,.96,z),.041,chrome)
		_rod(Vector3(.72,.37,z),Vector3(.41,.81,z),.032,chrome)
		_rod(Vector3(.72,.37,z),Vector3(.00,.47,z),.038,INK)
		_rod(Vector3(-.5,1.0,z),Vector3(-.15,.45,z),.079,ruby)
		_rod(Vector3(-.15,.45,z),Vector3(.24,.89,z),.09,ruby)
		_rod(Vector3(.25,.89,z),Vector3(.84,.82,z),.071,ruby)
		_rod(Vector3(.73,.78,z),Vector3(.89,.91,z),.021,chrome)
		var a:=Vector3(-.52,1.06,z);var b:=Vector3(-.26,1.81,side*.33)
		_rod(a,Vector3(-.42,1.24,side*.28),.031,chrome)
		_rod(Vector3(-.42,1.24,side*.26),Vector3(-.36,1.23,side*.39),.035,INK)
		_rod(Vector3(-.42,1.24,side*.27),b-Vector3.UP*.34,.014,chrome)
		_block(b-Vector3.UP*.30,Vector3(.12,.075,.05),INK)
	_block(Vector3(.12,.50,0),Vector3(.34,.23,.32),Color("#716f63"))
	for i in 4:_block(Vector3(.074,.40+.043*i,.02),Vector3(.3,.02,.36),chrome)
	_tube(Vector3(.21,.36,.19),Vector3(.92,.43,.19),.057,.083,chrome,9)
	_block(Vector3(.37,.96,0),Vector3(.69,.14,.33),INK)
	_block(Vector3(.52,1.034,0),Vector3(.32,.023,.31),Color("#594d42"))
	for j in 5:_rod(Vector3(.71+j*.045,.94,-.15),Vector3(.71+j*.045,.94,.15),.012,chrome)
	_block(Vector3(-.57,1.09,0),Vector3(.25,.20,.32),ruby)
	_block(Vector3(-.713,1.095,.01),Vector3(.047,.145,.25),CREAM)
	_block(Vector3(.97,.82,0),Vector3(.036,.09,.20),Color("#c24b3f"))
	_rod(Vector3(.02,.46,.06),Vector3(.04,.035,.27),.019,INK)
	# Small front wire basket.
	for k in 6:
		var v:=.15-k*.06
		_rod(Vector3(-.91,.78,v),Vector3(-.99,.99,v),.009,INK)
		_rod(Vector3(-.92,.78,v),Vector3(-.71,.78,v),.009,INK)
	for side:float in [-1.,1.]:
		_rod(Vector3(-.99,.99,side*.17),Vector3(-.68,.99,side*.17),.012,INK)
	_rod(Vector3(-.99,.99,-.17),Vector3(-.99,.99,.17),.014,INK)

func _fish_basket(p:Vector3,r:float,h:float)->void:
	# Tapered creel with inward-facing split-cane funnel; paired hoops and ribs.
	var n:=12
	for j in n:
		var a:=TAU*j/n;var b:=TAU*(j+1)/n
		var v:=Vector3(cos(a),0,sin(a));var w:=Vector3(cos(b),0,sin(b))
		var floor_a:=p+v*r*.6+Vector3.UP*.035;var hip:=p+v*r+Vector3.UP*h*.55;var rim:=p+v*r*.55+Vector3.UP*h
		_q(floor_a,p+w*r*.6+Vector3.UP*.035,p+w*r+Vector3.UP*h*.55,hip,TEAK)
		_q(hip,p+w*r+Vector3.UP*h*.55,p+w*r*.55+Vector3.UP*h,rim,TEAK.lightened(.07*(j%3)))
		_rod(floor_a,hip,.013,CANE);_rod(hip,rim,.013,CANE)
		for k in 5:
			var f:float=(k+1)/6.0;var rad:float=(.6+.4*minf(f/.55,1.)-.45*maxf((f-.55)/.45,0.))*r
			_rod(p+v*rad+Vector3.UP*h*f,p+w*rad+Vector3.UP*h*f,.014,CANE.darkened(.08))
		_rod(rim,p+w*r*.55+Vector3.UP*h,.019,CANE)
		_rod(rim,p+v*r*.25+Vector3.UP*h*.84,.014,Color("#635438"))

func _jar(p:Vector3,r:float,h:float,col:Color)->void:
	var rings:=[Vector2(0,.58),Vector2(.1,.78),Vector2(.35,1),Vector2(.61,.98),Vector2(.80,.79),Vector2(.91,.52),Vector2(1,.56)]
	for i in range(rings.size()-1):
		var a:Vector2=rings[i];var b:Vector2=rings[i+1]
		_tube(p+Vector3.UP*h*a.x,p+Vector3.UP*h*b.x,r*a.y,r*b.y,col.lightened(.025*(i%3)),12)
	_tube(p+Vector3.UP*(h+.002),p+Vector3.UP*(h+.006),r*.40,r*.40,INK,12)

func _basket_and_oars()->void:
	_fish_basket(Vector3.ZERO,.54,.72)
	_fish_basket(Vector3(.75,0,-.37),.32,.54)
	for j in 2:
		var s:=Vector3(.85+j*.13,.05,.08);var e:=Vector3(1.33+j*.21,1.68,-.29)
		_rod(s,e,.026,TEAK);_tube(e,e+(e-s)*.35,.085,.043,CANE,7)

func _radio(p:Vector3,s:float)->void:
	var wh:=Vector3(.84,.47,.32)*s
	_block(p+Vector3.UP*wh.y*.5,wh,TEAK)
	var front:=p+Vector3(0,wh.y*.5,wh.z*.52)
	_block(front,Vector3(.77,.39,.016)*s,Color("#302e26"))
	for i in 12:
		var x:float=(-.33+i*.032)*s
		_block(front+Vector3(x,-.016*s,.012),Vector3(.016,.313,.015)*s,CANE)
	_block(front+Vector3(.22*s,.10*s,.011),Vector3(.256,.094,.02)*s,Color("#b8ae7c"))
	_block(front+Vector3(.23*s,.1*s,.024),Vector3(.014,.074,.014)*s,Color("#983c2b"))
	for x:float in [.14,.29]:
		var v:=front+Vector3(x*s,-.096*s,.02);_tube(v,v+Vector3.BACK*.04*s,.045*s,.045*s,BRASS,9)
	_rod(p+Vector3(-.28,wh.y,.02),p+Vector3(-.49,1.13,.0)*s,.009,CREAM)
	for x:float in [-.23,.23]:_rod(p+Vector3(x,.46,0)*s,p+Vector3(x,.53,0)*s,.018,INK)
	_rod(p+Vector3(-.23,.53,0)*s,p+Vector3(.23,.53,0)*s,.023,INK)
func _radio_table()->void:
	for x:float in [-.78,.78]:
		for z:float in [-.33,.33]:
			_block(Vector3(x,.41,z),Vector3(.085,.82,.085),TEAK)
	_block(Vector3(0,.85,0),Vector3(1.84,.1,.82),CANE)
	_radio(Vector3(.05,.91,-.03),1.)
	_block(Vector3(-.52,.912,.11),Vector3(.28,.025,.16),Color("#52544a"))
	for x:float in [-.59,-.45]:
		_tube(Vector3(x,.926,.11),Vector3(x,.935,.11),.027,.027,CREAM,9)
func _banana(h:float)->void:
	var crown:=Vector3(0,h*.76,0)
	_tube(Vector3.ZERO,crown,.085*h,.042*h,Color("#767654"),8)
	for i in 7:
		var a:=i*2.39+.22;var u:=Vector3(cos(a),0,sin(a));var perp:=Vector3(-u.z,0,u.x)
		var length:float=h*(.70+.065*(i%3));var end_y:float=h*(.58+.065*((i+2)%4))
		for k in 6:
			var f:=k/6.;var g:=(k+1)/6.
			var cc:=crown+u*length*f+Vector3.UP*(sin(PI*f)*h*.27+(end_y-crown.y)*f)
			var dd:=crown+u*length*g+Vector3.UP*(sin(PI*g)*h*.27+(end_y-crown.y)*g)
			var left:=h*.11*sin(PI*f);var right:=h*.11*sin(PI*g)
			for s:float in [-1.,1.]:
				var cl:=Color("#638159") if s>0 else Color("#4e7659")
				var spread:float=right*(.62 if (i+k)%4==0 else 1.)
				_q(cc,cc+perp*left*s-Vector3.UP*left*.20,dd+perp*spread*s-Vector3.UP*spread*.36,dd,cl)
			_rod(cc,dd,.010*h,Color("#79925d"))
func _power_pole(h:float)->void:
	_tube(Vector3(0,0,0),Vector3(.04,h,0),.13,.09,Color("#797a69"),6)
	_block(Vector3(0,h-.25,0),Vector3(1.16,.11,.14),TEAK)
	for x:float in [-.37,0,.37]:
		for j in 3:_tube(Vector3(x,h-.25+.055*j,0),Vector3(x,h-.21+.055*j,0),.076,.063,Color("#8c9986"),7)
	_block(Vector3(.10,1.48,0),Vector3(.29,.40,.17),Color("#6c8278"))
	_block(Vector3(.10,1.52,.094),Vector3(.17,.15,.025),Color("#aaa98d"))
	for j in 4:_block(Vector3(.012,1.04+.072*j,.124),Vector3(.17 if j%2==0 else .10,.017,.019),CREAM)
func _flood_staff()->void:
	_block(Vector3(0,.96,0),Vector3(.13,1.92,.12),TEAK)
	for j in 16:_block(Vector3(.01,.18+.088*j,.071),Vector3(.11 if j%5==0 else .062,.022,.02),CREAM)
	_block(Vector3(.15,1.16,.064),Vector3(.39,.038,.04),Color("#a54b3b"))
	_block(Vector3(.12,1.49,.085),Vector3(.52,.36,.062),INK)
	_board(Vector3(.12,1.49,.121),.49,.33,3)

# Raised handmade aprons outside the stalls. The brick texture is original and
# continuous: the paving tapers away rather than covering the playable lane.
func _footways()->void:
	for side:float in [-1.,1.]:
		var zs:PackedFloat32Array=PackedFloat32Array([8.,4.,-.5,-4.6,-8.3,-12.6,-16.2,-20.,-24.8,-29.,-33.,-39.])
		var widths:PackedFloat32Array=PackedFloat32Array([.55,1.72,2.13,2.86,2.41,1.25,1.94,2.60,1.33,.91,.65,.22])
		for j in range(zs.size()-1):
			var a:=Vector3(side*2.52,.056,zs[j]);var b:=Vector3(side*2.52,.056,zs[j+1])
			var c:=Vector3(side*(2.52+widths[j+1]),.061,zs[j+1]);var d:=Vector3(side*(2.52+widths[j]),.061,zs[j])
			for v:Vector3 in [a,b,c,a,c,d]:
				pavers.set_color(Color.WHITE);pavers.set_normal(Vector3.UP);pavers.set_uv(Vector2(v.x,v.z)/2.25);pavers.add_vertex(v)
		# A simple catch pit at the bend and a narrow stone edging.
		for z:float in [-6.8,-15.4,-25.6]:
			_block(Vector3(side*2.67,.065,z),Vector3(.27,.024,.63),INK)
			for j in 6:
				_block(Vector3(side*2.67,.087,z-.25+j*.10),Vector3(.257,.024,.03),Color("#897f68"))

func _tea_stand()->void:
	var patina:=Color("#738f83");var steel:=Color("#bbc6ab")
	for x:float in [-.74,.74]:
		for z:float in [-.31,.31]:_block(Vector3(x,.40,z),Vector3(.08,.80,.075),TEAK)
	for k in 4:_block(Vector3(0,.83,-.32+k*.21),Vector3(1.72,.08,.20),CANE.darkened(.065*(k%3)))
	# Enamel kettle: stepped belly, neck, lid, bent spout and bamboo grip.
	var pot:=Vector3(-.23,.875,0)
	_jar(pot,.22,.34,patina)
	_tube(pot+Vector3.UP*.343,pot+Vector3.UP*.365,.141,.086,steel,12)
	_rod(pot+Vector3(.13,.12,.00),pot+Vector3(.25,.18,.015),.060,patina)
	_tube(pot+Vector3(.25,.18,.015),pot+Vector3(.32,.27,.02),.048,.034,steel,8)
	for sx:float in [-1.,1.]:
		_rod(pot+Vector3(sx*.174,.22,-.02),pot+Vector3(sx*.143,.48,-.02),.018,INK)
	_rod(pot+Vector3(-.143,.48,-.02),pot+Vector3(.143,.48,-.02),.028,CANE)
	for j in 3:
		var t:=Vector3(.27+j*.153,.875,.08-.062*(j%2))
		_tube(t,t+Vector3.UP*.023,.083,.081,steel,10)
		_tube(t+Vector3.UP*.023,t+Vector3.UP*.143,.048,.065,Color("#a99c78"),9)
		_tube(t+Vector3.UP*.142,t+Vector3.UP*.147,.048,.047,Color("#6c4a32"),9)
	var bottle:=Vector3(-.62,.872,-.09)
	_tube(bottle,bottle+Vector3.UP*.31,.07,.06,Color("#466d57"),9)
	_tube(bottle+Vector3.UP*.31,bottle+Vector3.UP*.42,.05,.027,Color("#44644f"),9)
	_block(Vector3(-.60,.94,.16),Vector3(.17,.11,.15),Color("#ac624a"))

func _fruit_crates()->void:
	# A single vendor's several stackable lath crates, not random scatter.
	for j in 3:
		var p:=Vector3((j%2)*.98,.045+(j/2)*.42,(j%2)*-.14)
		for sx:float in [-.40,.40]:
			for sz:float in [-.27,.27]:_block(p+Vector3(sx,.20,sz),Vector3(.064,.40,.06),TEAK)
		for k in 3:
			for sz:float in [-.27,.27]:_block(p+Vector3(0,.08+.12*k,sz),Vector3(.88,.075,.045),CANE.darkened(.10*k))
			for sx:float in [-.40,.40]:_block(p+Vector3(sx,.08+.12*k,0),Vector3(.035,.075,.59),TEAK.lightened(.06*k))
		if j==0:continue
		for k in 7:
			var c:=p+Vector3(-.28+(k%4)*.176,.31+.027*(k%2),-.12+(k/4)*.22)
			_tube(c,c+Vector3.UP*.08,.068,.091,Color("#a0a058"),8)
			_tube(c+Vector3.UP*.08,c+Vector3.UP*.155,.091,.037,Color("#9c9a54"),8)

func _market_counter()->void:
	_tea_stand()
	# Hand-bent shades and tiny warm lamp under a patched market canopy.
	for x:float in [-1.45,1.45]:
		for z:float in [-.72,.72]:_tube(Vector3(x,0,z),Vector3(x,2.48,z),.046,.036,TEAK,7)
	_rod(Vector3(-1.45,2.52,0),Vector3(1.45,2.59,0),.044,TEAK)
	for i in 11:
		var x0:float=-1.70+i*.31;var x1:float=x0+.315
		var col:=Color("#596d68") if i%3!=0 else Color("#a59371")
		var a:=Vector3(x0,2.46,-.88);var b:=Vector3(x1,2.46,-.88);var c:=Vector3(x1,2.68,-.06);var d:=Vector3(x0,2.68,-.06)
		_q(a,b,c,d,col)
		_q(d,c,Vector3(x1,2.30,.96),Vector3(x0,2.30,.96),col.darkened(.05))
	_rod(Vector3(0,2.63,0),Vector3(0,2.26,0),.015,INK)
	_tube(Vector3(0,2.26,0),Vector3(0,2.11,0),.035,.12,TEAL,8)
	_block(Vector3(0,2.082,0),Vector3(.052,.068,.052),LAMP,bulbs)
	_frame(origin+Vector3(1.75,0,-.27),heading)
	_fruit_crates()
