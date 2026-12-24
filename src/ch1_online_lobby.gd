extends Control
## Radio desk, Lower Pier. List membership is confirmed by the room host, never simulated.
signal back_requested

const PAPER := Color("#f5ecd4")
const META := Color("#c6c8be")
const AMBER := Color("#d79841")
const WARN := Color("#f2a38a")

var runtime: Node
var thai := true
var public_url := ""
var pending := false
var closing := false
var in_room := false
var entry := VBoxContainer.new()
var room := VBoxContainer.new()
var column := VBoxContainer.new()
var scroll := ScrollContainer.new()
var footer := HBoxContainer.new()
var shade := ColorRect.new()
var dial := Control.new()
var heading := Label.new()
var station := Label.new()
var name_title := Label.new()
var code_title := Label.new()
var room_title := Label.new()
var room_number := Label.new()
var roster_title := Label.new()
var roster := VBoxContainer.new()
var nickname := LineEdit.new()
var code := LineEdit.new()
var copyfield := LineEdit.new()
var create_btn := Button.new()
var join_btn := Button.new()
var share_btn := Button.new()
var start_btn := Button.new()
var back_btn := Button.new()
var message := Label.new()
var host_note := Label.new()

func setup(client:Node, th:bool, invite_code:String="", public_base_url:String="") -> void:
	runtime=client
	thai=th
	public_url=public_base_url.split("?")[0].split("#")[0]
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk_theme:=Theme.new()
	desk_theme.default_font=load("res://assets/fonts/Laksaman.ttf") if ResourceLoader.exists("res://assets/fonts/Laksaman.ttf") else preload("res://assets/fonts/Waree.ttf")
	desk_theme.default_font_size=17
	theme=desk_theme
	add_child(shade)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.color=Color(0.055,0.094,0.094,0.95)
	add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	scroll.add_child(column)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",7)
	_label(column,station,13,AMBER)
	column.add_child(dial)
	dial.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dial.custom_minimum_size.y=13
	dial.draw.connect(_draw_dial)
	dial.resized.connect(dial.queue_redraw)
	_label(column,heading,32,PAPER)
	_rule(column)
	_label(column,host_note,14,META)
	column.add_child(entry)
	column.add_child(room)
	entry.add_theme_constant_override("separation",6)
	room.add_theme_constant_override("separation",5)
	_label(entry,name_title,14,META)
	_make_input(entry,nickname)
	nickname.max_length=24
	_button(entry,create_btn,true,_create_room)
	_label(entry,code_title,14,META)
	_make_input(entry,code)
	code.text=_clean_code(invite_code)
	code.text_changed.connect(_on_code_input)
	code.text_submitted.connect(func(_v): _join_room())
	_label(room,room_title,14,META)
	_label(room,room_number,32,AMBER)
	_button(room,share_btn,false,_share)
	_make_input(room,copyfield)
	copyfield.editable=false
	copyfield.hide()
	_label(room,roster_title,15,META)
	room.add_child(roster)
	_label(column,message,15,META)
	message.hide()
	# No roster, copied link, scrolling, or mobile keyboard can push the main actions offscreen.
	add_child(footer)
	footer.add_theme_constant_override("separation",8)
	_button(footer,back_btn,false,request_back)
	_button(footer,join_btn,false,_join_room)
	_button(footer,start_btn,true,_start)
	for button in [back_btn,join_btn,start_btn]:
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	start_btn.hide()
	back_btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
	room.hide()
	set_language(th)
	resized.connect(_layout)
	_layout()
	if runtime==null:
		_set_status(_t("ไม่พบระบบห้องออนไลน์","Online rooms unavailable."),true)
		create_btn.disabled=true
		join_btn.disabled=true
		return
	if not OS.has_feature("mobile"): create_btn.call_deferred("grab_focus")
	runtime.connect("room_changed",_sync)
	runtime.connect("failed",_failed)
	runtime.connect("disconnected",_disconnected)
	runtime.connect("game_started",_started)
	_sync()

# Screen-printed tuner scale, not a progress indicator or a hidden widget.
func _draw_dial():
	var width:=dial.size.x
	var tone:=Color("#897f67")
	dial.draw_line(Vector2(0,10),Vector2(width,10),tone,1.0)
	for i in range(41):
		var x:=roundf(width*i/40.0)
		dial.draw_line(Vector2(x,1 if i%5==0 else 6),Vector2(x,10),tone,1.0)
	var needle:=roundf(width*0.63)
	dial.draw_colored_polygon(PackedVector2Array([Vector2(needle-3,0),Vector2(needle+3,0),Vector2(needle,9)]),AMBER)

func _label(parent:Control,item:Label,px:int,col:Color):
	parent.add_child(item)
	item.add_theme_font_size_override("font_size",px)
	item.add_theme_color_override("font_color",col)
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _rule(parent:Control):
	var rule:=ColorRect.new()
	rule.color=Color("#786d54")
	rule.custom_minimum_size.y=1
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _style(fill:Color, edge:Color=Color.TRANSPARENT, active:=false) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill
	box.border_width_left=3 if active else 0
	box.border_width_bottom=1
	box.border_color=edge
	box.content_margin_left=12
	box.content_margin_right=12
	box.content_margin_top=3
	box.content_margin_bottom=3
	return box

func _make_input(parent:Control,field:LineEdit):
	parent.add_child(field)
	field.custom_minimum_size.y=44
	field.add_theme_stylebox_override("normal",_style(Color("#232d29"),Color("#817c69")))
	field.add_theme_stylebox_override("focus",_style(Color(0,0,0,0),AMBER,true))
	field.add_theme_color_override("font_color",PAPER)
	field.add_theme_color_override("font_placeholder_color",META)
	field.caret_blink=true

func _button(parent:Control,b:Button,primary:bool,cb:Callable):
	parent.add_child(b)
	b.custom_minimum_size.y=44
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override("normal",_style(Color("#3b3930") if primary else Color("#222a26"),Color("#92826a") if primary else Color("#50574b"),primary))
	b.add_theme_stylebox_override("hover",_style(Color("#45453a"),AMBER,true))
	b.add_theme_stylebox_override("pressed",_style(Color("#514839"),AMBER,true))
	b.add_theme_stylebox_override("disabled",_style(Color("#252923"),Color("#55594e")))
	b.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,AMBER,true))
	b.add_theme_color_override("font_color",PAPER)
	b.add_theme_color_override("font_disabled_color",META)
	b.pressed.connect(cb)

func _layout():
	var w:=size.x
	var h:=size.y
	var mobile:=w<670
	var margin:=16.0 if mobile else clampf(w*0.05,26.0,80.0)
	var top:=12.0 if h<580 or mobile else clampf(h*0.085,26.0,70.0)
	var desk_width:=w if mobile else minf(510.0,w*0.55+margin*2)
	shade.size=Vector2(desk_width,h)
	var inner_width:=maxf(24.0,desk_width-2.0*margin)
	var screen_scale:=maxf(0.25,minf(float(get_window().size.x)/maxf(1.0,w),float(get_window().size.y)/maxf(1.0,h)))
	var button_height:=ceilf(44.0/minf(1.0,screen_scale))
	for button in [back_btn,join_btn,start_btn]:
		button.custom_minimum_size.y=button_height
	var footer_height:=maxf(button_height,footer.get_combined_minimum_size().y)
	footer.size=Vector2(inner_width,footer_height)
	footer.position=Vector2(margin,maxf(0.0,h-footer_height-12.0))
	scroll.position=Vector2(margin,top)
	scroll.size=Vector2(inner_width,maxf(16.0,footer.position.y-top-8.0))
	heading.add_theme_font_size_override("font_size",25 if mobile else 32)

func _t(th:String,en:String)->String:
	return th if thai else en

func set_language(th:bool):
	thai=th
	station.text=_t("คลองตาล   /   สถานีวิทยุชุมชน   /   ๒๕๔๗","KHLONG TAN   /   COMMUNITY RADIO   /   2004")
	heading.text=_t("ห้องวิทยุ","Radio room")
	host_note.text=_t("เจ้าห้องต้องเปิดแท็บเกมไว้ ถ้าเจ้าห้องหลุด ห้องจะปิด","The host’s browser runs the room. Closing the tab or losing connection ends the room.") if OS.has_feature("web") else _t("ถ้าเจ้าห้องออกหรือหลุดจากเกม ห้องจะปิด","The room closes when the host leaves or disconnects.")
	name_title.text=_t("ชื่อที่เพื่อนจะเห็น","Your name on the radio")
	nickname.placeholder_text=_t("ชื่อเล่น","Nickname")
	create_btn.text=_t("สร้างห้อง","Create room")
	code_title.text=_t("หรือเข้าห้องของเพื่อน","Or join a friend's room")
	code.placeholder_text=_t("รหัสห้อง 6 ตัว","6-character room code")
	join_btn.text=_t("เข้าห้อง","Join room")
	room_title.text=_t("รหัสห้อง","Room code")
	share_btn.text=_t("คัดลอกลิงก์ชวนเพื่อน","Copy invite link") if public_url.begins_with("https://") or public_url.begins_with("http://") else _t("คัดลอกรหัสห้อง","Copy room code")
	if OS.has_feature("web"): share_btn.text=_t("คัดลอกลิงก์ชวนเพื่อน","Copy invite link")
	start_btn.text=_t("เริ่มบทที่ ๑","Start Chapter 1")
	back_btn.text=_t("กลับ","Back")
	if in_room: _sync()

func _clean_code(value:String)->String:
	return value.strip_edges().replace(" ","").replace("-","").to_upper()

func _on_code_input(value:String):
	var clean:=_clean_code(value)
	if clean!=value:
		code.text=clean
		code.caret_column=code.text.length()

func _valid_name()->bool:
	if nickname.text.strip_edges().is_empty():
		_set_status(_t("ใส่ชื่อเล่นก่อนเข้าห้อง","Enter your nickname first."),true)
		nickname.grab_focus()
		return false
	return true

func _busy(text:String):
	pending=true
	create_btn.disabled=true
	join_btn.disabled=true
	start_btn.disabled=true
	_set_status(text)

func _create_room():
	if pending or in_room or runtime==null or not _valid_name(): return
	_busy(_t("กำลังเปิดห้อง…","Opening the room…"))
	runtime.call("create_room",nickname.text.strip_edges())

func _join_room():
	if pending or in_room or runtime==null or not _valid_name(): return
	var clean:=_clean_code(code.text)
	var valid:=clean.length()==6
	for c in clean:
		if not "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".contains(c): valid=false
	if not valid:
		_set_status(_t("ตรวจรหัสห้องอีกครั้ง ต้องมี 6 ตัว","Check the code. It must have 6 letters or digits."),true)
		code.grab_focus()
		return
	_busy(_t("กำลังต่อสาย…","Connecting…"))
	runtime.call("join_room",clean,nickname.text.strip_edges())

func _sync():
	if closing or runtime==null: return
	var id:String=str(runtime.get("room_code"))
	if id.is_empty():
		return
	var is_new:=not in_room
	in_room=true
	pending=false
	entry.hide()
	join_btn.hide()
	room.show()
	room_number.text=id
	var members:Array=runtime.get("players")
	var host:=str(runtime.get("host_id"))
	var me:=str(runtime.get("self_id"))
	roster_title.text=_t("ผู้เล่น","Players")+"   %d/4"%members.size()
	for c in roster.get_children():
		roster.remove_child(c)
		c.queue_free()
	for m in members:
		if not m is Dictionary: continue
		var line:=Label.new()
		_label(roster,line,17,PAPER)
		var tags:=PackedStringArray()
		if str(m.get("id",""))==host: tags.append(_t("เจ้าห้อง","host"))
		if str(m.get("id",""))==me: tags.append(_t("คุณ","you"))
		line.text=str(m.get("name",""))+("    ·    "+", ".join(tags) if not tags.is_empty() else "")
	var is_host:bool=runtime.call("is_host")
	start_btn.visible=is_host
	start_btn.disabled=bool(runtime.get("started"))
	back_btn.text=_t("ออกจากห้อง","Leave room")
	_set_status("" if is_host else _t("เข้าห้องแล้ว รอเจ้าห้องเริ่มเกม","You're in. Waiting for the host to start."))
	if is_new and not OS.has_feature("mobile"): share_btn.grab_focus()

func _start():
	if pending or not in_room or not runtime.call("is_host"): return
	_busy(_t("กำลังเริ่มเกม…","Starting…"))
	runtime.call("start_game")

func invite_link()->String:
	if not in_room or runtime==null: return ""
	if public_url.is_empty() and OS.has_feature("web"):
		# Discover only on click. Unsupported/locked-down browser APIs never affect building the form.
		var from_browser:Variant=JavaScriptBridge.eval("(()=>{try{return location.origin+location.pathname}catch(e){return ''}})()",true)
		if from_browser is String:
			public_url=from_browser
	if not public_url.begins_with("https://") and not public_url.begins_with("http://"):
		return str(runtime.get("room_code"))
	return "%s?room=%s"%[public_url,str(runtime.get("room_code")).uri_encode()]

func _share():
	var link:=invite_link()
	if link.is_empty(): return
	copyfield.text=link
	copyfield.show()
	copyfield.grab_focus()
	copyfield.select_all()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(link)
	_set_status(_t("ลิงก์หรือรหัสสำหรับส่งให้เพื่อน","Invite link or code to send to a friend."))

func _started():
	if closing: return
	pending=false
	hide()

func _set_status(text:String,is_error:=false):
	message.text=text
	message.visible=not text.is_empty()
	message.add_theme_color_override("font_color",WARN if is_error else META)

func _failed(key:String,detail:String):
	if closing:return
	pending=false
	create_btn.disabled=false
	join_btn.disabled=false
	start_btn.disabled=false
	var k:=key.to_lower()
	var problem:=_t("ติดต่อห้องไม่ได้ ลองใหม่อีกครั้ง","Couldn't connect. Please try again.")
	if k=="server_full": problem=_t("ห้องเต็มทุกห้อง ลองใหม่ภายหลัง","All rooms are busy. Try again later.")
	elif k=="not_configured": problem=_t("เล่นออนไลน์ได้ในเกมเวอร์ชันเว็บ","Open the web version to play online.")
	elif k in ["browser_unavailable","browser_unsupported","unsupported","webrtc_unavailable","unsupported_browser"]: problem=_t("เบราว์เซอร์ยังเปิดห้องไม่ได้ ลองเปิดลิงก์เกมใน Chrome, Edge หรือ Firefox","This browser couldn't open online rooms. Open the game link in Chrome, Edge or Firefox.")
	elif k in ["signaling_unavailable","signalling_unavailable","network","network_error","server-error","socket-error"]: problem=_t("เชื่อมต่อระบบค้นหาห้องไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง","Room discovery is unavailable. Check your connection and retry.")
	elif k in ["connect_failed","connection_failed","peer_unreachable","ice_failed","webrtc_failed","webrtc","peer_route_failed"]: problem=_t("ต่อไปยังอีกเครื่องไม่ได้ ลองเปลี่ยนจากเครือข่ายที่จำกัดการเชื่อมต่อ","Couldn't reach the other player. Try another network if yours blocks peer connections.")
	elif k=="expired": problem=_t("ห้องปิดไปแล้ว เปิดห้องใหม่แล้วส่งรหัสให้เพื่อน","This room has expired. Create a fresh room and invite your friends.")
	elif k=="overloaded": problem=_t("การเชื่อมต่อห้องไม่ทัน ลองเชื่อมต่อใหม่","The room connection is overloaded. Please reconnect.")
	elif k=="timeout": problem=_t("ระบบห้องไม่ตอบกลับ ลองอีกครั้ง","The room service timed out. Try again.")
	elif k=="invalid_code": problem=_t("ตรวจรหัสห้อง 6 ตัวกับเจ้าห้องอีกครั้ง","Check the 6-character code with your host.")
	elif k=="bad_name" or k=="invalid_name": problem=_t("ชื่อเล่นต้องมี 1–24 ตัวอักษร และไม่มีสัญลักษณ์พิเศษ","Use a nickname of 1–24 characters without special control characters.")
	elif k=="host_left": problem=_t("เจ้าห้องออกแล้ว ลองสร้างห้องใหม่","The host left. Start a new room.")
	elif "full" in k: problem=_t("ห้องเต็มแล้ว (4 คน)","This room is full (4 players).")
	elif "not_found" in k or "unknown" in k: problem=_t("ไม่พบห้อง ตรวจรหัสกับเจ้าห้องอีกครั้ง","Room not found. Check the code with your host.")
	elif "started" in k or "progress" in k: problem=_t("เกมเริ่มแล้ว ลองเข้าห้องใหม่","This game has already started.")
	elif "host" in k or k=="forbidden": problem=_t("เจ้าห้องเป็นผู้เริ่มเกม","Only the host can start.")
	elif not thai and not detail.is_empty(): problem=detail.left(145)
	_set_status(problem,true)

func _disconnected(reason:String):
	if closing:return
	in_room=false
	pending=false
	room.hide()
	start_btn.hide()
	join_btn.show()
	entry.show()
	copyfield.hide()
	code.editable=true
	create_btn.disabled=false
	join_btn.disabled=false
	back_btn.text=_t("กลับ","Back")
	var host_gone:=reason.to_lower().contains("host") or reason.to_lower().contains("expired")
	_set_status(_t("เจ้าห้องหลุดหรือปิดห้องแล้ว สร้างห้องใหม่เพื่อเล่นต่อ","The host disconnected or closed the room. Create a new room to play again.") if host_gone else _t("การเชื่อมต่อขาดหาย หากเจ้าห้องยังอยู่ให้ลองเข้าห้องอีกครั้ง","Connection lost. Rejoin if the host is still there."),true)

func request_back():
	if closing:return
	closing=true
	if runtime!=null: runtime.call("leave_room")
	hide()
	back_requested.emit()

func _unhandled_key_input(event:InputEvent):
	if visible and not closing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		request_back()

func _input(event:InputEvent):
	if not visible or closing: return
	if event is InputEventJoypadButton and event.pressed:
		var jb:=event as InputEventJoypadButton
		var cfg=get_tree().root.find_child("main",true,false)
		var ic=cfg.get("input_cfg") if cfg else null
		var tok:="btn:%d"%int(jb.button_index)
		var aid:String=ic.action_for_token(tok) if ic!=null else ""
		if aid=="back" or jb.button_index==JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			request_back()
		elif aid=="interact" or jb.button_index==JOY_BUTTON_A:
			var focused:=get_viewport().gui_get_focus_owner()
			if focused is Button:
				(focused as Button).pressed.emit()
				get_viewport().set_input_as_handled()
