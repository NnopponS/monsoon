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
var model:Node3D
var model_texture:TextureRect
var last_orbit:=Vector2.ZERO

func _ready()->void:
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	accessibility_name=_words("Interactive field case","กล่องกลไกภาคสนาม")
	accessibility_description=_words("Arrows turn the dial, Enter operates the shown part, Escape closes.","ลูกศรหมุนเข็ม Enter ใช้กลไก Esc ปิด")
	_claim_focus.call_deferred()
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(760,504)
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d=Viewport.MSAA_DISABLED
	add_child(viewport)
	model=preload("res://src/systems/salvage_inspector.gd").new()
	viewport.add_child(model)
	model.build(String(data.get("kind","tuner")))
	model_texture=TextureRect.new()
	model_texture.mouse_filter=MOUSE_FILTER_IGNORE
	model_texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	model_texture.texture=viewport.get_texture()
	add_child(model_texture)
	resized.connect(_layout_model)
	_layout_model.call_deferred()
	_refresh_model()

func _claim_focus()->void:
	if is_inside_tree() and is_visible_in_tree() and not is_queued_for_deletion():grab_focus()

func present(next:Dictionary,language:String)->void:
	data=next
	locale=language
	_refresh_model()
	queue_redraw()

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

func start_grab(p:Vector2, raw:=Vector2.INF)->void:
	focused_by_key=false
	anchor=p;pointer=p;grab=hotspot(p);hover=grab
	if grab.is_empty():grab="orbit";last_orbit=raw if raw.is_finite() else p
	_refresh_model()
	queue_redraw()

func move_grab(p:Vector2)->void:
	if grab=="orbit" and is_instance_valid(model):
		model.orbit(p-last_orbit)
		last_orbit=p
	pointer=p
	if grab.is_empty():
		hover=hotspot(p)
		mouse_default_cursor_shape=CURSOR_ARROW if hover.is_empty() else CURSOR_POINTING_HAND
	else:mouse_default_cursor_shape=CURSOR_DRAG
	_refresh_model()
	queue_redraw()

func release_grab(p:Vector2)->void:
	var was:=grab
	var delta:=p-anchor
	grab=""
	_refresh_model()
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
			var raw:=design_point(event.position)
			start_grab(_model_point(raw),raw)
		elif not event.pressed and event.index==touch_id:
			touch_id=-1
			release_grab(_model_point(design_point(event.position)))
		accept_event()
	elif event is InputEventScreenDrag and event.index==touch_id:
		move_grab(design_point(event.position) if grab=="orbit" else _model_point(design_point(event.position)))
		accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and touch_id==-1:
		if event.pressed:
			grab_focus()
			var raw:=design_point(event.position)
			start_grab(_model_point(raw),raw)
		else:release_grab(_model_point(design_point(event.position)))
		accept_event()
	elif event is InputEventMouseMotion and touch_id==-1:
		move_grab(design_point(event.position) if grab=="orbit" else _model_point(design_point(event.position)))
	elif event.is_pressed() and not event.is_echo():
		var gamepad_exit:bool=event is InputEventJoypadButton and event.button_index==JOY_BUTTON_B
		if event.is_action_pressed("ui_cancel") or gamepad_exit:operated.emit("leave")
		elif event.is_action_pressed("ui_accept"):operated.emit(_key())
		elif data.get("kind")=="tuner" and _stage()==0 and event.is_action_pressed("ui_left"):operated.emit("left")
		elif data.get("kind")=="tuner" and _stage()==0 and event.is_action_pressed("ui_right"):operated.emit("right")
		else:return
		focused_by_key=true
		accept_event()

func _layout_model() -> void:
	if not is_instance_valid(model_texture):return
	model_texture.position=_origin()
	model_texture.size=DESIGN*_factor()

func _model_point(p:Vector2)->Vector2:
	if is_instance_valid(model) and p.distance_to(CLOSE)>=24.:
		return model.design_hit(p)
	return p

func _refresh_model()->void:
	if is_instance_valid(model):model.update_state(data,grab,pointer,anchor)

func _draw()->void:
	var s:=_factor()
	draw_set_transform(_origin(),0.,Vector2.ONE*s)
	# HUD controls stay 2D and readable; the entire case is a live lit 3D mesh.
	draw_style_box(_plate(Color("#10191dea"),Color("#68634e")),Rect2(CLOSE-Vector2(15,15),Vector2(30,30)))
	draw_line(CLOSE-Vector2(5,5),CLOSE+Vector2(5,5),GOLD,2.,true)
	draw_line(CLOSE+Vector2(-5,5),CLOSE+Vector2(5,-5),GOLD,2.,true)
	var hint:=_hint()
	var font:=get_theme_font("font") if has_theme_font("font") else ThemeDB.fallback_font
	var length:=font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	var plate_size:=minf(360.,length+24.)
	draw_style_box(_plate(Color("#071518d7"),Color("#53645288")),Rect2(Vector2((380.-plate_size)*.5,222.),Vector2(plate_size,24.)))
	draw_string(font,Vector2(maxf(7.,(380.-length)*.5),239.),hint,HORIZONTAL_ALIGNMENT_LEFT,366.,13,Color("#ecdfc4"))

func _plate(color:Color,border:Color)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=color;box.border_color=border
	box.set_corner_radius_all(8);box.set_border_width_all(1)
	return box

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
