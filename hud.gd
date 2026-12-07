extends CanvasLayer
## The field radio, travel journal and topographic map belong to the player.
signal action(id: String, argument: String)
signal touch_axes(move: Vector2, look: Vector2)
var theme_font: Font
var talent_key := ""
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
const UI_ICONS := {
	"recorder":preload("res://assets/ui/recorder.svg"),"map":preload("res://assets/ui/map.svg"),
	"Resonance":preload("res://assets/ui/resonance.svg"),"Wayfarer":preload("res://assets/ui/wayfarer.svg"),
	"Warden":preload("res://assets/ui/warden.svg"),"Legacy":preload("res://assets/ui/legacy.svg"),
	"bell":preload("res://assets/ui/bell.svg"),"lantern":preload("res://assets/ui/lantern.svg"),
	"thread":preload("res://assets/ui/thread.svg"),"help":preload("res://assets/ui/help.svg"),
	"pause":preload("res://assets/ui/settings.svg")
}
const BINDER := preload("res://assets/ui/field-binder.png")
const INSET := preload("res://assets/ui/field-inset.png")
const TAPE_PLATE := preload("res://assets/ui/side-a.png")
const INK := Color("#101d24")
const PAPER := Color("#fff1d5")
const MIST := Color("#b6ceca")
const GOLD := Color("#ffce7d")
const SEA := Color("#70ddd0")
const EMBER := Color("#ff997b")
var lang := "en"
var status: Dictionary = {}
var active_screen := "title"
var modal_data: Dictionary = {}
var stage: Control
var field: Control
var overlay: Control
var toast_label: Label
var objective_text: Label
var prompt_text: Label
var vital_text: Label
var signal_text: Label
var map_tool_btn: Button
var talent_tool_btn: Button
var menu_tool_btn: Button
var health: ProgressBar
var focus: ProgressBar
var reticle: Control
var live_map
var toast_time := 0.
var touch_enabled := false
var _draw_key := ""
var mute_on := false
var coop_status: Dictionary = {"state":"idle"}
var coop_note: Label
var invite_value: Label
var coop_host_button: Button
var coop_join_button: Button
var coop_copy_button: Button
var coop_leave_button: Button
var join_field: LineEdit
var _touch_widgets: Array[Control] = []

class TitleMatte extends Control:
	var wordmark := true
	var compact := false
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		# Only contrast handling. No blur, extra world pass, grain update, or pixel shader.
		var p:=PackedVector2Array([Vector2(0,0),Vector2(size.x*.26,0),Vector2(size.x*.62,0),Vector2(size.x,0),Vector2(0,size.y),Vector2(size.x*.26,size.y),Vector2(size.x*.62,size.y),size])
		var profile:=PackedFloat32Array([.85,.64,.10,0.]) if wordmark and not compact else (PackedFloat32Array([.34,.28,.18,.04]) if compact else PackedFloat32Array([.60,.59,.49,.37]))
		var tones:=PackedColorArray()
		for i in 8: tones.append(Color(.025,.052,.063,profile[i%4]))
		for j in 3:
			draw_polygon(PackedVector2Array([p[j],p[j+1],p[j+5],p[j+4]]),PackedColorArray([tones[j],tones[j+1],tones[j+5],tones[j+4]]))
		# Bottom shadow is independent, so a narrow phone can fit the whole wordmark.
		var top:=size.y*(.10 if compact else .53)
		var bottom:=Color(.025,.052,.063,.90 if compact else .51)
		var zero:=Color(bottom,0.)
		draw_polygon(PackedVector2Array([Vector2(0,top),Vector2(size.x,top),size,Vector2(0,size.y)]),PackedColorArray([zero,zero,bottom,bottom]))
		if not wordmark: return
		var inset:=10. if compact else 22.
		var k:=Color("#a68a61")
		for marker:Vector2 in [Vector2(inset,inset),Vector2(size.x-inset,inset),Vector2(inset,size.y-inset),Vector2(size.x-inset,size.y-inset)]:
			var a:float=1. if marker.x<size.x*.5 else -1.
			var b:float=1. if marker.y<size.y*.5 else -1.
			draw_polyline(PackedVector2Array([marker+Vector2(20*a,0),marker,marker+Vector2(0,20*b)]),k,1.0,true)

class ThumbPad extends Control:
	signal changed(axis: Vector2)
	var axis := Vector2.ZERO
	var touch_index := -1
	var tint := Color("#70ddd0")
	var caption := ""
	var pad_font: Font
	func _draw() -> void:
		var center := size*.5
		var radius := minf(size.x,size.y)*.41
		draw_circle(center,radius,Color("#0d24296b"))
		draw_arc(center,radius,0,TAU,40,Color(tint,.58),1.5,true)
		draw_circle(center+axis*radius*.67,radius*.23,Color(tint,.68))
		draw_string(pad_font if pad_font else ThemeDB.fallback_font,Vector2(1,size.y),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x-2,13,tint)
	func _pick(v: Vector2) -> void:
		axis=((v-size*.5)/maxf(3.,minf(size.x,size.y)*.38)).limit_length(1.)
		changed.emit(axis);queue_redraw()
	func reset() -> void:
		touch_index=-1;axis=Vector2.ZERO;changed.emit(axis);queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed and touch_index==-1: touch_index=e.index;_pick(e.position);accept_event()
			elif not e.pressed and touch_index==e.index: reset();accept_event()
		elif e is InputEventScreenDrag and e.index==touch_index: _pick(e.position);accept_event()
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and touch_index<0:
			if e.pressed: _pick(e.position)
			else: reset()
			accept_event()
		elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT and touch_index<0: _pick(e.position);accept_event()

class FieldMap extends Control:
	var data: Dictionary = {}
	var small := false
	var magnification := 1.
	var pan := Vector2.ZERO
	var thai := false
	var drag := false
	var font: Font
	func _ready() -> void:
		clip_contents = true
		if not font: font = ThemeDB.fallback_font
		if not small:
			mouse_default_cursor_shape = Control.CURSOR_DRAG
	func _xz(v: Variant) -> Vector2:
		if v is Vector3: return Vector2(v.x,v.z)
		if v is Vector2: return v
		return Vector2.ZERO
	func _plot(v: Vector2, center: Vector2, sc: float) -> Vector2:
		return size*.5 + (v-center)*sc+pan
	func _draw() -> void:
		if not font: font = ThemeDB.fallback_font
		var dim := minf(size.x,size.y)
		if dim < 2.: return
		var base := Color("#13292e")
		draw_rect(Rect2(Vector2.ZERO,size),base)
		var player := _xz(data.get("position",Vector3.ZERO))
		var marks: Array = data.get("markers",[])
		var low := Vector2.ZERO
		var high := Vector2.ZERO
		for m in marks:
			if m is Dictionary:
				var p := _xz(m.get("position",Vector3.ZERO))
				low = low.min(p); high = high.max(p)
		var cen := (low+high)*.5
		var bounds := high-low
		var sc := minf(size.x/maxf(240.,bounds.x+95.),size.y/maxf(240.,bounds.y+95.))*magnification
		if small:
			cen = player
			sc = dim/98.
		var grid := 32.*sc
		var origin := _plot(Vector2.ZERO,cen,sc)
		var xx := fposmod(origin.x,grid)
		while xx < size.x:
			draw_line(Vector2(xx,0),Vector2(xx,size.y),Color("#254044"),1.)
			xx += grid
		var yy := fposmod(origin.y,grid)
		while yy < size.y:
			draw_line(Vector2(0,yy),Vector2(size.x,yy),Color("#254044"),1.)
			yy += grid
		# The map reads the same surveyed route segments and canal widths as the world mesh.
		for canal in data.get("canals",[]):
			var a:=_plot(Vector2(canal[0],-200.),cen,sc);var b:=_plot(Vector2(canal[0],200.),cen,sc)
			draw_line(a,b,Color("#345654"),maxf(1.,sc*(canal[1]+1.8)),true)
			draw_line(a,b,Color("#397c80"),maxf(1.,sc*canal[1]),true)
		var roads:Array=data.get("roads",[])
		for rd in roads:
			if rd is Array and rd.size()>=3:
				var a:=_plot(_xz(rd[0]),cen,sc);var b:=_plot(_xz(rd[1]),cen,sc)
				var primary: bool = rd.size()>=4 and bool(rd[3])
				var width := maxf(1.5,sc*float(rd[2]))
				draw_line(a,b,Color("#263932"),width+2.0,true)
				draw_line(a,b,Color("#a99269") if primary else Color("#6f7359"),width,true)
				draw_circle(a,width*.5,Color("#a99269") if primary else Color("#6f7359"))
				draw_circle(b,width*.5,Color("#a99269") if primary else Color("#6f7359"))
		var font_size := 12 if small else 16
		for itm in marks:
			if not itm is Dictionary: continue
			var at := _plot(_xz(itm.get("position",Vector3.ZERO)),cen,sc)
			var done := bool(itm.get("done",false))
			var col := Color("#81b8af") if done else Color("#ffcd7e")
			var minor := bool(itm.get("minor",false))
			if minor: col=Color("#a69fc9") if not done else Color("#81b8af")
			var rad := (2.5 if small else 3.5) if minor else (3.5 if small else 6.)
			draw_colored_polygon(PackedVector2Array([at+Vector2(0,-rad),at+Vector2(rad,0),at+Vector2(0,rad),at+Vector2(-rad,0)]),col)
			if not small and (not minor or magnification >= 1.5):
				var label := str(itm.get("title",itm.get("id","")))
				var max_x := maxf(3.,size.x-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x-5.)
				var text_at := Vector2(clampf(at.x+9.,3.,max_x),clampf(at.y-6.,18.,size.y-5.))
				draw_string_outline(font,text_at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("#142c30"))
				draw_string(font,text_at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,col)
		var here := _plot(player,cen,sc)
		var direction := Vector2(-sin(float(data.get("heading",0))),-cos(float(data.get("heading",0))))
		var right := direction.rotated(PI*.5)
		draw_circle(here,8.,Color("#15242c"))
		draw_colored_polygon(PackedVector2Array([here+direction*9.,here-direction*6.+right*5.,here-direction*3.,here-direction*6.-right*5.]),Color("#70ddd0"))
		draw_rect(Rect2(Vector2.ZERO,size),Color("#496666"),false,2.)
		if not small:
			var ruler:=Color("#90a696")
			for x in range(17,int(size.x)-10,12):
				var length:=6 if (x-17)%60==0 else 3
				draw_line(Vector2(x,2),Vector2(x,2+length),ruler);draw_line(Vector2(x,size.y-2),Vector2(x,size.y-2-length),ruler)
			var chart_scale:=20.0*sc
			var bar:=Vector2(16,size.y-18)
			draw_rect(Rect2(bar-Vector2(4,15),Vector2(maxf(chart_scale+11,56),21)),Color("#142b2e"))
			for i in 4:
				draw_rect(Rect2(bar+Vector2(i*chart_scale*.25,0),Vector2(chart_scale*.25,3)),Color("#d9c49b") if i%2==0 else Color("#687f76"))
			draw_string(font,bar-Vector2(0,3),"20 m",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#f0dbb3"))
		var north:=Vector2(15,20)
		draw_colored_polygon(PackedVector2Array([north+Vector2(0,-9),north+Vector2(-4,5),north+Vector2(0,2)]),Color("#dfbc82"))
		draw_colored_polygon(PackedVector2Array([north+Vector2(0,-9),north+Vector2(4,5),north+Vector2(0,2)]),Color("#80a39e"))
		draw_string(font,Vector2(22,23),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#dfd3b8"))
	func zoom_by(factor: float) -> void:
		magnification = clampf(magnification*factor,.75,5.)
		queue_redraw()
	func reset_view() -> void:
		magnification=1.;pan=Vector2.ZERO;queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if small: return
		if e is InputEventMouseButton:
			if e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_by(1.25);accept_event()
			if e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_by(.8);accept_event()
			if e.button_index==MOUSE_BUTTON_LEFT: drag=e.pressed;accept_event()
		if e is InputEventMouseMotion and drag:
			pan = (pan+e.relative).clamp(-size,size);queue_redraw();accept_event()
		if e is InputEventScreenDrag:
			pan = (pan+e.relative).clamp(-size,size);queue_redraw();accept_event()

func _refresh_talents() -> void:
	if active_screen in ["skills","legacy"]: show_screen(active_screen,modal_data)
func _t(en: String, th: String) -> String:
	return th if lang == "th" else en
func _box(bg: Color, border: Color, pad: int = 12) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color=bg;b.border_color=border;b.set_border_width_all(1);b.set_corner_radius_all(3)
	b.content_margin_left=pad;b.content_margin_right=pad;b.content_margin_top=pad*.58;b.content_margin_bottom=pad*.58
	return b
func _label(s: String, pts: int, col: Color=PAPER, wrap: bool=false) -> Label:
	var l:=Label.new();l.text=s;l.add_theme_font_size_override("font_size",pts);l.add_theme_color_override("font_color",col)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l
func _folio(material: Texture2D, pad: int) -> StyleBoxTexture:
	var frame:=StyleBoxTexture.new();frame.texture=material
	frame.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	frame.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: frame.set_texture_margin(side,18)
	frame.content_margin_left=pad;frame.content_margin_right=pad
	frame.content_margin_top=pad*.58;frame.content_margin_bottom=pad*.58
	return frame
func _glyph(parent: Control, key: String, width:=30) -> void:
	if not UI_ICONS.has(key): return
	var mark:=TextureRect.new();mark.texture=UI_ICONS[key];mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE;mark.custom_minimum_size=Vector2(width,width);parent.add_child(mark)
func _plate(parent: Control) -> PanelContainer:
	var p:=PanelContainer.new();p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",_folio(INSET,12));parent.add_child(p);return p
func _pin(c: Control, ax: float, ay: float, bx: float, by: float, l: float,t: float,r: float,b: float) -> void:
	c.anchor_left=ax;c.anchor_top=ay;c.anchor_right=bx;c.anchor_bottom=by
	c.offset_left=l;c.offset_top=t;c.offset_right=r;c.offset_bottom=b
func _btn(s: String, id: String, arg: String="", primary: bool=false) -> Button:
	var b:=Button.new();b.text=s;b.custom_minimum_size=Vector2(0,43)
	b.set_meta("playtest_action",id);b.set_meta("playtest_arg",arg)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_stylebox_override("normal",_box(GOLD if primary else Color("#203339"),GOLD if primary else Color("#59716c")))
	b.add_theme_stylebox_override("hover",_box(SEA,SEA));b.add_theme_stylebox_override("pressed",_box(GOLD,GOLD))
	b.add_theme_stylebox_override("disabled",_box(Color("#1a292d"),Color("#39474b")))
	if not primary and id in ["map","pause","help","skills","legacy"]:
		var icon_key:=str({"skills":"Resonance","legacy":"Legacy"}.get(id,id))
		b.icon=UI_ICONS[icon_key];b.add_theme_constant_override("icon_max_width",18)
		b.add_theme_color_override("icon_hover_color",Color("#30423c"));b.add_theme_color_override("icon_pressed_color",Color("#30423c"))
	b.pressed.connect(func(): action.emit(id,arg));return b
# Exposes geometry only; the browser runner still presses a real visible button.
func playtest_button_center(id: String, arg: String="") -> Array:
	for n in stage.find_children("*","Button",true,false):
		if n is Button and n.is_visible_in_tree() and not n.disabled and n.get_meta("playtest_action","")==id and (arg=="" or n.get_meta("playtest_arg","")==arg):
			var at: Vector2=n.get_global_rect().get_center()
			return [at.x,at.y]
	return []
func _stack(p: Control, gap:=6) -> VBoxContainer:
	var v:=VBoxContainer.new();v.add_theme_constant_override("separation",gap);p.add_child(v);return v
func _row(p: Control, gap:=8) -> HBoxContainer:
	var h:=HBoxContainer.new();h.add_theme_constant_override("separation",gap);p.add_child(h);return h
func _meter(col: Color) -> ProgressBar:
	var b:=ProgressBar.new();b.show_percentage=false;b.custom_minimum_size=Vector2(0,6)
	b.add_theme_stylebox_override("background",_box(Color("#324851"),Color("#324851"),0))
	b.add_theme_stylebox_override("fill",_box(col,col,0));b.mouse_filter=Control.MOUSE_FILTER_IGNORE;return b
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	var thai_path:="res://assets/NotoSansThai-Regular.ttf"
	if not ResourceLoader.exists(thai_path) and ResourceLoader.exists("res://assets/fonts/NotoSansThai-Regular.ttf"): thai_path="res://assets/fonts/NotoSansThai-Regular.ttf"
	if ResourceLoader.exists(thai_path):
		var local_font: Font=load(thai_path)
		var composite:=FontVariation.new();composite.base_font=ThemeDB.fallback_font;composite.fallbacks=[local_font];theme_font=composite
	stage=Control.new();add_child(stage);stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if theme_font:
		var topo:=Theme.new();topo.default_font=theme_font;stage.theme=topo
	field=Control.new();stage.add_child(field);field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);field.mouse_filter=Control.MOUSE_FILTER_IGNORE
	touch_enabled=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_build_field()
	overlay=Control.new();stage.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	toast_label=_label("",19,GOLD,true);stage.add_child(toast_label);_pin(toast_label,.23,.18,.77,.18,0,0,0,64);toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_constant_override("outline_size",6);toast_label.add_theme_color_override("font_outline_color",INK)
	show_screen(active_screen,modal_data)
func _field_tool(id: String) -> Button:
	var b:=_btn("",id);b.custom_minimum_size=Vector2(48,46)
	b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width",23)
	b.add_theme_stylebox_override("normal",_box(Color("#172c31df"),Color("#937e58"),5))
	return b
func _reading(p: Control, tint: Color) -> Array:
	var row:=_row(p,7)
	var label:=_label("",15,tint);label.custom_minimum_size.x=116
	row.add_child(label)
	var meter:=_meter(tint);meter.custom_minimum_size.x=73
	meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(meter)
	return [label,meter]
func _build_field() -> void:
	var objective_plate:=_plate(field);_pin(objective_plate,0,0,.51,0,17,15,-10,15)
	objective_plate.add_theme_stylebox_override("panel",_box(Color("#12292be8"),Color("#887552"),10))
	objective_text=_label("",20,PAPER,true);objective_text.accessibility_name=_t("Current objective","เป้าหมายปัจจุบัน")
	objective_plate.add_child(objective_text)
	var panel:=_plate(field);_pin(panel,0,1,0,1,17,-74,231,-16)
	panel.add_theme_stylebox_override("panel",_box(Color("#14262ae8"),Color("#746146"),9))
	var readings:=_stack(panel,3)
	var hp_line:=_reading(readings,Color("#ffb19a"));vital_text=hp_line[0];health=hp_line[1]
	var sg_line:=_reading(readings,Color("#a1ede0"));signal_text=sg_line[0];focus=sg_line[1]
	var cs:=ColorRect.new();cs.color=PAPER;field.add_child(cs);_pin(cs,.5,.5,.5,.5,-2,-2,2,2);cs.mouse_filter=Control.MOUSE_FILTER_IGNORE;reticle=cs
	prompt_text=_label("",18,PAPER,true);field.add_child(prompt_text);_pin(prompt_text,.21,.61,.79,.61,0,0,0,67);prompt_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;prompt_text.add_theme_constant_override("outline_size",6);prompt_text.add_theme_color_override("font_outline_color",INK)
	var actions:=HBoxContainer.new();field.add_child(actions);_pin(actions,1,1,1,1,-179,-62,-17,-16);actions.alignment=BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation",6)
	map_tool_btn=_field_tool("map");actions.add_child(map_tool_btn)
	talent_tool_btn=_field_tool("skills");actions.add_child(talent_tool_btn)
	menu_tool_btn=_field_tool("pause");actions.add_child(menu_tool_btn)
	if touch_enabled:
		var move_pad:=ThumbPad.new();field.add_child(move_pad);_pin(move_pad,0,1,0,1,24,-259,139,-136);move_pad.caption=_t("MOVE","เดิน");move_pad.pad_font=theme_font
		move_pad.changed.connect(func(axis:Vector2): touch_move=axis;touch_axes.emit(touch_move,touch_look));_touch_widgets.append(move_pad)
		var look_pad:=ThumbPad.new();field.add_child(look_pad);_pin(look_pad,1,1,1,1,-143,-263,-28,-141);look_pad.caption=_t("LOOK","มอง");look_pad.tint=GOLD;look_pad.pad_font=theme_font
		look_pad.changed.connect(func(axis:Vector2): touch_look=axis;touch_axes.emit(touch_move,touch_look));_touch_widgets.append(look_pad)
		var t:=HBoxContainer.new();field.add_child(t);_pin(t,1,1,1,1,-310,-117,-18,-69);t.alignment=BoxContainer.ALIGNMENT_END
		for pair in [[_t("Use","ใช้"),"interact"],[_t("Pulse","คลื่น"),"pulse"],[_t("Dash","พุ่ง"),"dash"],[_t("Jump","โดด"),"jump"]]:
			t.add_child(_btn(pair[0],pair[1]))
func _field_hint(b: Button, label: String, shortcut: String) -> void:
	b.accessibility_name=label
	b.tooltip_text=label if shortcut.is_empty() else label+"  ·  "+shortcut
func set_status(data: Dictionary) -> void:
	status.merge(data,true)
	if not field or not is_instance_valid(objective_text): return
	objective_text.text=str(status.get("objective",""))
	objective_text.get_parent().visible=not objective_text.text.is_empty()
	prompt_text.text=str(status.get("hint",""))
	var pad:=bool(status.get("pad_active",false))
	var ps:=String(status.get("pad_type","xbox"))=="ps"
	var scheme:="%s:%s" % [str(pad),str(ps)]
	if map_tool_btn.get_meta("scheme","")!=scheme:
		map_tool_btn.set_meta("scheme",scheme)
		_field_hint(map_tool_btn,_t("Field atlas","แผนที่ภาคสนาม"),("Share" if ps else "View") if pad else ("M" if not touch_enabled else ""))
		_field_hint(talent_tool_btn,_t("Talent paths","สายพรสวรรค์"),("Triangle" if ps else "Y") if pad else ("K" if not touch_enabled else ""))
		_field_hint(menu_tool_btn,_t("Pause","พัก"),("Options" if ps else "Start") if pad else ("Esc" if not touch_enabled else ""))
	var mh:=maxf(1.,float(status.get("max_hp",100)));var me:=maxf(1.,float(status.get("max_energy",100)))
	var hp:=int(status.get("hp",mh));var signal_charge:=int(status.get("energy",me))
	health.value=100.*float(status.get("hp",mh))/mh;focus.value=100.*float(status.get("energy",me))/me
	vital_text.text=_t("Health","พลังชีวิต")+"  %d" % hp
	signal_text.text=_t("Signal","พลังคลื่น")+"  %d" % signal_charge
	if active_screen in ["skills","legacy"]:
		var k:=str(status.get("skills",[]))+str(status.get("shards",0))+str(status.get("sp",0))
		if talent_key!=k:
			talent_key=k
			_refresh_talents.call_deferred()
	# The expensive map is only drawn on the fullscreen atlas, not every frame.
	if is_instance_valid(live_map):
		var redraw_key:="%s:%s:%s" % [str(status.get("position",Vector3.ZERO)).substr(0,70),str(snappedf(float(status.get("heading",0)),.02)),str(status.get("markers",[]))]
		if redraw_key!=_draw_key:
			_draw_key=redraw_key;live_map.data=status;live_map.queue_redraw()
func _field_record(p: Control) -> void:
	var report:=_plate(p);var v:=_stack(report,3)
	var hd:float=-rad_to_deg(float(status.get("heading",0)));var ix:=posmod(roundi(hd/45.),8)
	var heading:="%s %03d°" % [["N","NE","E","SE","S","SW","W","NW"][ix],posmod(roundi(hd),360)]
	var place:=str(status.get("region",""))
	if not place.is_empty(): v.add_child(_label(place+"  /  "+heading,16,GOLD,true))
	var role:=str(status.get("role",""))
	var kit:=str(status.get("equipped",""))
	if not role.is_empty() or not kit.is_empty(): v.add_child(_label("  /  ".join(PackedStringArray([role,kit])),16,PAPER,true))
	v.add_child(_label(_t("Level %d  ·  %d talent points","เลเวล %d  ·  แต้มพรสวรรค์ %d") % [int(status.get("level",1)),int(status.get("sp",0))],15,MIST,true))
func set_language(value: String) -> void:
	if lang==value: return
	lang=value
	if not stage: return
	_touch_widgets.clear()
	for child in field.get_children():
		field.remove_child(child)
		child.queue_free()
	_build_field();set_status({});show_screen(active_screen,modal_data)
func toast(message: String) -> void:
	if not toast_label: return
	toast_label.text=message;toast_time=3.8
func _process(dt: float) -> void:
	if toast_time>0.:
		toast_time-=dt
		if toast_time<=0.: toast_label.text=""
func is_modal() -> bool: return active_screen!="play"
func _add_button(p: Control, text: String, id: String, arg: String="", primary: bool=false) -> Button:
	var b:=_btn(text,id,arg,primary);p.add_child(b);return b
func _section(p: Control, eyebrow: String, head: String, detail: String="") -> void:
	p.add_child(_label(eyebrow,15,SEA));p.add_child(_label(head,38,PAPER,true))
	if not detail.is_empty(): p.add_child(_label(detail,18,MIST,true))
func show_screen(name: String, data: Dictionary={}) -> void:
	active_screen=name;modal_data=data
	if not overlay: return
	coop_note=null;invite_value=null;coop_host_button=null;coop_join_button=null;coop_copy_button=null;coop_leave_button=null;join_field=null
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	live_map=null;_draw_key=""
	field.visible=name=="play";overlay.visible=name!="play"
	if name in ["play","cinematic"]: return
	for pad in _touch_widgets:
		if is_instance_valid(pad): pad.reset()
	if name in ["title","coop"] and not bool(data.get("animated_title",false)) and ResourceLoader.exists("res://assets/bus-stop.svg"):
		var art:=TextureRect.new();art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;art.texture=load("res://assets/bus-stop.svg");art.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(art);art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if name=="title":
		_build_title(data)
		return
	if name=="choice" and data.has("mechanism"):
		var veil:=ColorRect.new()
		veil.color=Color("#080e1670")
		overlay.add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter=Control.MOUSE_FILTER_STOP
		var meter=preload("res://salvage_meter.gd").new()
		meter.data=data.mechanism
		meter.locale=lang
		meter.add_theme_font_override("font",_get_mechanism_font())
		overlay.add_child(meter)
		_pin(meter,.05,.06,.95,.94,0,0,0,0)
		meter.operated.connect(func(verb:String):action.emit("choice","sal:"+verb))
		return
	var dark:=ColorRect.new();dark.color=Color("#07141cb6") if name=="coop" else Color("#07141cdb")
	overlay.add_child(dark);dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paper:=PanelContainer.new();overlay.add_child(paper)
	paper.add_theme_stylebox_override("panel",_folio(BINDER,24))
	if name=="map": _pin(paper,.04,.045,.96,.955,0,0,0,0)
	elif name in ["skills","legacy","gear","shop","classes"]: _pin(paper,.08,.065,.92,.935,0,0,0,0)
	elif name=="coop": _pin(paper,.10,.08,.90,.92,0,0,0,0)
	else: _pin(paper,.17,.12,.83,.88,0,0,0,0)
	var scroll:=ScrollContainer.new();paper.add_child(scroll);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var v:=_stack(scroll,12);v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.size_flags_vertical=Control.SIZE_EXPAND_FILL
	match name:
		"coop":
			var radio_head:=_row(v)
			var radio_title:=_stack(radio_head,3);radio_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			radio_title.add_child(_label(_t("01  /  SHARED FREQUENCY","๐๑  /  คลื่นเดียวกัน"),13,SEA))
			radio_title.add_child(_label(_t("Field radio","วิทยุภาคสนาม"),34,PAPER,true))
			_add_button(radio_head,_t("Back","กลับ"),"title")
			v.add_child(_label(_t("Play with a friend. One of you hosts; the other joins with the code.","เล่นกับเพื่อน คนหนึ่งสร้างห้อง อีกคนใช้รหัสเข้าร่วม"),17,MIST,true))
			coop_host_button=_add_button(v,_t("Host a game","สร้างห้อง"),"coop_host","",true)
			var join_row:=_row(v,8)
			join_field=LineEdit.new();join_field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			join_field.custom_minimum_size.y=43;join_field.max_length=6
			join_field.placeholder_text=_t("Invite code","รหัสห้อง")
			join_field.accessibility_name=join_field.placeholder_text
			join_field.text=str(data.get("invite_code",""))
			join_field.add_theme_stylebox_override("normal",_box(INK,Color("#6c827e")))
			join_row.add_child(join_field)
			coop_join_button=_add_button(join_row,_t("Join","เข้าร่วม"),"coop_join")
			# Use the live LineEdit text, not the static action argument.
			for connection in coop_join_button.pressed.get_connections(): coop_join_button.pressed.disconnect(connection.callable)
			coop_join_button.pressed.connect(_join_by_code)
			join_field.text_submitted.connect(func(_code:String): _join_by_code())
			join_field.text_changed.connect(func(_code:String): _paint_coop())
			_coop_controls(v)
		"map":
			var row:=_row(v);_glyph(row,"map");var ttl:=_label(_t("Field atlas","แผนที่ภาคสนาม"),29);ttl.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(ttl)
			_add_button(row,_t("Return","กลับ"),"resume")
			live_map=FieldMap.new();live_map.font=theme_font;live_map.data=status;live_map.thai=lang=="th";v.add_child(live_map);live_map.custom_minimum_size.y=185;live_map.size_flags_vertical=Control.SIZE_EXPAND_FILL
			var controls:=_row(v)
			var legend:=_label(_t("  Signal site     You   ━ Road","  จุดรับคลื่น     คุณ   ━ ถนน"),15,MIST,true);legend.size_flags_horizontal=Control.SIZE_EXPAND_FILL;controls.add_child(legend)
			var minus:=_btn(" − ","_");for callable in minus.pressed.get_connections(): minus.pressed.disconnect(callable.callable)
			controls.add_child(minus);minus.pressed.connect(func(): live_map.zoom_by(.8))
			var plus:=_btn(" + ","_");for callable in plus.pressed.get_connections(): plus.pressed.disconnect(callable.callable)
			controls.add_child(plus);plus.pressed.connect(func(): live_map.zoom_by(1.25))
			var reset:=_btn(_t("Fit","พอดี"),"_");for callable in reset.pressed.get_connections(): reset.pressed.disconnect(callable.callable)
			controls.add_child(reset);reset.pressed.connect(func(): live_map.reset_view())
		"skills","legacy":
			var legacy:=name=="legacy"
			var sr:=_row(v);var st:=_label(_t("Legacy workshop","โรงเก็บเทปข้ามคืน") if legacy else _t("Talent paths","สายพรสวรรค์"),31,PAPER,true);st.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sr.add_child(st);_add_button(sr,_t("Return","กลับ"),"resume")
			v.add_child(_label((_t("BANKED FRAGMENTS","เศษเทปสะสม") if legacy else _t("AVAILABLE POINTS","แต้มที่ใช้ได้"))+"   %d"%int(status.get("shards" if legacy else "sp",0)),16,SEA))
			var grouped: Dictionary={}
			for skill in status.get("skills",[]):
				if not skill is Dictionary: continue
				var branch:=str(skill.get("branch",_t("Fieldcraft","ทักษะภาคสนาม")))
				if not grouped.has(branch): grouped[branch]=[]
				grouped[branch].append(skill)
			var tree:=GridContainer.new();v.add_child(tree)
			tree.columns=clampi(grouped.size(),1,3) if stage.size.x>=780. and not grouped.is_empty() else 1
			tree.add_theme_constant_override("h_separation",14);tree.add_theme_constant_override("v_separation",12)
			var names:Dictionary={}
			for item in status.get("skills",[]):
				if item is Dictionary: names[item.get("id","")]=item.get("title","")
			for branch in grouped:
				var route:=_stack(tree,5);route.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				var chapter:=_row(route,7);_glyph(chapter,str(branch),22)
				chapter.add_child(_label(str(({"Resonance":"สายเสียงสะท้อน","Wayfarer":"สายนักเดินทาง","Warden":"สายผู้พิทักษ์","Legacy":"สืบทอด"}.get(branch,branch)) if lang=="th" else branch).to_upper(),18,GOLD))
				var step:=0
				for s in grouped[branch]:
					if step>0 and not legacy:
						var connector:=_label("│",14,SEA);connector.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;route.add_child(connector)
					step+=1
					var pc:=_plate(route);var container:=_stack(pc,5)
					var copy:=_stack(container,2);copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
					copy.add_child(_label(str(s.get("title",s.get("id",""))),19,PAPER,true))
					copy.add_child(_label(str(s.get("description","")),15,MIST,true))
					var n:=int(s.get("level",0));var cap:=maxi(1,int(s.get("max_level",1)))
					var caption:="%d/%d"%[n,cap]
					if n<cap:
						caption+="   ·   "+(_t("Train: %d","ฝึก: %d")%int(s.get("cost",1)))
						if not bool(s.get("available",false)):
							var req:=str(s.get("prerequisite",""))
							if not req.is_empty(): copy.add_child(_label(_t("Requires: ","ต้องมี: ")+str(names.get(req,req)),14,GOLD,true))
					var buy:=_add_button(container,caption,"buy_skill",str(s.get("id","")));buy.disabled=n>=cap or not bool(s.get("available",false))
		"classes":
			_section(v,_t("FIELD ASSIGNMENT","หน้าที่ภาคสนาม"),str(data.get("title",_t("Choose a role","เลือกบทบาท"))))
			for item in data.get("items",[]):
				if item is not Dictionary: continue
				var folio:=_plate(v);var r:=_row(folio,12)
				var words:=_stack(r,2);words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				var tone:Color=Color.from_string(str(item.get("color",GOLD)),GOLD) if not (item.get("color",GOLD) is Color) else item.get("color",GOLD)
				words.add_child(_label(str(item.get("title","")),20,tone,true))
				words.add_child(_label(str(item.get("description","")),16,MIST,true))
				var id:=str(item.get("id",""));var active:=id==str(data.get("active",""))
				var b:=_add_button(r,_t("Selected","เลือกแล้ว") if active else _t("Select","เลือก"),"pick_class",id,not active);b.disabled=active
			_add_button(v,_t("Back","กลับ"),"title")

		"shop","gear":
			var shop := name=="shop"
			_section(v,_t("VILLAGE FIELD GEAR","อุปกรณ์ภาคสนาม"),_t("Mali’s shop","ร้านป้ามะลิ") if shop else _t("Equipment","อุปกรณ์"),str(data.get("line","")))
			if shop: v.add_child(_label(_t("Tape fragments: ","เศษเทป: ")+str(data.get("balance",0)),17,SEA))
			if shop and bool(data.get("talk",false)):
				_add_button(v,_t("Talk to Mali","คุยกับป้ามะลิ"),"talk")
			for item in data.get("items",[]):
				var row := _row(v)
				_glyph(row,str(item.id),34)
				var words := _stack(row,3)
				words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				words.add_child(_label(str(item.title),19,PAPER,true))
				words.add_child(_label(str(item.description),16,MIST,true))
				var id := String(item.id)
				var b := _add_button(row,(str(item.get("price",0))+"  ·  "+_t("Buy","ซื้อ")) if shop else _t("Equip","เลือกใช้"),"buy" if shop else "equip",id)
				b.disabled=bool(item.get("disabled",false)) if shop else (not bool(item.get("owned",false)) or id==str(data.get("active","")))
			_add_button(v,_t("Back to field","กลับสู่การสำรวจ"),"resume","",true)
		"pause":
			_section(v,_t("FIELD RADIO","วิทยุภาคสนาม"),_t("Signal on hold","พักสัญญาณ"))
			_add_button(v,_t("Return to expedition","กลับสู่การสำรวจ"),"resume","",true)
			_field_record(v)
			var opts:=GridContainer.new();opts.columns=2;v.add_child(opts)
			opts.add_theme_constant_override("h_separation",8);opts.add_theme_constant_override("v_separation",6)
			_add_button(opts,_t("Field atlas","แผนที่ภาคสนาม"),"map");_add_button(opts,_t("Talent paths","สายพรสวรรค์"),"skills")
			_add_button(opts,_t("Equipment","อุปกรณ์"),"gear");_add_button(opts,_t("Controls","วิธีเล่น"),"help")
			_add_button(opts,_t("Sound: off","เสียง: ปิด") if AudioServer.is_bus_mute(0) else _t("Sound: on","เสียง: เปิด"),"mute")
			_add_button(opts,_t("Sound captions","คำบรรยายเสียง"),"captions")
			_add_button(opts,"EN / TH","language","en" if lang=="th" else "th")
			for option in opts.get_children(): option.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			_coop_controls(v)
			_add_button(v,_t("Title screen","หน้าหลัก"),"quit_to_title")
		"help":
			_section(v,_t("RECORDER MANUAL","คู่มือเครื่องอัดเทป"),_t("Field controls","วิธีเล่น"))
			var rows:Array
			if bool(status.get("pad_active",false)):
				var ps:=String(status.get("pad_type","xbox"))=="ps"
				rows=[[_t("Left stick","สติ๊กซ้าย"),_t("Move","เดิน")],[_t("Right stick","สติ๊กขวา"),_t("Look around","มองรอบตัว")],[("Cross / Square" if ps else "A / X"),_t("Jump / interact","โดด / สำรวจ")],[("L1 / R2" if ps else "LB / RT"),_t("Dash / pulse","พุ่ง / ส่งคลื่น")],[("Share / Triangle / Options" if ps else "View / Y / Start"),_t("Map / talents / pause","แผนที่ / พรสวรรค์ / พัก")]]
			elif touch_enabled: rows=[[ _t("MOVE","เดิน"),_t("Drag the left side.","ลากฝั่งซ้ายของจอ")],[ _t("LOOK","มอง"),_t("Drag the right side.","ลากฝั่งขวาของจอ")],[ _t("USE / PULSE","ใช้ / คลื่น"),_t("Use the action buttons on the right.","แตะปุ่มการกระทำทางขวา")]]
			else: rows=[["W A S D",_t("Move through the district","เดินสำรวจ")],[_t("Mouse / ← →","เมาส์ / ← →"),_t("Look around","มองไปรอบ ๆ")],["E",_t("Interact and talk","สำรวจและพูดคุย")],["F / LMB",_t("Emit a pulse","ปล่อยคลื่น")],["SHIFT / SPACE",_t("Dash / jump","พุ่ง / กระโดด")],["M / K / ESC",_t("Map / talents / pause","แผนที่ / พรสวรรค์ / พัก")]]
			for info in rows:
				var r:=_row(v);var key:=_label(info[0],16,GOLD);key.custom_minimum_size.x=140;r.add_child(key);r.add_child(_label(info[1],18,PAPER,true))
			_add_button(v,_t("Back","กลับ"),str(data.get("back","resume")),"",true)
		"choice":
			_section(v,str(data.get("eyebrow",_t("FIELD RECORDING","บันทึกภาคสนาม"))),str(data.get("title",_t("A decision","การตัดสินใจ"))),str(data.get("description",data.get("body",""))))
			for option in data.get("options",data.get("choices",[])):
				if option is Dictionary:
					_add_button(v,str(option.get("title",option.get("id",""))),"choice",str(option.get("id","")))
					var hint:=str(option.get("description",""))
					if not hint.is_empty(): v.add_child(_label(hint,15,MIST,true))
		"death","ending":
			var ending:=name=="ending"
			_section(v,_t("END OF RECORDING","สิ้นสุดการบันทึก"),str(data.get("title",_t("The dawn answers","เสียงตอบจากรุ่งอรุณ") if ending else _t("The signal went dark","สัญญาณขาดหาย"))),str(data.get("description",data.get("body",""))))
			v.add_child(_label(_t("FIELD REPORT","รายงานภาคสนาม")+"   /   LV. %02d   ·   %02d:%02d   ·   +%d "%[int(status.get("level",1)),floori(int(data.get("seconds",0))/60.),int(data.get("seconds",0))%60,int(data.get("reward",0))]+_t("fragments","เศษเทป"),17,SEA))
			_add_button(v,_t("Legacy workshop","โรงเก็บเทปข้ามคืน"),"legacy");_add_button(v,_t("Start a new expedition","เริ่มการสำรวจครั้งใหม่"),"retry","",true);_add_button(v,_t("Title screen","หน้าหลัก"),"quit_to_title")
func _build_title(data: Dictionary) -> void:
	var compact:=stage.size.y<510. or stage.size.x<730.
	var m:=TitleMatte.new();m.compact=compact;overlay.add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var location:=_label(str(data.get("subtitle",_t("BAN THA KHIT  /  2004","บ้านท่าขีด  /  ๒๕๔๗"))).to_upper(),13,GOLD)
	overlay.add_child(location);_pin(location,.06,0,.92,0,2,compact_wrap(18,28,compact),0,compact_wrap(38,52,compact))
	var sc:=ScrollContainer.new();overlay.add_child(sc)
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var mobile_width:=.92 if stage.size.x<680. else .59
	if compact: _pin(sc,.055,.16,mobile_width,.97,0,0,0,0)
	else: _pin(sc,.06,.22,.50,.94,0,0,0,0)
	var v:=_stack(sc,4 if compact else 9);v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var title:=_label(_t("MONSOON","มรสุม"),compact_wrap(48,76,compact),PAPER,true)
	title.add_theme_color_override("font_outline_color",Color("#162728"));title.add_theme_constant_override("outline_size",3)
	v.add_child(title)
	var monsoon_row:=_row(v,10)
	_glyph(monsoon_row,"recorder",18)
	var monsoon:=_label(_t("Voices Across the Water","เสียงจากอีกฝั่ง"),compact_wrap(17,24,compact),GOLD);monsoon_row.add_child(monsoon)
	var sub:=_label(_t("A voice in the storm knows your name.","เสียงในพายุเรียกชื่อคุณ"),compact_wrap(16,20,compact),PAPER,true);v.add_child(sub)
	var gap:=Control.new();gap.custom_minimum_size.y=compact_wrap(3,9,compact);v.add_child(gap)
	var actions:=_stack(v,5 if compact else 7)
	var cta:=_add_button(actions,_t("Begin expedition","เริ่มออกสำรวจ"),"new","",true);cta.custom_minimum_size.x=compact_wrap(224,278,compact)
	for b:Button in [cta]:
		b.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	if bool(data.get("can_continue",data.get("has_save",false))):
		var keep:=_add_button(actions,_t("Continue expedition","เล่นต่อ"),"continue")
		keep.custom_minimum_size.x=cta.custom_minimum_size.x;keep.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;keep.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var quick:=GridContainer.new();v.add_child(quick)
	quick.columns=3 if stage.size.x<625. else 5
	quick.add_theme_constant_override("h_separation",6 if compact else 9);quick.add_theme_constant_override("v_separation",4)
	var role:=str(data.get("role",""))
	var role_btn:=_add_button(quick,_t("Role","บทบาท"),"classes")
	if not role.is_empty(): role_btn.tooltip_text=role
	_add_button(quick,_t("Co-op","เล่นกับเพื่อน"),"coop_menu")
	_add_button(quick,_t("Legacy","สืบทอด"),"legacy")
	_add_button(quick,_t("Controls","วิธีเล่น"),"help")
	_add_button(quick,"EN / TH","language","en" if lang=="th" else "th")
	for b:Button in quick.get_children():
		b.add_theme_font_size_override("font_size",14 if compact else 16)
		b.add_theme_stylebox_override("normal",_box(Color("#14282acf"),Color("#827451"),8))
		if compact and stage.size.x<570.: b.icon=null
	if not compact:
		var shot_id:=_label(_t("TAPE 01  /  THE LAST FERRY","เทป ๐๑  /  เรือเที่ยวสุดท้าย"),12,GOLD)
		shot_id.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		overlay.add_child(shot_id);_pin(shot_id,.50,1,.93,1,0,-52,0,-24)

func compact_wrap(small: int, normal: int, compact: bool) -> int:
	return small if compact else normal

func set_coop_status(data: Dictionary) -> void:
	coop_status=data.duplicate()
	_paint_coop()

func _join_by_code() -> void:
	if not is_instance_valid(join_field): return
	if is_instance_valid(coop_join_button) and coop_join_button.disabled: return
	var code:=join_field.text.strip_edges().to_upper()
	if not code.is_empty(): action.emit("coop_join",code)

func _coop_controls(parent: Control) -> void:
	coop_note=_label("",16,MIST,true);parent.add_child(coop_note)
	var actions:=_row(parent)
	invite_value=_label("",24,GOLD);invite_value.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_child(invite_value)
	coop_copy_button=_add_button(actions,_t("Copy invite","คัดลอกคำเชิญ"),"coop_copy")
	coop_leave_button=_add_button(actions,_t("Disconnect","ตัดการเชื่อมต่อ"),"coop_leave")
	_paint_coop()

func _paint_coop() -> void:
	var state_key:=str(coop_status.get("state","idle"))
	var raw_code:=str(coop_status.get("code",""))
	var connected:=state_key in ["hosting","connected"] or bool(coop_status.get("active",false))
	var busy:=state_key in ["starting","joining","connecting"]
	var code:=raw_code if connected else ""
	if is_instance_valid(coop_note):
		var message:=str(coop_status.get("message",""))
		if connected:
			var occupancy:=_t("Explorers  %d / %d","นักสำรวจ  %d / %d")%[int(coop_status.get("count",1)),int(coop_status.get("capacity",4))]
			message=occupancy if message.is_empty() else occupancy+"   ·   "+message
		coop_note.text=message
		coop_note.visible=not message.is_empty()
		if state_key=="error": coop_note.add_theme_color_override("font_color",EMBER)
		else: coop_note.add_theme_color_override("font_color",MIST)
	if is_instance_valid(invite_value): invite_value.text=code;invite_value.visible=not code.is_empty()
	if is_instance_valid(coop_copy_button): coop_copy_button.visible=not code.is_empty()
	if is_instance_valid(coop_leave_button): coop_leave_button.visible=connected or busy
	if is_instance_valid(coop_host_button): coop_host_button.disabled=busy or connected
	if is_instance_valid(coop_join_button): coop_join_button.disabled=busy or connected or not is_instance_valid(join_field) or join_field.text.strip_edges().is_empty()

func set_muted(value: bool) -> void:
	mute_on=value
	if active_screen=="pause": show_screen("pause",modal_data)


func focus_pad_menu() -> void:
	if not is_instance_valid(overlay) or not overlay.visible: return
	var focused:=get_viewport().gui_get_focus_owner()
	if focused!=null and overlay.is_ancestor_of(focused) and focused.is_visible_in_tree(): return
	var stack0: Array[Node]=[overlay]
	while not stack0.is_empty():
		var branch:Node=stack0.pop_front()
		if branch is Button and branch.is_visible_in_tree() and not branch.disabled:
			branch.grab_focus()
			return
		for child in branch.get_children(): stack0.append(child)

func _get_mechanism_font()->Font:
	var bilingual:=FontVariation.new()
	bilingual.base_font=ThemeDB.fallback_font
	bilingual.fallbacks=[preload("res://assets/NotoSansThai-Regular.ttf")]
	return bilingual
