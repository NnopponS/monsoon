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
var region_text: Label
var objective_text: Label
var prompt_text: Label
var vital_text: Label
var level_text: Label
var compass_text: Label
var health: ProgressBar
var focus: ProgressBar
var reticle: Control
var mini
var live_map
var toast_time := 0.
var touch_enabled := false
var _draw_key := ""
var mute_on := false
var _touch_widgets: Array[Control] = []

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
		var ids:Dictionary={}
		for m in marks:
			if m is Dictionary: ids[m.get("id","")]=_xz(m.get("position",Vector3.ZERO))
		# Draw the actual vertical irrigation cuts and travel network, in world metres.
		for canal in [[-46.,7.],[147.,10.]]:
			var a:=_plot(Vector2(canal[0],-200.),cen,sc);var b:=_plot(Vector2(canal[0],200.),cen,sc)
			draw_line(a,b,Color("#345654"),maxf(1.,sc*(canal[1]+1.8)),true);draw_line(a,b,Color("#397c80"),maxf(1.,sc*canal[1]),true)
		var roads:Array=data.get("roads",[])
		if roads.is_empty():
			roads=[]
			for link in [["hub","market"],["hub","school"],["hub","tower"],["hub","pump"],["market","finale"],["school","finale"],["hub","finale"],["market","pump"],["pump","tower"],["tower","school"]]:
				if ids.has(link[0]) and ids.has(link[1]): roads.append([ids[link[0]],ids[link[1]],7.])
		for rd in roads:
			if rd is Array and rd.size()>=3:
				var a:=_plot(_xz(rd[0]),cen,sc);var b:=_plot(_xz(rd[1]),cen,sc)
				draw_line(a,b,Color("#555b49"),maxf(1.,sc*float(rd[2])),true)
				if not small: draw_dashed_line(a,b,Color("#c6b58a"),1.,maxf(sc*3.,3.),true,true)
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
func _build_field() -> void:
	var top:=_plate(field);_pin(top,0,0,.41,0,18,16,-12,0)
	var topv:=_stack(top,1);region_text=_label("",15,GOLD);topv.add_child(region_text);objective_text=_label("",19,PAPER,true);topv.add_child(objective_text)
	compass_text=_label("",16,MIST);field.add_child(compass_text);_pin(compass_text,.41,0,.62,0,0,20,0,45)
	compass_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;compass_text.add_theme_constant_override("outline_size",5)
	var map_stack:=VBoxContainer.new();field.add_child(map_stack);_pin(map_stack,1,0,1,0,-169,16,-18,0)
	mini=FieldMap.new();mini.small=true;mini.font=theme_font;mini.custom_minimum_size=Vector2(0,102);map_stack.add_child(mini)
	var mbtn:=_btn(_t("Atlas  ·  M","แผนที่  ·  M"),"map");map_stack.add_child(mbtn)
	var panel:=_plate(field);_pin(panel,0,1,.29,1,18,-119,-5,-17)
	var c:=_stack(panel,3);level_text=_label("",14,SEA);c.add_child(level_text);vital_text=_label("",15,PAPER);c.add_child(vital_text);health=_meter(EMBER);c.add_child(health);focus=_meter(SEA);c.add_child(focus)
	var cs:=ColorRect.new();cs.color=PAPER;field.add_child(cs);_pin(cs,.5,.5,.5,.5,-2,-2,2,2);cs.mouse_filter=Control.MOUSE_FILTER_IGNORE;reticle=cs
	prompt_text=_label("",18,PAPER,true);field.add_child(prompt_text);_pin(prompt_text,.24,.61,.76,.61,0,0,0,67);prompt_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;prompt_text.add_theme_constant_override("outline_size",6);prompt_text.add_theme_color_override("font_outline_color",INK)
	var actions:=HBoxContainer.new();field.add_child(actions);_pin(actions,1,1,1,1,-226,-62,-18,-16);actions.alignment=BoxContainer.ALIGNMENT_END
	actions.add_child(_btn(_t("Talents  K","พรสวรรค์  K"),"skills"));actions.add_child(_btn(_t("Menu","เมนู"),"pause"))
	if touch_enabled:
		var move_pad:=ThumbPad.new();field.add_child(move_pad);_pin(move_pad,0,1,0,1,24,-259,139,-136);move_pad.caption=_t("MOVE","เดิน");move_pad.pad_font=theme_font
		move_pad.changed.connect(func(axis:Vector2): touch_move=axis;touch_axes.emit(touch_move,touch_look));_touch_widgets.append(move_pad)
		var look_pad:=ThumbPad.new();field.add_child(look_pad);_pin(look_pad,1,1,1,1,-143,-263,-28,-141);look_pad.caption=_t("LOOK","มอง");look_pad.tint=GOLD;look_pad.pad_font=theme_font
		look_pad.changed.connect(func(axis:Vector2): touch_look=axis;touch_axes.emit(touch_move,touch_look));_touch_widgets.append(look_pad)
		var t:=HBoxContainer.new();field.add_child(t);_pin(t,1,1,1,1,-310,-117,-18,-69);t.alignment=BoxContainer.ALIGNMENT_END
		for pair in [[_t("Use","ใช้"),"interact"],[_t("Pulse","คลื่น"),"pulse"],[_t("Dash","พุ่ง"),"dash"],[_t("Jump","โดด"),"jump"]]:
			t.add_child(_btn(pair[0],pair[1]))
func set_status(data: Dictionary) -> void:
	status.merge(data,true)
	if not field or not is_instance_valid(region_text): return
	var hd:float=-rad_to_deg(float(status.get("heading",0)));var ix:=posmod(roundi(hd/45.),8)
	compass_text.text="%s   ·   %03d°" % [["N","NE","E","SE","S","SW","W","NW"][ix],posmod(roundi(hd),360)]
	region_text.text=str(status.get("region","Khlong Sai")).to_upper()
	objective_text.text=str(status.get("objective",""))
	prompt_text.text=str(status.get("hint",""))
	var mh:=maxf(1.,float(status.get("max_hp",100)));var me:=maxf(1.,float(status.get("max_energy",100)))
	health.value=100.*float(status.get("hp",mh))/mh;focus.value=100.*float(status.get("energy",me))/me
	vital_text.text=_t("Vitality","พลังชีวิต")+"  %d/%d    ·    "%[int(status.get("hp",mh)),int(mh)]+_t("Focus","สมาธิ")+"  %d"%int(status.get("energy",me))
	level_text.text=_t("LEVEL","เลเวล")+"  %02d   /   "%int(status.get("level",1))+_t("TALENT POINTS","แต้มพรสวรรค์")+"  %d"%int(status.get("sp",0))
	if active_screen in ["skills","legacy"]:
		var k:=str(status.get("skills",[]))+str(status.get("shards",0))+str(status.get("sp",0))
		if talent_key!=k:
			talent_key=k
			_refresh_talents.call_deferred()
	var redraw_key:="%s:%s:%s" % [str(status.get("position",Vector3.ZERO)).substr(0,70),str(snappedf(float(status.get("heading",0)),.02)),str(status.get("markers",[]))]
	if redraw_key!=_draw_key:
		_draw_key=redraw_key;mini.data=status;mini.queue_redraw()
		if is_instance_valid(live_map): live_map.data=status;live_map.queue_redraw()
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
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	live_map=null
	field.visible=name=="play";overlay.visible=name!="play"
	if name in ["play","cinematic"]: return
	for pad in _touch_widgets:
		if is_instance_valid(pad): pad.reset()
	if name=="title" and ResourceLoader.exists("res://assets/bus-stop.svg"):
		var art:=TextureRect.new();art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;art.texture=load("res://assets/bus-stop.svg");art.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(art);art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dark:=ColorRect.new();dark.color=Color("#07141cdb") if name!="title" else Color("#091a2447")
	overlay.add_child(dark);dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paper:=PanelContainer.new();overlay.add_child(paper)
	paper.add_theme_stylebox_override("panel",_folio(BINDER,24))
	if name=="map": _pin(paper,.04,.045,.96,.955,0,0,0,0)
	elif name in ["skills","legacy","gear","shop"]: _pin(paper,.08,.065,.92,.935,0,0,0,0)
	elif name=="title": _pin(paper,.06,.09,.54,.91,0,0,0,0)
	else: _pin(paper,.17,.12,.83,.88,0,0,0,0)
	var scroll:=ScrollContainer.new();paper.add_child(scroll);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var v:=_stack(scroll,12);v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.size_flags_vertical=Control.SIZE_EXPAND_FILL
	match name:
		"title":
			v.add_child(_label(_t("MONSOON FIELD RECORDINGS   /   01","บันทึกภาคสนามฤดูมรสุม   /   01"),15,SEA))
			v.add_child(_label(_t("The Last Night","คืนสุดท้าย"),50,PAPER,true))
			v.add_child(_label(_t("M O N S O O N","ม ร สุ ม"),23,GOLD))
			v.add_child(_label(_t("You came home with a tape recorder. Tonight, the missing answer back.","คุณกลับบ้านพร้อมเครื่องอัดเทป คืนนี้คนที่หายไปจะส่งเสียงตอบ"),21,MIST,true))
			var spacer:=Control.new();spacer.custom_minimum_size.y=5;v.add_child(spacer)
			_add_button(v,_t("Begin expedition","เริ่มออกสำรวจ"),"new","",true)
			if bool(data.get("can_continue",data.get("has_save",false))): _add_button(v,_t("Continue expedition","เล่นต่อ"),"continue")
			_add_button(v,_t("Legacy workshop","โรงเก็บเทปข้ามคืน"),"legacy")
			var options:=_row(v);_add_button(options,_t("Field controls","วิธีเล่น"),"help");_add_button(options,"EN / TH","language","en" if lang=="th" else "th")
			var leaf:=TextureRect.new();leaf.texture=TAPE_PLATE;leaf.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;leaf.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			leaf.custom_minimum_size.y=68;leaf.size_flags_vertical=Control.SIZE_EXPAND_FILL;leaf.mouse_filter=Control.MOUSE_FILTER_IGNORE;v.add_child(leaf)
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
		"shop","gear":
			var shop := name=="shop"
			_section(v,_t("VILLAGE FIELD GEAR","อุปกรณ์ภาคสนาม"),_t("Mali’s shop","ร้านป้ามะลิ") if shop else _t("Equipment","อุปกรณ์"),str(data.get("line","")))
			if shop: v.add_child(_label(_t("Tape fragments: ","เศษเทป: ")+str(data.get("balance",0)),17,SEA))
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
			_add_button(v,_t("Return to expedition","กลับสู่การสำรวจ"),"resume","",true);_add_button(v,_t("Field atlas","แผนที่ภาคสนาม"),"map");_add_button(v,_t("Talent paths","สายพรสวรรค์"),"skills")
			var opts:=_row(v);_add_button(opts,_t("Controls","วิธีเล่น"),"help");_add_button(opts,_t("Sound: off","เสียง: ปิด") if AudioServer.is_bus_mute(0) else _t("Sound: on","เสียง: เปิด"),"mute");_add_button(opts,"EN / TH","language","en" if lang=="th" else "th")
			_add_button(v,_t("Equipment","อุปกรณ์"),"gear")
			_add_button(v,_t("Sound captions","คำบรรยายเสียง: เปิด/ปิด"),"captions")
			_add_button(v,_t("Title screen","หน้าหลัก"),"quit_to_title")
		"help":
			_section(v,_t("RECORDER MANUAL","คู่มือเครื่องอัดเทป"),_t("Field controls","วิธีเล่น"))
			var rows:Array
			if touch_enabled: rows=[[ _t("MOVE","เดิน"),_t("Drag the left side.","ลากฝั่งซ้ายของจอ")],[ _t("LOOK","มอง"),_t("Drag the right side.","ลากฝั่งขวาของจอ")],[ _t("USE / PULSE","ใช้ / คลื่น"),_t("Use the action buttons on the right.","แตะปุ่มการกระทำทางขวา")]]
			else: rows=[["W A S D",_t("Move through the district","เดินสำรวจ")],[_t("Mouse / ← →","เมาส์ / ← →"),_t("Look around","มองไปรอบ ๆ")],["E",_t("Interact and talk","สำรวจและพูดคุย")],["F / LMB",_t("Emit a pulse","ปล่อยคลื่น")],["SHIFT / SPACE",_t("Dash / jump","พุ่ง / กระโดด")],["M / K / ESC",_t("Map / talents / pause","แผนที่ / พรสวรรค์ / พัก")]]
			for info in rows:
				var r:=_row(v);var key:=_label(info[0],16,GOLD);key.custom_minimum_size.x=140;r.add_child(key);r.add_child(_label(info[1],18,PAPER,true))
			_add_button(v,_t("Back","กลับ"),str(data.get("back","resume")),"",true)
		"choice":
			_section(v,str(data.get("eyebrow",_t("FIELD RECORDING","บันทึกภาคสนาม"))),str(data.get("title",_t("A decision","การตัดสินใจ"))),str(data.get("description",data.get("body",""))))
			for option in data.get("options",data.get("choices",[])):
				if option is Dictionary: _add_button(v,str(option.get("title",option.get("id",""))),"choice",str(option.get("id","")))
		"death","ending":
			var ending:=name=="ending"
			_section(v,_t("END OF RECORDING","สิ้นสุดการบันทึก"),str(data.get("title",_t("The dawn answers","เสียงตอบจากรุ่งอรุณ") if ending else _t("The signal went dark","สัญญาณขาดหาย"))),str(data.get("description",data.get("body",""))))
			v.add_child(_label(_t("FIELD REPORT","รายงานภาคสนาม")+"   /   LV. %02d   ·   %02d:%02d   ·   +%d "%[int(status.get("level",1)),floori(int(data.get("seconds",0))/60.),int(data.get("seconds",0))%60,int(data.get("reward",0))]+_t("fragments","เศษเทป"),17,SEA))
			_add_button(v,_t("Legacy workshop","โรงเก็บเทปข้ามคืน"),"legacy");_add_button(v,_t("Start a new expedition","เริ่มการสำรวจครั้งใหม่"),"retry","",true);_add_button(v,_t("Title screen","หน้าหลัก"),"quit_to_title")
func set_muted(value: bool) -> void:
	mute_on=value
	if active_screen=="pause": show_screen("pause",modal_data)
