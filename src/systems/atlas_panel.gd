extends Control
## Full-bleed field notebook with one route strip. The paper, selection and
## chase view are local UI. Only an accepted pin changes the real route.
signal request(id:String,arg:String)
const CHART:=preload("res://src/systems/field_atlas.gd")
const TEAL:=Color("#203c36")
const CREAM:=Color("#f0e5c9")
var thai:=false
var font:Font
var title_font:Font
var initial:Dictionary={}
var chart:Control
var choices:Array=[]
var index:=0
var last_pin:=""
var inspected:=""
var note_cache:=""
var folio:VBoxContainer
var mast:HBoxContainer
var bottom:VBoxContainer
var zoom_row:HBoxContainer
var title:Label
var subtitle:Label
var picked:Label
var guide_button:Button
var track_button:Button
var caption:Label
var deck1:HBoxContainer
var deck2:HBoxContainer
var deck3:HBoxContainer
var zoom_buttons:Array[Button]=[]
var pad_pan:=Vector2.ZERO
var narrow:=false
func tr2(en:String,th:String)->String:return th if thai else en
func _lb(text:String,px:int,col:Color,serif:=false)->Label:
	var l:=Label.new();l.text=text;l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",col)
	if serif and title_font:l.add_theme_font_override("font",title_font)
	elif font:l.add_theme_font_override("font",font)
	return l
func _row(p:Node,space:int)->HBoxContainer:
	var r:=HBoxContainer.new();r.add_theme_constant_override("separation",space);p.add_child(r);return r
func _style(bg:Color,focus:=false)->StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=bg;s.set_content_margin_all(4)
	if focus:s.draw_center=false;s.set_border_width_all(2);s.border_color=Color("#ffcb7a")
	return s
func _button(parent:Node,label:String,hint:String,cb:Callable,tag:String,light:=false)->Button:
	var b:=Button.new();b.text=label;b.tooltip_text=hint;b.accessibility_name=hint
	b.set_meta("playtest_action",tag);b.set_meta("playtest_arg","")
	b.custom_minimum_size=Vector2(44,42);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",17)
	if font:b.add_theme_font_override("font",font)
	for state:String in ["normal","hover","pressed","focus"]:
		var bg:=Color.TRANSPARENT if state=="normal" else (Color("#c7b99b") if light else Color("#436056"))
		b.add_theme_stylebox_override(state,_style(bg,state=="focus"))
	for state:String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,TEAL if light else CREAM)
	b.pressed.connect(cb);parent.add_child(b);return b
func _ready()->void:
	name="VillageSurvey"
	mouse_filter=MOUSE_FILTER_STOP
	var back:=ColorRect.new();back.color=CREAM;add_child(back);back.set_anchors_and_offsets_preset(PRESET_FULL_RECT);back.mouse_filter=MOUSE_FILTER_IGNORE
	folio=VBoxContainer.new();add_child(folio);folio.set_anchors_and_offsets_preset(PRESET_FULL_RECT);folio.add_theme_constant_override("separation",0)
	var header:=MarginContainer.new();folio.add_child(header);header.add_theme_constant_override("margin_left",16);header.add_theme_constant_override("margin_right",12)
	mast=_row(header,12)
	title=_lb(tr2("Village field atlas","แผนที่ภาคสนาม"),26,TEAL,true);mast.add_child(title)
	subtitle=_lb(tr2("FLOOD SURVEY   /   2004","สมุดสำรวจน้ำหลาก   /   พ.ศ. ๒๕๔๗"),14,Color("#665b45"))
	subtitle.size_flags_horizontal=SIZE_EXPAND_FILL;mast.add_child(subtitle)
	var spacer:=Control.new();spacer.size_flags_horizontal=SIZE_EXPAND_FILL;mast.add_child(spacer)
	_button(mast,tr2("Close  ×","ปิด  ×"),tr2("Return to play","กลับไปเล่น"),func():request.emit("resume",""),"resume",true)
	var rule:=ColorRect.new();rule.color=Color("#567466");rule.custom_minimum_size.y=2;folio.add_child(rule)
	chart=CHART.new();chart.font=font;chart.thai=thai;chart.data=initial;chart.size_flags_vertical=SIZE_EXPAND_FILL;folio.add_child(chart)
	chart.track.connect(func(id:String):
		inspected=""
		for j in choices.size():
			if choices[j].id==id:index=j;break
		_update(false);request.emit("guide_pin",id))
	chart.inspect_record.connect(func(id:String):inspected=id;_update(false))
	var deck:=PanelContainer.new();deck.add_theme_stylebox_override("panel",_style(TEAL));folio.add_child(deck)
	var inset:=MarginContainer.new();inset.add_theme_constant_override("margin_left",9);inset.add_theme_constant_override("margin_right",9);deck.add_child(inset)
	bottom=VBoxContainer.new();bottom.add_theme_constant_override("separation",0);inset.add_child(bottom)
	deck1=_row(bottom,4);deck2=_row(bottom,4);deck3=_row(bottom,3)
	_button(deck1,"‹",tr2("Previous destination","เป้าหมายก่อนหน้า"),cycle.bind(-1),"atlas_prev")
	picked=_lb("",18,CREAM,true);picked.size_flags_horizontal=SIZE_EXPAND_FILL;picked.clip_text=true;picked.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;deck1.add_child(picked)
	_button(deck1,"›",tr2("Next destination","เป้าหมายถัดไป"),cycle.bind(1),"atlas_next")
	track_button=_button(deck1,tr2("Track","นำทาง"),tr2("Trace a walking route","วาดเส้นทางเดิน"),func():if not choices.is_empty():request.emit("guide_pin",str(choices[index].id)),"guide_pin")
	guide_button=_button(deck1,"",tr2("Toggle route guidance","เปิดหรือปิดการนำทาง"),func():request.emit("guide_toggle",""),"guide_toggle")
	zoom_buttons.append(_button(deck1,"−",tr2("Zoom out","ย่อแผนที่"),chart.zoom_by.bind(1/1.25),"atlas_out"))
	zoom_buttons.append(_button(deck1,"+",tr2("Zoom in","ขยายแผนที่"),chart.zoom_by.bind(1.25),"atlas_in"))
	zoom_buttons.append(_button(deck1,tr2("Fit","พอดี"),tr2("Fit the village on screen","ดูทั้งหมู่บ้าน"),chart.reset_view,"atlas_fit"))
	caption=_lb("",14,Color("#bbd1bd"));caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.size_flags_horizontal=SIZE_EXPAND_FILL;deck3.add_child(caption)
	refresh(initial,true);resized.connect(_reflow);_reflow()
func _reflow()->void:
	if not title:return
	narrow=size.x<650.
	title.add_theme_font_size_override("font_size",19 if narrow else 26)
	subtitle.visible=not narrow
	var destination:=deck2 if narrow else deck1
	for b:Button in [guide_button]+zoom_buttons:
		if b.get_parent()!=destination:b.reparent(destination)
	deck2.visible=narrow
func refresh(d:Dictionary,first:=false)->void:
	initial=d
	if not is_instance_valid(chart):return
	var prev_id: String="" if choices.is_empty() else str(choices[clampi(index,0,choices.size()-1)].id)
	choices=d.get("route_targets",[]);var route:Dictionary=d.get("route_guidance",{});var pin:=str(route.get("pin",""))
	var exact:=pin if first or last_pin!=pin else prev_id
	index=0
	for j in choices.size():
		if choices[j].id==exact:index=j;break
	last_pin=pin;chart.data=d;chart.queue_redraw()
	guide_button.text=tr2("Guide: on","นำทาง: เปิด") if route.get("enabled",false) else tr2("Guide: off","นำทาง: ปิด")
	var objective_text:=str(d.get("objective",""));var journal:=str(d.get("story_journal",""));note_cache=(journal+"    ·    "+objective_text) if not journal.is_empty() else objective_text;caption.text=note_cache
	_update(false)
func cycle(step:int)->void:
	if choices.is_empty():return
	inspected="";index=posmod(index+step,choices.size());_update(true)
func _update(center_pin:bool)->void:
	if not inspected.is_empty():
		for m:Dictionary in initial.get("markers",[]):
			if str(m.id)!=inspected:continue
			chart.select(inspected);picked.text=str(m.title);track_button.disabled=true
			var summary:=str(m.get("detail",""))
			caption.text=summary if not summary.is_empty() else (tr2("Filed in the journal","บันทึกลงสมุดแล้ว") if m.get("done",false) else tr2("Printed landmark","สถานที่บนแผนที่"))+"    ·    "+note_cache
			return
		inspected=""
	caption.text=note_cache
	track_button.disabled=choices.is_empty()
	picked.text=str(choices[index].title) if not choices.is_empty() else tr2("No open routes","ยังไม่มีเส้นทาง")
	if choices.is_empty():chart.select("");return
	chart.select(str(choices[index].id),center_pin)
func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:chart.zoom_by(1.15)
			KEY_MINUS,KEY_KP_SUBTRACT:chart.zoom_by(1/1.15)
			KEY_HOME:chart.reset_view()
			KEY_W:chart.nudge(Vector2(0,25))
			KEY_A:chart.nudge(Vector2(25,0))
			KEY_S:chart.nudge(Vector2(0,-25))
			KEY_D:chart.nudge(Vector2(-25,0))
			_:return
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER:chart.zoom_by(1/1.2)
			JOY_BUTTON_RIGHT_SHOULDER:chart.zoom_by(1.2)
			_:return
	elif event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_RIGHT_X:pad_pan.x=event.axis_value if absf(event.axis_value)>.22 else 0.
		elif event.axis==JOY_AXIS_RIGHT_Y:pad_pan.y=event.axis_value if absf(event.axis_value)>.22 else 0.
		else:return
	else:return
	get_viewport().set_input_as_handled()
func _process(delta:float)->void:
	if not pad_pan.is_zero_approx():chart.nudge(-pad_pan*minf(delta,.1)*320.)
