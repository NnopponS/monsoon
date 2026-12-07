extends Control
## Direct manipulation of the case face. All results still flow through the
## existing authoritative salvage reducer; this control never awards loot.
signal operated(verb:String)
const DESIGN:=Vector2(380,252)
const WOOD:=Color("#69482f")
const BRASS:=Color("#caa56a")
const GOLD:=Color("#ffdc99")
const STEEL:=Color("#253337")
const INK:=Color("#111d20")
const LIGHT:=Color("#8ee7bc")
const WARN:=Color("#e58d68")
const DIAL:=Vector2(157,127)
const TEST:=Vector2(284,132)
const ISOLATE:=Vector2(93,116)
const SOCKET:=Vector2(197,104)
const LEAD:=Vector2(131,176)
const SEND:=Vector2(287,116)
const LIFT:=Vector2(110,154)
const BOLT:=Vector2(188,140)
const PULL:=Vector2(259,108)
const LID:=Vector2(192,187)
const CLOSE:=Vector2(345,36)
var data:Dictionary={}
var locale:="th"
var grab:=""
var anchor:=Vector2.ZERO
var pointer:=Vector2.ZERO
var hover:=""
var touch_id:=-1
var focused_by_key:=false

func _ready()->void:
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	accessibility_name=_words("Interactive field case","กล่องกลไกภาคสนาม")
	accessibility_description=_words("Arrows turn the dial, Enter operates the shown part, Escape closes.","ลูกศรหมุนเข็ม Enter ใช้กลไก Esc ปิด")
	grab_focus.call_deferred()

func _words(en:String,th:String)->String:
	return th if locale=="th" else en

func _factor()->float:
	return maxf(.001,minf(size.x/DESIGN.x,size.y/DESIGN.y))

func _origin()->Vector2:
	return (size-DESIGN*_factor())*.5

func design_point(local:Vector2)->Vector2:
	return (local-_origin())/_factor()

func _stage()->int:
	return int(data.get("stage",0))

func hotspot(p:Vector2)->String:
	if p.distance_to(CLOSE)<24.:return "leave"
	match String(data.get("kind","")):
		"tuner":
			if _stage()==1:return "open" if p.distance_to(LID)<37. else ""
			if p.distance_to(DIAL)<64.:return "dial"
			if p.distance_to(TEST)<32.:return "check"
		"jumper":
			if p.distance_to(ISOLATE)<32.:return "cut"
			if p.distance_to(LEAD)<27.:return "return"
			if p.distance_to(SEND)<31.:return "send"
		"latch":
			if p.distance_to(LIFT)<32.:return "lift"
			if p.distance_to(BOLT)<29.:return "slide"
			if p.distance_to(PULL)<29.:return "pull"
	return ""

func start_grab(p:Vector2)->void:
	focused_by_key=false
	anchor=p;pointer=p;grab=hotspot(p);hover=grab
	queue_redraw()

func move_grab(p:Vector2)->void:
	pointer=p
	if grab.is_empty():
		hover=hotspot(p)
		mouse_default_cursor_shape=CURSOR_ARROW if hover.is_empty() else CURSOR_POINTING_HAND
	else:mouse_default_cursor_shape=CURSOR_DRAG
	queue_redraw()

func release_grab(p:Vector2)->void:
	var was:=grab
	var delta:=p-anchor
	grab=""
	queue_redraw()
	match was:
		"dial":
			if p.distance_to(DIAL)>=12. and p.distance_to(DIAL)<=77.:
				var a:=rad_to_deg(Vector2.UP.angle_to(p-DIAL))
				var tick:=posmod(roundi(a/90.),4)
				if tick!=int(data.get("needle",0)):operated.emit("dial-"+str(tick))
		"return":
			if p.distance_to(SOCKET)<32.:
				operated.emit(was)
		"lift":
			if delta.y < -12. and absf(delta.x)<55.:operated.emit(was)
		"slide":
			if delta.x>14. and absf(delta.y)<49.:operated.emit(was)
		"pull":
			if delta.y>14. and absf(delta.x)<58.:operated.emit(was)
		"check","cut","send","open","leave":
			if hotspot(p)==was:operated.emit(was)

func _key()->String:
	match String(data.get("kind","")):
		"tuner":return "open" if _stage()==1 else "check"
		"jumper":return ["cut","return","send"][mini(_stage(),2)]
		"latch":return ["lift","slide","pull"][mini(_stage(),2)]
	return ""

func _gui_input(event:InputEvent)->void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id==-1:
			touch_id=event.index
			start_grab(design_point(event.position))
		elif not event.pressed and event.index==touch_id:
			touch_id=-1
			release_grab(design_point(event.position))
		accept_event()
	elif event is InputEventScreenDrag and event.index==touch_id:
		move_grab(design_point(event.position))
		accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and touch_id==-1:
		if event.pressed:
			grab_focus()
			start_grab(design_point(event.position))
		else:release_grab(design_point(event.position))
		accept_event()
	elif event is InputEventMouseMotion and touch_id==-1:
		move_grab(design_point(event.position))
	elif event.is_pressed() and not event.is_echo():
		var gamepad_exit:bool=event is InputEventJoypadButton and event.button_index==JOY_BUTTON_B
		if event.is_action_pressed("ui_cancel") or gamepad_exit:operated.emit("leave")
		elif event.is_action_pressed("ui_accept"):operated.emit(_key())
		elif data.get("kind")=="tuner" and _stage()==0 and event.is_action_pressed("ui_left"):operated.emit("left")
		elif data.get("kind")=="tuner" and _stage()==0 and event.is_action_pressed("ui_right"):operated.emit("right")
		else:return
		focused_by_key=true
		accept_event()

func _card(r:Rect2,fill:Color,border:Color,rounding:int=9,width:int=1)->void:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill;box.border_color=border
	box.set_corner_radius_all(rounding);box.set_border_width_all(width)
	draw_style_box(box,r)

func _glow(p:Vector2,r:float,c:Color)->void:
	draw_circle(p,r+3.,Color(c,.17))
	draw_circle(p,r,Color("#0d171a"))
	draw_circle(p,r-2.,c)
	draw_circle(p+Vector2(-1.3,-1.5),1.6,Color("#fff3cc"))

func _screw(p:Vector2)->void:
	draw_circle(p,4.4,Color("#241e1c"))
	draw_circle(p,3.3,Color("#bf9866"))
	draw_line(p-Vector2(1.8,1.8),p+Vector2(1.8,1.8),Color("#633e2b"),1.25,true)

func _grip(p:Vector2,w:float,c:Color)->void:
	var s:=Vector2(w,17)
	_card(Rect2(p-s*.5+Vector2(0,3),s),Color("#15191c"),INK,5)
	_card(Rect2(p-s*.5,s),Color("#6f4e34"),c,5,2)
	for i in 5:
		var d:=Vector2((i-2)*4,0)
		draw_line(p+d-Vector2(0,3),p+d+Vector2(0,3),c.darkened(.26),1.,true)

func _chevron(p:Vector2,angle:float,c:Color)->void:
	var up:=Vector2.UP.rotated(angle)
	var side:=up.orthogonal()
	draw_polyline(PackedVector2Array([p-up*2.-side*5.,p+up*3.,p-up*2.+side*5.]),c,1.65,true)

func _highlight(p:Vector2,r:float)->void:
	draw_arc(p,r,0.,TAU,36,Color(GOLD,.7),1.65,true)

func _stamp(p:Vector2,n:int)->void:
	for k in range(3):
		var q:=p+Vector2((k-1)*8.,0)
		draw_circle(q,2.4,BRASS if k<n else Color("#5d665e"))

func _draw()->void:
	var s:=_factor()
	draw_set_transform(_origin(),0.,Vector2.ONE*s)
	var phase:=_stage()
	var wrong:=not String(data.get("feedback","")).is_empty()
	_card(Rect2(32,45,316,174),Color("#071012a9"),Color(INK,0.),18)
	_card(Rect2(38,54,304,152),WOOD,Color("#31241d"),13,3)
	for i in range(15):
		var y:=62.+i*9.3
		draw_line(Vector2(48.+float(i%3)*7.,y),Vector2(325.-float(i%5)*8.,y+(i%4-1)*1.8),Color("#98664544"),1.,true)
	_card(Rect2(49,66,282,126),STEEL,Color("#a98455"),11,2)
	_card(Rect2(56,73,268,111),Color("#1b292d"),Color("#52605a"),8)
	for p in [Vector2(57,74),Vector2(322,74),Vector2(57,183),Vector2(322,183)]:_screw(p)
	_card(Rect2(CLOSE-Vector2(17,16),Vector2(34,32)),Color("#1a2527"),BRASS if hover=="leave" else Color("#515d54"),7)
	draw_line(CLOSE-Vector2(5,5),CLOSE+Vector2(5,5),GOLD,2,true)
	draw_line(CLOSE+Vector2(-5,5),CLOSE+Vector2(5,-5),GOLD,2,true)
	match String(data.get("kind","")):
		"tuner":_draw_dial(wrong)
		"jumper":_draw_jumper(wrong)
		"latch":_draw_latch(wrong)
	_stamp(Vector2(190,211),phase+int(phase>0 and data.get("kind")=="tuner"))
	var hint:=_hint()
	var font:=ThemeDB.fallback_font
	if has_theme_font("font"):font=get_theme_font("font")
	var length:=font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	draw_string(font,Vector2(maxf(7.,(380.-length)*.5),238.),hint,HORIZONTAL_ALIGNMENT_LEFT,366.,13,Color("#ecdfc4"))

func _draw_dial(wrong:bool)->void:
	draw_circle(DIAL,47.,Color("#10191c"));draw_circle(DIAL,44.,Color("#68523c"))
	draw_circle(DIAL,41.,Color("#102427"));draw_circle(DIAL,36.,Color("#213435"))
	draw_arc(DIAL,42.,0.,TAU,45,BRASS,1.4,true)
	for i in 40:
		var d:=Vector2.UP.rotated(TAU*i/40.)
		var long:=i%10==0
		draw_line(DIAL+d*(30. if long else 34.),DIAL+d*38.,BRASS if long else Color("#687873"),1. if long else .72,true)
	var want:=Vector2.UP.rotated(float(data.get("target",0))*TAU*.25)
	var mark:=DIAL+want*49.;draw_colored_polygon(PackedVector2Array([mark,mark+want*8.+want.orthogonal()*4.5,mark+want*8.-want.orthogonal()*4.5]),GOLD)
	var aim:=Vector2.UP.rotated(float(data.get("needle",0))*TAU*.25)
	if grab=="dial" and pointer.distance_to(DIAL)>10.:aim=(pointer-DIAL).normalized()
	draw_colored_polygon(PackedVector2Array([DIAL+aim*34.,DIAL+aim.orthogonal()*4.,DIAL-aim*8.,DIAL-aim.orthogonal()*4.]),LIGHT)
	draw_circle(DIAL,7.,Color("#987554"));draw_circle(DIAL,4.2,Color("#d7bf85"))
	draw_circle(TEST+Vector2(0,2),15.,INK);draw_circle(TEST,12.,Color("#9b7753"));draw_circle(TEST,9.,Color("#735645"))
	_glow(TEST-Vector2(0,26),4.5,LIGHT if _stage()==1 else (WARN if wrong else BRASS))
	if _stage()==1:
		_grip(LID,61.,GOLD)
		_chevron(LID-Vector2(0,14),0.,GOLD)
	elif hover=="check":_highlight(TEST,18.)
	if grab=="dial" or hover=="dial":_highlight(DIAL,58.)

func _draw_jumper(wrong:bool)->void:
	_card(Rect2(ISOLATE-Vector2(19,27),Vector2(38,55)),Color("#34464a"),BRASS,8)
	var arm_at:=ISOLATE+Vector2(0,14 if _stage()>=1 else -14)
	draw_line(ISOLATE,arm_at,Color("#daae67"),7.,true)
	_glow(arm_at,6.,LIGHT if _stage()>=1 else WARN)
	_screw(ISOLATE+Vector2(0,23))
	draw_circle(SOCKET,16.,Color("#243237"))
	draw_circle(SOCKET,12.,Color("#b19168"))
	draw_circle(SOCKET,8.,Color("#0b1518"))
	if _stage()>=2:draw_circle(SOCKET,6.,LIGHT)
	var lead_pixel:=SOCKET if _stage()>=2 else (pointer if grab=="return" else LEAD)
	var curve:=PackedVector2Array()
	var fixed:=Vector2(103,181);var sag:=Vector2(178,198)
	for j in range(21):
		var u:=j/20.
		curve.append(fixed.lerp(sag,u).lerp(sag.lerp(lead_pixel,u),u))
	draw_polyline(curve,Color("#141b1d"),9.,true)
	draw_polyline(curve,Color("#a46551"),5.2,true)
	draw_circle(lead_pixel,8.,Color("#332923"));draw_circle(lead_pixel,5.1,Color("#deb980"))
	draw_circle(SEND+Vector2(0,2),16.,INK);draw_circle(SEND,13.,Color("#9b7753"));draw_circle(SEND,8.,Color("#564238"))
	_glow(SEND-Vector2(0,25),4.6,WARN if wrong else (LIGHT if _stage()>=2 else BRASS))
	var hint_marker:=ISOLATE if _stage()==0 else (SOCKET if _stage()==1 else SEND)
	_highlight(hint_marker,23. if _stage()!=0 else 31.)

func _draw_latch(wrong:bool)->void:
	var raised:=_stage()>=1
	var slid:=_stage()>=2
	var lifted:=clampf(pointer.y-anchor.y,-28.,0.) if grab=="lift" else (-17. if raised else 0.)
	var offset:=clampf(pointer.x-anchor.x,0.,25.) if grab=="slide" and raised else (24. if slid else 0.)
	var drop:=clampf(pointer.y-anchor.y,0.,24.) if grab=="pull" and slid else 0.
	_card(Rect2(Vector2(82,87),Vector2(216,77)),Color("#765037"),Color("#b58a55"),7,2)
	for i in 4:draw_line(Vector2(87.,98.+i*16.),Vector2(292.,96.+i*16.),Color("#4c382d"),1.15,true)
	_grip(LIFT+Vector2(0,lifted),37.,BRASS)
	_card(Rect2(BOLT-Vector2(27,8),Vector2(66,16)),Color("#352a25"),Color("#b08a58"),4)
	_grip(BOLT+Vector2(offset-6.,0),27.,GOLD if raised else BRASS)
	_grip(PULL+Vector2(0,drop),35.,BRASS)
	_glow(Vector2(291,167),4.,WARN if wrong else (LIGHT if slid else BRASS))
	if not raised:_chevron(LIFT-Vector2(0,17),0.,GOLD)
	elif not slid:_chevron(BOLT+Vector2(47,0),PI*.5,GOLD)
	else:_chevron(PULL+Vector2(0,17),PI,GOLD)

func _hint()->String:
	if not String(data.get("feedback","")).is_empty():
		return _words("Check the marks and try again.","ดูรอยบาก แล้วลองอีกครั้ง")
	match _key():
		"check": return _words("Turn to the brass mark. Press the switch.","หมุนไปที่รอยทอง แล้วกดสวิตช์")
		"open": return _words("Lift the released handle.","เปิดด้ามที่ปลดล็อกแล้ว")
		"cut": return _words("Switch off the power.","โยกสวิตช์ตัดไฟ")
		"return": return _words("Drag the lead into its socket.","ลากหัวสายเข้าเบ้า")
		"send": return _words("Push the power contact.","กดหน้าสัมผัสจ่ายไฟ")
		"lift": return _words("Raise the handle.","ลากด้ามขึ้น")
		"slide": return _words("Slide the bolt right.","เลื่อนสลักไปขวา")
		"pull": return _words("Pull the lid handle down.","ลากด้ามฝากล่องลง")
	return ""
