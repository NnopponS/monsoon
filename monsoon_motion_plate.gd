extends Control
## All subject motion is in a fixed 1200x540 illustration plane. Joint rotations
## and timing are independent of viewport sizes and the rendered frame rate.
const PAPER := Vector2(1200.,540.)
const INK := Color("#131e21")
const SIGN := Color("#3c534d")
const FACES := [
	preload("res://assets/comic/motion/crossing-road.webp"),
	preload("res://assets/comic/motion/ledger-counter.webp"),
	preload("res://assets/comic/motion/delivery-dock.webp"),
	preload("res://assets/comic/motion/light-upstairs.webp"),
]
const BUS:=preload("res://assets/comic/motion/last-bus-cel.webp")
const UPPER:=preload("res://assets/comic/motion/shirt-upper-cel.webp")
const FOREARM:=preload("res://assets/comic/motion/bare-forearm-cel.webp")
const WRITE:=preload("res://assets/comic/motion/writing-grip-cel.webp")
const RECEIPT:=preload("res://assets/comic/motion/receipt-cel.webp")
const FOLD:=preload("res://assets/comic/motion/receipt-fold-cel.webp")
const CANOE:=preload("res://assets/comic/motion/loaded-canoe-cel.webp")
const BASKET:=preload("res://assets/comic/motion/exchange-basket-cel.webp")
const GIVE:=preload("res://assets/comic/motion/give-hand-cel.webp")
const TAKE:=preload("res://assets/comic/motion/take-hand-cel.webp")
const SHUTTER:=preload("res://assets/comic/motion/shutter-cel.webp")
const PRINT:=preload("res://assets/comic/motion/thumbprint-cel.webp")
const STILL_POSES:=[2.6,2.55,2.31,3.25]
# Pencil-tip path drawn in layout coordinates. The wrist is the inverse of
# the pen cel's offset, so handwritten ink appears exactly under the moving tip.
const PEN_PATH := [Vector2(586,411),Vector2(606,409),Vector2(622,394),Vector2(628,398),
	Vector2(633,406),Vector2(647,400),Vector2(660,386),Vector2(666,387),Vector2(675,396),
	Vector2(689,392),Vector2(700,381),Vector2(708,381),Vector2(716,381)]
const PEN_OFFSET:=Vector2(41.,71.)
var panel:=0
var at:=0.
var static_pose:=false
var last_key:=""
var rain_seeds:=PackedVector3Array()

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	resized.connect(queue_redraw)
	for i in 74:
		rain_seeds.append(Vector3(fposmod(i*49.231,1200.),fposmod(i*75.511,540.),fposmod(i*27.307,19.)))
func read(index:int,elapsed:float,still:bool)->void:
	panel=clampi(index,0,3)
	static_pose=still
	at=float(STILL_POSES[panel]) if still else elapsed
	var key:="%d:%d:%s"%[panel,roundi(at*48.),str(still)]
	if key==last_key:return
	last_key=key
	queue_redraw()

static func _e(a:float,b:float,t:float)->float:return smoothstep(a,b,t)

static func pose(index:int,t:float)->Dictionary:
	match index:
		0:
			var x:=356.+647.*_e(.08,4.9,t)
			var y:=219.-(x-356.)*.078+sin(t*6.)*1.2
			return {"bus":Vector2(x,y)}
		1:
			var f:=_e(.48,3.24,t)
			var s:=f*float(PEN_PATH.size()-1)
			var n:=mini(floori(s),PEN_PATH.size()-2)
			var tip:Vector2=PEN_PATH[n].lerp(PEN_PATH[n+1],s-float(n))
			var lift:=_e(3.35,3.68,t)
			var fold:=_e(3.72,4.68,t)
			return {"tip":tip,"stroke":s,"wrist":tip-PEN_OFFSET+Vector2(22.,-55.)*lift+Vector2(-70.,4.)*fold,"fold":fold}
		2:
			var approach:=_e(.3,2.12,t)
			var accept:=_e(2.02,2.61,t)
			var release:=_e(2.6,4.51,t)
			var rim:=Vector2(431.+106.*approach+103.*release,292.-48.*sin(approach*PI*.5)-29.*release)
			return {"basket":rim,"give":rim+Vector2(-294.-248.*release,-34.-29.*release),"take":rim+Vector2(46.+192.*(1.-accept),-28.-57.*(1.-accept)),"canoe_tilt":.014+sin(t*2.2)*.021-accept*.025}
		_:
			return {"open":_e(.62,2.85,t),"ink":_e(3.28,3.54,t),"glow":_e(.45,2.85,t),"press":_e(2.62,3.28,t)-_e(3.34,4.08,t)}

func _pose_texture(tx:Texture2D,pos:Vector2,unit:Vector2,ang:=0.,tone:=Color.WHITE)->void:
	var scale_fit:=size/PAPER
	draw_set_transform(pos*scale_fit,ang,scale_fit*unit)
	draw_texture(tx,Vector2.ZERO,tone)
func _paper(origin:=Vector2.ZERO)->void:
	draw_set_transform(origin*size/PAPER,0.,size/PAPER)
func _rig_part(tx:Texture2D,start:Vector2,finish:Vector2,arg_origin:float,arg_span:float,centerline:float)->void:
	var arc:=finish-start
	var stretch:=arc.length()/arg_span
	var ang:=arc.angle()
	var local:=Vector2(arg_origin*stretch,centerline).rotated(ang)
	_pose_texture(tx,start-local,Vector2(stretch,1.),ang)

func _draw()->void:
	if size.x<=1. or size.y<=1.:return
	_paper()
	draw_texture_rect(FACES[panel],Rect2(Vector2.ZERO,PAPER),false)
	var p:=pose(panel,at)
	match panel:
		0:_drive(p.bus)
		1:_write(p)
		2:_handoff(p)
		3:_window(p)
	_paper()
	if not static_pose:_rain(panel,at)
	draw_set_transform(Vector2.ZERO)

func _drive(bus:Vector2)->void:
	_paper()
	var nose:=bus+Vector2(102.,39.)
	# The beam moves with the tin bus, softly revealing rain without filling the sky.
	draw_colored_polygon(PackedVector2Array([nose,nose+Vector2(133.,-15.),nose+Vector2(136.,5.),nose+Vector2(13.,7.)]),Color(.91,.72,.43,.19))
	_pose_texture(BUS,bus,Vector2.ONE)
	_paper()
	for mount:Vector2 in [Vector2(26.,57.),Vector2(85.,51.)]:
		var axial:=bus+mount
		var theta:=at*9.7
		draw_line(axial,axial+Vector2(4.,0.).rotated(theta),Color("#b09b74"),1.7,true)

func _write(action:Dictionary)->void:
	_pose_texture(RECEIPT,Vector2(521.,329.),Vector2.ONE)
	_paper()
	var mark:float=action.stroke
	var n:=mini(floori(mark),PEN_PATH.size()-1)
	var ink:=Color("#4c3940")
	for i in n:
		draw_line(PEN_PATH[i],PEN_PATH[i+1],ink,2.4,true)
	draw_line(PEN_PATH[n],action.tip,ink,2.4,true)
	var fold:float=action.fold
	_pose_texture(FOLD,Vector2(737.,349.).lerp(Vector2(671.,382.),fold),Vector2(1.,lerpf(1.,.64,fold)),lerpf(-.04,-.48,fold))
	var wrist:Vector2=action.wrist
	var shoulder:=Vector2(425.,287.)
	var reach:=wrist-shoulder
	var l:=reach.length()
	var direction:=reach.normalized()
	var top_len:=139.
	var fore_len:=155.
	var l0:=minf(l,top_len+fore_len-1.)
	var pitch:=clampf((top_len*top_len+l0*l0-fore_len*fore_len)/(2.*l0),-top_len,top_len)
	var elbow:=shoulder+direction*pitch+Vector2(-direction.y,direction.x)*sqrt(top_len*top_len-pitch*pitch)
	# Separate sleeve, forearm and hand each pivot. Keep real overlap at the joint.
	_rig_part(UPPER,shoulder,elbow,16.,145.,50.)
	_rig_part(FOREARM,elbow,wrist,13.,163.,46.)
	_pose_texture(WRITE,wrist-Vector2(8.,31.),Vector2.ONE)
	_paper()
	if not static_pose and fposmod(at+1.16,3.28)<.13:
		draw_line(Vector2(410.,149.),Vector2(437.,159.),Color("#ab7749"),4.,true)

func _handoff(action:Dictionary)->void:
	_pose_texture(CANOE,Vector2(1.,310.),Vector2(1.,.90),float(action.canoe_tilt))
	var item:Vector2=action.basket
	# Wrists retain their own art and travel independently. Receiver gets in
	# position before the heavy tray moves; giver then withdraws.
	var left:=Vector2(-205.,103.).lerp(Vector2(action.give),_e(.03,1.15,at))
	var right:Vector2=action.take
	# Keep shoulder lines extending to the panel edges. Only the joints/arms
	# move: never detach a long cropped arm as a floating straight sticker.
	_paper()
	if left.x>0.:
		var cuff:=left+Vector2(28.,34.)
		var left_sleeve:=PackedVector2Array([Vector2(-8.,136.),cuff+Vector2(6.,-24.),cuff+Vector2(6.,38.),Vector2(-8.,225.)])
		draw_colored_polygon(left_sleeve,Color("#54776c"))
		draw_polyline(PackedVector2Array([left_sleeve[0],left_sleeve[1],left_sleeve[2],left_sleeve[3]]),INK,4.,true)
		draw_line(Vector2(0.,204.),cuff+Vector2(4.,29.),Color("#365250"),2.,true)
	if right.x+422.<1198.:
		var cuff:=right+Vector2(395.,-3.)
		var right_sleeve:=PackedVector2Array([cuff+Vector2(-2.,-19.),Vector2(1204.,30.),Vector2(1204.,146.),cuff+Vector2(2.,55.)])
		draw_colored_polygon(right_sleeve,Color("#a66040"))
		draw_polyline(PackedVector2Array([right_sleeve[0],right_sleeve[1],right_sleeve[2],right_sleeve[3]]),INK,4.,true)
		draw_line(cuff+Vector2(1.,40.),Vector2(1201.,115.),Color("#6e4838"),2.,true)
	_pose_texture(GIVE,left,Vector2.ONE,.052)
	_pose_texture(TAKE,right,Vector2.ONE,-.11)
	_pose_texture(BASKET,item,Vector2(.83,.89),lerpf(-.102,.052,_e(.8,4.42,at)))
	_paper()
	var grip_left:=item+Vector2(36.,17.)
	var grip_right:=item+Vector2(150.,16.)
	var cling:=1.-_e(2.62,2.97,at)
	if cling>.02:
		var delta:=Vector2(-20.,-12.)*(1.-cling)
		draw_polyline(PackedVector2Array([grip_left+delta+Vector2(-11.,-11.),grip_left+delta+Vector2(-6.,-1.),grip_left+delta+Vector2(6.,5.),grip_left+delta+Vector2(14.,2.)]),INK,7.,true)
		draw_polyline(PackedVector2Array([grip_left+delta+Vector2(-11.,-11.),grip_left+delta+Vector2(-6.,-1.),grip_left+delta+Vector2(6.,5.),grip_left+delta+Vector2(14.,2.)]),Color("#dfac63"),4.,true)
	if _e(1.86,2.51,at)>.8:
		for i in 3:
			var pad:=grip_right+Vector2(i*6.,float(i)*1.6)
			draw_line(pad,pad+Vector2(-4.,10.),INK,7.,true)
			draw_line(pad,pad+Vector2(-4.,10.),Color("#dfac63"),4.,true)

func _window(action:Dictionary)->void:
	var swing:float=action.open
	var left_w:=lerpf(1.,.29,swing)
	var right_w:=lerpf(.90,.27,swing)
	_pose_texture(SHUTTER,Vector2(545.-49.*swing,151.),Vector2(left_w,1.),-.058)
	_pose_texture(SHUTTER,Vector2(642.+92.*swing,145.),Vector2(right_w,1.),-.066)
	_paper()
	var spark:=.11*float(action.glow)
	for i in 7:
		var x:=804.+float(i)*13.
		var y:=416.+float(i)*3.4
		draw_line(Vector2(x,y),Vector2(x+22.+sin(at*6.+i)*9.,y+.5),Color(.94,.69,.4,spark),2.,true)
	_pose_texture(PRINT,Vector2(411.,461.),Vector2(.68,.49),-.063,Color(1,1,1,float(action.ink)))
	var press:float=action.press
	if press>.06:
		_pose_texture(TAKE,Vector2(435.,478.).lerp(Vector2(415.,430.),press),Vector2(.48,.49),.63)

func _rain(scene:int,t:float)->void:
	for i in rain_seeds.size():
		var v:=rain_seeds[i]
		var x:=fposmod(v.x-t*(72.+v.z*3.),PAPER.x)
		var y:=fposmod(v.y+t*(151.+v.z*4.),PAPER.y)
		if scene==1 and x<761. and y>96.:continue # Dry awning over Mali and the invoice.
		var fall:=Vector2(-5.-v.z*.16,11.+v.z*.58)
		draw_line(Vector2(x,y),Vector2(x,y)+fall,Color(.67,.78,.70,.12+(i%7)*.016),1.1,true)
