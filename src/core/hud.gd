extends CanvasLayer
## The field radio, travel journal and topographic map belong to the player.
signal action(id: String, argument: String)
signal touch_axes(move: Vector2, look: Vector2)
signal ui_tone(kind: String)
var theme_font: Font
var talent_key := ""
var selected_talent := ""
var speaker_layout_key:=false
var speaker_compact_key:=false
var speaker_short_key:=false
var speaker_counter_rail_key:=false
var subtitle_reveal_key:=""
var offer_reveal_key:=""
var talent_reveal_key:=""
var selected_offer := {"shop":"heal","gear":""}
var pier_title_font:Font
var motion_override:=-1
const INTERFACE_PREFS:="user://monsoon-interface.cfg"
var cell_meter_text:Label
var field_request:Control
var field_vitals:VBoxContainer
var field_actions:HBoxContainer
var field_route_line:Control
var field_use:Button
var field_refit:Button
var field_touch_move:Control
var field_touch_look:Control
var field_touch_actions:HBoxContainer
var objective_t:=0.
var inflict_t:=0.
var spend_t:=0.
var last_objective:=""
var last_hp:=-1.
var last_energy:=-1.
var field_rune_icons:Dictionary={}
const FIELD_SIGHT:=preload("res://src/systems/field_sight.gd")
const PARTY_BOTS:=preload("res://src/systems/party_bots.gd")
const FIELD_LIVE_COL:=Color("#dfebe4")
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
const PIER_PRINT := preload("res://src/world/thai_pier_stamp.gd")
const OFFER_ART := preload("res://src/world/market_offer_stamp.gd")
const PIER_TITLE_FONT := preload("res://assets/fonts/NotoSerifThai-Bold.ttf")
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
var title_default: Button
var stage: Control
var field: Control
var overlay: Control
var case_meter: Control
var case_key := ""
var pause_help_paper: PanelContainer
var pause_options: GridContainer
var toast_label: Label
var objective_text: Label
var prompt_text: Label
var vital_text: Label
var signal_text: Label
var stamina_text: Label
var oxygen_text: Label
var map_tool_btn: Button
var talent_tool_btn: Button
var menu_tool_btn: Button
var health: ProgressBar
var focus: ProgressBar
var stamina_meter: ProgressBar
var oxygen_meter: ProgressBar
var party_strip: HBoxContainer
var party_frames: Dictionary = {}
var reticle: Control
var live_map
var atlas_sheet:Control
var guide_led:Button
var guide_readout:Label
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
	func _notification(what:int)->void:
		# A cutscene can hide the field while a thumb is still down. Phones can
		# also suspend the game without sending the matching finger-up event.
		if what==NOTIFICATION_APPLICATION_FOCUS_OUT or (what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
			if touch_index!=-1 or not axis.is_zero_approx(): reset()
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
	b.add_theme_color_override("font_hover_color",PAPER)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("#b2aea0"))
	_ticket_button(b,"ticket",primary)
	if not primary and id in ["map","pause","help","skills","legacy"]:
		var icon_key:=str({"skills":"Resonance","legacy":"Legacy"}.get(id,id))
		b.icon=UI_ICONS[icon_key];b.add_theme_constant_override("icon_max_width",18)
		b.add_theme_color_override("icon_hover_color",GOLD);b.add_theme_color_override("icon_pressed_color",Color("#30423c"))
	b.pressed.connect(_dispatch_button.bind(id,arg))
	b.mouse_entered.connect(func(): ui_tone.emit("hover"))
	b.focus_entered.connect(func(): ui_tone.emit("hover"))
	b.pressed.connect(func(): ui_tone.emit("confirm"))
	return b

func _dispatch_button(id: String, arg: String) -> void:
	if id=="inspect_talent" or id=="inspect_goods":
		if id=="inspect_talent":selected_talent=arg
		else:selected_offer[active_screen]=arg
		show_screen(active_screen,modal_data)
		for n in overlay.find_children("*","Button",true,false):
			if n.get_meta("playtest_action","")==id and n.get_meta("playtest_arg","")==arg:n.grab_focus();break
	elif id=="motion_ui":
		motion_override=0 if _motion_soft() else 1
		var pref:=ConfigFile.new();pref.set_value("access","reduce_motion",motion_override);pref.save(INTERFACE_PREFS)
		show_screen(active_screen,modal_data)
		focus_pad_menu()
	elif id in ["review_new_run","keep_checkpoint"]:
		var next:=modal_data.duplicate()
		next["review_new_run"]=id=="review_new_run"
		show_screen("title",next)
		# Transfer focus to the safe action; a second Enter/A must never overwrite.
		focus_pad_menu()
	else: action.emit(id,arg)

func _input(event: InputEvent) -> void:
	if active_screen!="title" or not bool(modal_data.get("review_new_run",false)): return
	var cancel: bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE
	cancel=cancel or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B)
	if cancel:
		_dispatch_button("keep_checkpoint","")
		get_viewport().set_input_as_handled()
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
	var b:=ProgressBar.new();b.show_percentage=false;b.custom_minimum_size=Vector2(0,4)
	var trough:=StyleBoxFlat.new();trough.bg_color=Color("#0d1f23dd");trough.border_color=Color("#c6d2cd66")
	trough.set_border_width_all(1);trough.set_corner_radius_all(2)
	var live:=StyleBoxFlat.new();live.bg_color=col;live.set_corner_radius_all(2)
	b.add_theme_stylebox_override("background",trough)
	b.add_theme_stylebox_override("fill",live)
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE;return b
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	var pref:=ConfigFile.new()
	if pref.load(INTERFACE_PREFS)==OK:motion_override=clampi(int(pref.get_value("access","reduce_motion",-1)),-1,1)
	var brass_type:=FontVariation.new();brass_type.base_font=PIER_TITLE_FONT;brass_type.fallbacks=[ThemeDB.fallback_font]
	pier_title_font=brass_type
	var thai_path:="res://assets/NotoSansThai-Regular.ttf"
	if not ResourceLoader.exists(thai_path) and ResourceLoader.exists("res://assets/fonts/NotoSansThai-Regular.ttf"): thai_path="res://assets/fonts/NotoSansThai-Regular.ttf"
	if ResourceLoader.exists(thai_path):
		var local_font: Font=load(thai_path)
		var composite:=FontVariation.new();composite.base_font=ThemeDB.fallback_font;composite.fallbacks=[local_font];theme_font=composite
	stage=Control.new();add_child(stage);stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if theme_font:
		var topo:=Theme.new();topo.default_font=theme_font;stage.theme=topo
	stage.resized.connect(_resize_speaker_overlay)
	stage.resized.connect(_layout_field)
	stage.resized.connect(_layout_pause_help)
	field=Control.new();stage.add_child(field);field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);field.mouse_filter=Control.MOUSE_FILTER_IGNORE
	touch_enabled=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_build_field()
	overlay=Control.new();stage.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	toast_label=_label("",19,GOLD,true);stage.add_child(toast_label);_pin(toast_label,.23,.18,.77,.18,0,0,0,64);toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_constant_override("outline_size",6);toast_label.add_theme_color_override("font_outline_color",INK)
	show_screen(active_screen,modal_data)
func _field_disc(ink:Color,rim:Color)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=ink
	style.border_color=rim
	style.set_border_width_all(1)
	style.set_corner_radius_all(24)
	style.content_margin_left=8.;style.content_margin_right=8.;style.content_margin_top=7.;style.content_margin_bottom=7.
	return style

func _field_rune(id:String)->Texture2D:
	if field_rune_icons.has(id):return field_rune_icons[id]
	var contours:Dictionary={
		"guide_toggle":"M12 3 18 19l-6-3-6 3z M12 20v2",
		"map":"M2.6 5.7l6.1-2.6 6.6 2.5 6.2-2.4v15l-6.2 2.5-6.6-2.5-6.1 2.5z M8.7 3.8v14.4m6.6-12v14",
		"skills":"M12 4v4m0 8v4M4 8l4 2m8 4 4 2M4 16l4-2m8-4 4-2m-8 0 4 4-4 4-4-4zm0 3v2",
		"pause":"M9 5v14m6-14v14",
		"gear_wheel_toggle":"M4 8h16v11H4zm4 0V6h8v2m-5 4v3m2-3v3",
		"interact":"M12 4v16m-8-8h16m-3.5-4.5 1 1m-11 7 1 1",
		"pulse":"M2 12h4l3-5 4 11 3-6h6",
		"dash":"M5 6l6 6-6 6m7-12 6 6-6 6",
		"jump":"M12 19V5m-5 5 5-5 5 5M6 21h12",
		"refit_cell":"M7 6h11v13H7z M10 4h5m-3 5v6m-2-3h4"
	}
	if not contours.has(id):return UI_ICONS.get(id)
	var canvas:=Image.new()
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 24 24'><path d='%s' fill='none' stroke='#e2ece3' stroke-width='1.6' stroke-linecap='round' stroke-linejoin='round'/></svg>"%contours[id]
	if canvas.load_svg_from_string(svg)!=OK:return null
	var icon:=ImageTexture.create_from_image(canvas);field_rune_icons[id]=icon;return icon

func _field_tool(id: String) -> Button:
	var b:=_btn("",id)
	b.custom_minimum_size=Vector2(46,46)
	b.icon=_field_rune(id)
	b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width",22)
	var normal:=_field_disc(Color("#0d202481") if touch_enabled else Color.TRANSPARENT,Color("#b2c7bf77") if touch_enabled else Color.TRANSPARENT)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",_field_disc(Color("#183234c7"),Color("#b9d5c9")))
	b.add_theme_stylebox_override("pressed",_field_disc(Color("#244c48d9"),Color("#9ae2d6")))
	b.add_theme_stylebox_override("hover_pressed",_field_disc(Color("#244c48d9"),Color("#a5f1e4")))
	b.add_theme_stylebox_override("focus",_field_disc(Color.TRANSPARENT,Color("#e2e8d6")))
	for state in ["normal","hover","pressed","hover_pressed","focus"]:b.add_theme_color_override("icon_"+state+"_color",FIELD_LIVE_COL)
	return b

func _reading(p: Control, tint: Color) -> Array:
	var row:=_row(p,8)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var label:=_label("",15,FIELD_LIVE_COL);label.custom_minimum_size.x=95
	_subtitle_halo(label,4)
	row.add_child(label)
	var meter:=_meter(tint);meter.custom_minimum_size.x=65
	meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(meter)
	return [label,meter]

func _party_frame(parent:Control, character:String) -> Dictionary:
	var profile:=PARTY_BOTS.character_profile(character)
	var tone:=Color.from_string(str(profile.get("color","#92e0cd")),SEA)
	var frame:=PanelContainer.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size=Vector2(52,43)
	frame.add_theme_stylebox_override("panel",_box(Color("#0d2024a8"),Color(tone.r,tone.g,tone.b,.48),5))
	parent.add_child(frame)
	var stack:=VBoxContainer.new()
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation",1)
	frame.add_child(stack)
	var title:=_label(str(profile.get("name",character.capitalize())),11,PAPER)
	_subtitle_halo(title,3)
	stack.add_child(title)
	var meter:=_meter(tone)
	meter.custom_minimum_size.y=3
	meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	stack.add_child(meter)
	var state:=_label("",9,MIST)
	_subtitle_halo(state,3)
	stack.add_child(state)
	return {"frame":frame,"title":title,"meter":meter,"state":state}

func _build_party_strip() -> void:
	party_frames.clear()
	party_strip=_row(field,4)
	party_strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for character in PARTY_BOTS.CHARACTER_IDS:
		party_frames[character]=_party_frame(party_strip,String(character))

func _update_party_frames(rows:Variant) -> void:
	if not is_instance_valid(party_strip): return
	var by_character:Dictionary={}
	if rows is Array:
		for raw in Array(rows):
			if raw is Dictionary:
				var row:Dictionary=raw
				var character:=PARTY_BOTS.normalize_character(row.get("character",""))
				if not character.is_empty(): by_character[character]=row
	for character in PARTY_BOTS.CHARACTER_IDS:
		if not party_frames.has(character): continue
		var refs:Dictionary=party_frames[character]
		var frame:PanelContainer=refs.frame
		var title:Label=refs.title
		var meter:ProgressBar=refs.meter
		var state:Label=refs.state
		var profile:=PARTY_BOTS.character_profile(character)
		var row:Dictionary=by_character.get(character,{})
		if row.is_empty():
			title.text=str(profile.get("name",String(character).capitalize()))
			state.text="--"
			meter.value=0.0
			frame.modulate=Color(1,1,1,.34)
			continue
		var max_hp:=maxf(1.0,float(row.get("max_hp",100.0)))
		var hp:=clampf(float(row.get("hp",max_hp)),0.0,max_hp)
		var downed:=bool(row.get("downed",false)) or hp<=0.0
		var active:=bool(row.get("active",false)) and not downed
		var owner_text:=_t("BOT","บอต")
		if bool(row.get("local",false)): owner_text=_t("YOU","คุณ")
		elif bool(row.get("human",false)): owner_text=str(row.get("seat","")).to_upper()
		var condition:=_t("DOWN","ล้ม") if downed else (_t("ACTIVE","พร้อม") if active else _t("OUT","หมดสติ"))
		title.text=str(profile.get("name",String(character).capitalize()))+" "+str(int(round(hp)))
		state.text=owner_text+"·"+condition
		meter.value=100.0*hp/max_hp
		frame.modulate=Color(1,1,1,.48 if downed else (1.0 if active else .68))
		frame.accessibility_name=title.text+" "+state.text

func _field_label(value:String,pt:int,tone:Color,scope:Control)->Label:
	var l:=_label(value,pt,tone,true)
	_subtitle_halo(l,5)
	scope.add_child(l)
	return l

func _build_field() -> void:
	field_request=_row(field,6);field_request.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# One mark, one current instruction; no framed mission cards.
	var needle:=_field_label("›",23,Color("#9fd8cc"),field_request)
	needle.custom_minimum_size.x=14
	objective_text=_field_label("",20,FIELD_LIVE_COL,field_request)
	objective_text.accessibility_name=_t("Current objective","เป้าหมายปัจจุบัน")
	objective_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field_vitals=_stack(field,2);field_vitals.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var hp_line:=_reading(field_vitals,Color("#e0a18e"));vital_text=hp_line[0];health=hp_line[1]
	var sg_line:=_reading(field_vitals,Color("#9bdace"));signal_text=sg_line[0];focus=sg_line[1]
	var st_line:=_reading(field_vitals,Color("#d7c86e"));stamina_text=st_line[0];stamina_meter=st_line[1]
	var ox_line:=_reading(field_vitals,Color("#78aee8"));oxygen_text=ox_line[0];oxygen_meter=ox_line[1]
	stamina_text.get_parent().visible=false;oxygen_text.get_parent().visible=false
	cell_meter_text=_field_label("",13,Color("#b5dfd2"),field_vitals);cell_meter_text.visible=false
	_build_party_strip()
	reticle=FIELD_SIGHT.new();field.add_child(reticle)
	_pin(reticle,.5,.5,.5,.5,-15,-9,15,9)
	prompt_text=_field_label("",19,FIELD_LIVE_COL,field)
	prompt_text.name="FocusedAction";prompt_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt_text.accessibility_live=AccessibilityServer.LIVE_POLITE
	field_actions=_row(field,3);field_actions.mouse_filter=Control.MOUSE_FILTER_IGNORE
	field_actions.alignment=BoxContainer.ALIGNMENT_END
	guide_led=_field_tool("guide_toggle");guide_led.toggle_mode=true;field_actions.add_child(guide_led)
	map_tool_btn=_field_tool("map");field_actions.add_child(map_tool_btn)
	talent_tool_btn=_field_tool("skills");field_actions.add_child(talent_tool_btn)
	menu_tool_btn=_field_tool("pause");field_actions.add_child(menu_tool_btn)
	field_route_line=Control.new();field.add_child(field_route_line)
	field_route_line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	guide_readout=_field_label("",16,Color("#a8ded4"),field_route_line)
	guide_readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	guide_readout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_route_line.hide()
	field_touch_move=null;field_touch_look=null;field_touch_actions=null;field_use=null;field_refit=null
	if touch_enabled:
		var kit:=_field_tool("gear_wheel_toggle");field_actions.add_child(kit)
		_field_hint(kit,_t("Equipment wheel","วงล้ออุปกรณ์"),"")
		for wire in kit.pressed.get_connections():kit.pressed.disconnect(wire.callable)
		kit.button_down.connect(func():action.emit("gear_hold_start","touch"))
		kit.button_up.connect(func():action.emit("gear_hold_end","touch"))
		var move:=ThumbPad.new();field.add_child(move);field_touch_move=move
		move.accessibility_name=_t("Move","เดิน");move.pad_font=theme_font
		move.changed.connect(func(axis:Vector2):touch_move=axis;touch_axes.emit(touch_move,touch_look));_touch_widgets.append(move)
		var look:=ThumbPad.new();field.add_child(look);field_touch_look=look
		look.accessibility_name=_t("Look around","มองรอบตัว");look.pad_font=theme_font
		look.tint=Color("#d6e4dc")
		look.changed.connect(func(axis:Vector2):touch_look=axis;touch_axes.emit(touch_move,touch_look));_touch_widgets.append(look)
		field_touch_actions=_row(field,3);field_touch_actions.alignment=BoxContainer.ALIGNMENT_END
		field_touch_actions.mouse_filter=Control.MOUSE_FILTER_IGNORE
		for item in [[_t("Interact","สำรวจ"),"interact"],[_t("Pulse","คลื่น"),"pulse"],[_t("Dash","พุ่ง"),"dash"],[_t("Jump","โดด"),"jump"]]:
			var btn:=_field_tool(item[1]);field_touch_actions.add_child(btn);_field_hint(btn,item[0],"")
			if item[1]=="interact":field_use=btn;field_use.hide()
		field_refit=_field_tool("refit_cell");field.add_child(field_refit)
		_field_hint(field_refit,_t("Fit a spare dry cell (uses one)","เปลี่ยนถ่านสำรอง (ใช้ 1 ก้อน)"),"")
	_layout_field()
	_field_visibility()

func _layout_field()->void:
	if not is_instance_valid(field_request):return
	var narrow:=stage.size.x<720. or stage.size.x/maxf(1.,stage.size.y)<1.26
	_pin(field_request,0.,0.,.86 if narrow else .50,0.,18,16,-16,59)
	_pin(field_route_line,0.10 if narrow else .53,0.,1.,0.,4,72 if narrow else 18,-20,119 if narrow else 61)
	_pin(prompt_text,.07 if narrow else .21,.59,.93 if narrow else .79,.59,0.,0.,0.,54.)
	if touch_enabled and is_instance_valid(field_touch_actions):
		# Quick actions stay out of the thumb region; the gameplay cluster and
		# virtual sticks can be pressed simultaneously on compact phones.
		_pin(field_actions,1.,0.,1.,0.,-260.,122. if narrow else 62.,-16.,168. if narrow else 108.)
		_pin(field_touch_move,0.,1.,0.,1.,16.,-120.,107.,-20.)
		_pin(field_touch_look,1.,1.,1.,1.,-107.,-120.,-16.,-20.)
		var action_top:=minf(stage.size.y*.80-62.,stage.size.y-176.)
		_pin(field_touch_actions,1.,0.,1.,0.,-216.,action_top,-16.,action_top+48.)
		_pin(field_refit,0.,1.,0.,1.,112.,-69.,158.,-23.)
		var vitals_top:=minf(stage.size.y-219.,action_top-60.) if stage.size.x<460. else stage.size.y-219.
		_pin(field_vitals,0.,0.,0.,0.,18.,vitals_top,180.,vitals_top+53.)
		if is_instance_valid(party_strip):_pin(party_strip,0.,0.,0.,0.,18.,vitals_top-52.,266.,vitals_top-6.)
	else:
		_pin(field_actions,1.,1.,1.,1.,-215.,-60.,-18.,-14.)
		_pin(field_vitals,0.,1.,0.,1.,23.,-91.,197.,-15.)
		if is_instance_valid(party_strip):_pin(party_strip,0.,1.,0.,1.,23.,-146.,271.,-97.)

func _field_visibility()->void:
	if not is_instance_valid(field_request):return
	var danger:=bool(status.get("field_threat",false))
	var gear_modal:=bool(status.get("wheel_open",false))
	# The active objective never disappears: fresh or combat-live instructions
	# show at full strength, then settle to a dimmer steady state instead of
	# fading out - a new player must always be able to read what to do next.
	field_request.visible=not gear_modal and not objective_text.text.is_empty()
	var objective_live:=objective_t>0. or bool(status.get("field_objective_live",false))
	field_request.modulate.a=1.0 if objective_live else 0.55
	var hurt:=health.value<35.0
	var near_empty:=int(status.get("cell_capacity",0))>0 and int(status.get("cell_shots",0))<=1
	var refitting:=bool(status.get("cell_refitting",false))
	var life_visible:=danger or hurt or inflict_t>0.
	var tool_visible:=not bool(status.get("field_holstered",false)) and (danger or near_empty or refitting or spend_t>0.)
	vital_text.get_parent().visible=life_visible
	signal_text.get_parent().visible=tool_visible
	cell_meter_text.visible=tool_visible and int(status.get("cell_capacity",0))>0
	var water_visible:=int(status.get("water_state",0))!=0 or float(status.get("stamina",100.0))<99.5 or float(status.get("oxygen",100.0))<99.5
	if is_instance_valid(stamina_text):
		stamina_text.get_parent().visible=water_visible
		oxygen_text.get_parent().visible=water_visible
	field_vitals.visible=not gear_modal and (life_visible or tool_visible or water_visible)
	if is_instance_valid(party_strip):
		var party_rows:Variant=status.get("party",[])
		party_strip.visible=not gear_modal and party_rows is Array and not Array(party_rows).is_empty()
	prompt_text.visible=not gear_modal and not prompt_text.text.is_empty()
	reticle.visible=not gear_modal
	reticle.aim(prompt_text.visible)
	if is_instance_valid(field_use):
		field_use.visible=prompt_text.visible and str(status.get("hint_kind","use"))!="pulse" and not prompt_text.text.begins_with("Pulse  ·") and not prompt_text.text.begins_with("คลื่น  ·")
	if is_instance_valid(field_refit):field_refit.visible=not gear_modal and tool_visible
func _field_hint(b: Button, label: String, shortcut: String) -> void:
	b.accessibility_name=label
	b.tooltip_text=label if shortcut.is_empty() else label+"  ·  "+shortcut
func set_status(data: Dictionary) -> void:
	status.merge(data,true)
	if not field or not is_instance_valid(objective_text): return
	var goal:=str(status.get("objective","")).strip_edges()
	if goal!=last_objective:
		last_objective=goal;objective_t=7.0 if not goal.is_empty() else 0.
	objective_text.text=goal
	prompt_text.text=str(status.get("hint","")).strip_edges()
	var pad:=bool(status.get("pad_active",false))
	var ps:=String(status.get("pad_type","xbox"))=="ps"
	var scheme:="%s:%s" % [str(pad),str(ps)]
	if map_tool_btn.get_meta("scheme","")!=scheme:
		map_tool_btn.set_meta("scheme",scheme)
		_field_hint(map_tool_btn,_t("Field atlas","แผนที่ภาคสนาม"),("Share" if ps else "View") if pad else ("M" if not touch_enabled else ""))
		_field_hint(talent_tool_btn,_t("Talent paths","สายพรสวรรค์"),("Triangle" if ps else "Y") if pad else ("K" if not touch_enabled else ""))
		_field_hint(menu_tool_btn,_t("Pause","พัก"),("Options" if ps else "Start") if pad else ("Esc" if not touch_enabled else ""))
	var route:Dictionary=status.get("route_guidance",{})
	if is_instance_valid(guide_led):
		var on:=bool(route.get("enabled",false))
		guide_led.set_pressed_no_signal(on)
		_field_hint(guide_led,_t("Toggle route guide","เปิดหรือปิดเส้นทาง"),_t("D-pad up","ปุ่มทิศทางขึ้น") if pad else ("G" if not touch_enabled else ""))
		var meters:=_t(" m"," ม.")
		var step:=str(route.get("text",""))
		if int(route.get("distance",0))>0:step+=" "+str(route.distance)+meters
		guide_readout.text=str(route.get("target",""))+"  ·  "+step
		field_route_line.visible=on and not step.is_empty()
	var mh:=maxf(1.,float(status.get("max_hp",100)));var me:=maxf(1.,float(status.get("max_energy",100)))
	var current_hp:=float(status.get("hp",mh));var energy:=float(status.get("energy",me))
	var hp:=int(current_hp);var signal_charge:=int(energy)
	if current_hp<mh-1. and (last_hp<0. or current_hp<last_hp-.35):inflict_t=4.5
	if energy<me-1. and (last_energy<0. or energy<last_energy-.35):spend_t=4.0
	# Remember only the sampled resource change, never inferred timing from
	# an integer percent; finite cell charge now changes only on discrete use.
	last_hp=current_hp;last_energy=energy
	health.value=100.*current_hp/mh;focus.value=100.*energy/me
	cell_meter_text.text=_t("Tool cell","ถ่านอุปกรณ์")+"  %d/%d"%[int(status.get("cell_shots",0)),int(status.get("cell_capacity",0))]+"  ·  "+_t("Spares","อะไหล่")+" "+str(int(status.get("reserve_cells",0)))
	if bool(status.get("cell_refitting",false)):cell_meter_text.text+="  ·  "+_t("Refitting","กำลังเปลี่ยนถ่าน")
	elif int(status.get("cell_shots",0))==0:cell_meter_text.text+="  ·  "+_t("Emergency static","คลื่นฉุกเฉิน")
	vital_text.text=_t("Health","พลังชีวิต")+"  %d" % hp
	signal_text.text=_t("Signal","พลังคลื่น")+"  %d" % signal_charge
	var stamina_value:=clampf(float(status.get("stamina",100.0)),0.0,100.0)
	var oxygen_value:=clampf(float(status.get("oxygen",100.0)),0.0,100.0)
	stamina_meter.value=stamina_value
	oxygen_meter.value=oxygen_value
	stamina_text.text=_t("Stamina","พลังกาย")+"  %d"%int(stamina_value)
	oxygen_text.text=_t("Oxygen","ออกซิเจน")+"  %d"%int(oxygen_value)
	_update_party_frames(status.get("party",[]))
	_field_visibility()
	if active_screen in ["skills","legacy"]:
		var k:=str(status.get("skills",[]))+str(status.get("shards",0))+str(status.get("sp",0))
		if talent_key!=k:
			talent_key=k
			_refresh_talents.call_deferred()
	# The expensive map is only drawn on the fullscreen atlas, not every frame.
	if is_instance_valid(live_map):
		var key:=str([status.get("position"),status.get("heading"),status.get("markers"),status.get("route_guidance"),status.get("route_targets"),status.get("objective")])
		if key!=_draw_key:
			_draw_key=key
			atlas_sheet.refresh(status)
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
	if active_screen=="play" and (objective_t>0. or inflict_t>0. or spend_t>0.):
		var state:=[objective_t>0.,inflict_t>0.,spend_t>0.]
		objective_t=maxf(0.,objective_t-dt)
		inflict_t=maxf(0.,inflict_t-dt)
		spend_t=maxf(0.,spend_t-dt)
		if state!=[objective_t>0.,inflict_t>0.,spend_t>0.]:_field_visibility()
	if toast_time>0.:
		toast_time-=dt
		if toast_time<=0.: toast_label.text=""
func is_modal() -> bool: return active_screen!="play"
func _add_button(p: Control, text: String, id: String, arg: String="", primary: bool=false) -> Button:
	var b:=_btn(text,id,arg,primary);p.add_child(b);return b
func _section(p: Control, eyebrow: String, head: String, detail: String="") -> void:
	p.add_child(_label(eyebrow,15,SEA));p.add_child(_label(head,38,PAPER,true))
	if not detail.is_empty(): p.add_child(_label(detail,18,MIST,true))
func _layout_pause_help() -> void:
	if not is_instance_valid(pause_help_paper) or active_screen not in ["pause","help"]:return
	var wide:=stage.size.x>=760.
	var short:=stage.size.y<510.
	var side:=.17 if wide else .04
	var head:=.12 if not short else .04
	_pin(pause_help_paper,side,head,1.-side,1.-head,0,0,0,0)
	if is_instance_valid(pause_options):pause_options.columns=2 if stage.size.x>=525. else 1

func show_screen(name: String, data: Dictionary={}) -> void:
	if name=="play" and active_screen!="play":objective_t=7.
	active_screen=name;modal_data=data;title_default=null
	if not overlay: return
	var next_case:=String(data.get("mechanism_id",""))
	if name=="choice" and data.has("mechanism") and not next_case.is_empty() and next_case==case_key and is_instance_valid(case_meter) and case_meter.is_inside_tree():
		case_meter.present(data.mechanism,lang)
		return
	case_key=""
	case_meter=null
	pause_help_paper=null;pause_options=null
	coop_note=null;invite_value=null;coop_host_button=null;coop_join_button=null;coop_copy_button=null;coop_leave_button=null;join_field=null
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	live_map=null;atlas_sheet=null;_draw_key=""
	field.visible=name=="play";overlay.visible=name!="play"
	toast_label.visible=name=="play"
	if name in ["play","cinematic"]:
		if name=="play":_field_visibility()
		return
	for pad in _touch_widgets:
		if is_instance_valid(pad): pad.reset()
	if name in ["title","coop"] and not bool(data.get("animated_title",false)) and ResourceLoader.exists("res://assets/bus-stop.svg"):
		var art:=TextureRect.new();art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;art.texture=load("res://assets/bus-stop.svg");art.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(art);art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if name=="map":
		var atlas:=preload("res://src/systems/atlas_panel.gd").new()
		atlas.font=theme_font;atlas.title_font=pier_title_font;atlas.thai=lang=="th";atlas.initial=status
		overlay.add_child(atlas);atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		atlas.request.connect(func(id:String,arg:String):action.emit(id,arg))
		atlas_sheet=atlas;live_map=atlas.chart
		return
	if name=="title":
		_build_title(data)
		return
	if name=="controls":
		var controls_panel:=preload("res://src/systems/controls_panel.gd").new()
		controls_panel.thai=lang=="th"
		controls_panel.font=theme_font
		controls_panel.ui_tone.connect(func(kind:String): ui_tone.emit(kind))
		overlay.add_child(controls_panel)
		controls_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		controls_panel.closed.connect(func():action.emit("controls_done",""))
		return
	if name=="choice" and data.has("mechanism"):
		var veil:=ColorRect.new()
		veil.color=Color("#080e1670")
		overlay.add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter=Control.MOUSE_FILTER_STOP
		var meter=preload("res://src/systems/salvage_meter.gd").new()
		case_meter=meter;case_key=next_case
		meter.data=data.mechanism
		meter.locale=lang
		meter.add_theme_font_override("font",_get_mechanism_font())
		overlay.add_child(meter)
		_pin(meter,.05,.06,.95,.94,0,0,0,0)
		meter.operated.connect(func(verb:String):action.emit("choice","sal:"+verb))
		return
	if data.has("speaker"):
		_speaker_overlay(data)
		return
	subtitle_reveal_key=""
	if name not in ["shop","gear"]:offer_reveal_key=""
	if name not in ["skills","legacy"]:talent_reveal_key=""
	var dark:=ColorRect.new();dark.color=Color("#07141c8f") if name in ["shop","gear","skills","legacy"] else (Color("#07141cb6") if name=="coop" else Color("#07141cdb"))
	overlay.add_child(dark);dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paper:=PanelContainer.new();overlay.add_child(paper)
	paper.add_theme_stylebox_override("panel",_folio(BINDER,24))
	if name in ["skills","legacy"]:
		_pin(paper,.11,.16,.89,.84,0,0,0,0) if stage.size.x>=780. else _pin(paper,.035,.045,.965,.955,0,0,0,0)
		paper.add_theme_stylebox_override("panel",_print("broadsheet",Color("#152728f4"),Color("#9f835a"),24))
	elif name in ["gear","shop"]:
		_pin(paper,.12,.105,.88,.895,0,0,0,0) if stage.size.x>=880. else _pin(paper,.035,.05,.965,.95,0,0,0,0)
		paper.add_theme_stylebox_override("panel",_print("broadsheet",Color("#172b2cf6"),Color("#a88a5d"),24))
	elif name in ["classes"]: _pin(paper,.08,.065,.92,.935,0,0,0,0)
	elif name=="coop": _pin(paper,.10,.08,.90,.92,0,0,0,0)
	elif name in ["pause","help"]:
		pause_help_paper=paper
		paper.add_theme_stylebox_override("panel",_folio(BINDER,16))
		_layout_pause_help()
	else: _pin(paper,.17,.12,.83,.88,0,0,0,0)
	var scroll:=ScrollContainer.new();paper.add_child(scroll);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=name in ["pause","help"]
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
		"skills","legacy":
			_talent_board(v,name=="legacy")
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
			_offer_counter(v,name,data)
		"pause":
			_section(v,_t("FIELD RADIO","วิทยุภาคสนาม"),_t("Signal on hold","พักสัญญาณ"))
			_add_button(v,_t("Return to expedition","กลับสู่การสำรวจ"),"resume","",true)
			_field_record(v)
			var opts:=GridContainer.new();pause_options=opts;v.add_child(opts);_layout_pause_help()
			opts.add_theme_constant_override("h_separation",8);opts.add_theme_constant_override("v_separation",6)
			_add_button(opts,_t("Field atlas","แผนที่ภาคสนาม"),"map");_add_button(opts,_t("Talent paths","สายพรสวรรค์"),"skills")
			_add_button(opts,_t("Equipment","อุปกรณ์"),"gear");_add_button(opts,_t("Controls","วิธีเล่น"),"help");_add_button(opts,_t("Rebind controls","ตั้งค่าปุ่ม"),"controls")
			_add_button(opts,_t("Sound: off","เสียง: ปิด") if AudioServer.is_bus_mute(0) else _t("Sound: on","เสียง: เปิด"),"mute")
			_add_button(opts,_t("Sound captions","คำบรรยายเสียง"),"captions")
			_add_button(opts,_t("Motion: reduced","ภาพเคลื่อนไหว: ลดลง") if _motion_soft() else _t("Motion: normal","ภาพเคลื่อนไหว: ปกติ"),"motion_ui")
			var graphics_text:=str(data.get("graphics_label",_t("Balanced","สมดุล")))
			if str(data.get("graphics_scale",""))!="": graphics_text+=" · "+str(data.get("graphics_scale"))
			_add_button(opts,_t("Graphics","กราฟิก")+": "+graphics_text,"quality")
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
				var r:=_row(v,12)
				var key:=_label(info[0],16,GOLD,true)
				key.size_flags_horizontal=Control.SIZE_EXPAND_FILL;key.size_flags_stretch_ratio=.68;r.add_child(key)
				var meaning:=_label(info[1],18,PAPER,true)
				meaning.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(meaning)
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
	var has_checkpoint:=bool(data.get("can_continue",data.get("has_save",false)))
	var review:=has_checkpoint and bool(data.get("review_new_run",false))
	var next_action: Button
	if review:
		actions.add_child(_label(_t("Replace your checkpoint?","เริ่มใหม่แทนจุดบันทึกเดิมไหม"),compact_wrap(20,26,compact),GOLD,true))
		actions.add_child(_label(_t("This expedition and its evidence will be lost.","ความคืบหน้าและหลักฐานที่พบในการสำรวจครั้งนี้จะหายไป"),compact_wrap(16,18,compact),PAPER,true))
		title_default=_add_button(actions,_t("Keep my checkpoint","เก็บจุดบันทึกเดิม"),"keep_checkpoint","",true)
		next_action=_add_button(actions,_t("Replace and begin","เริ่มใหม่แทนที่เดิม"),"new")
	elif has_checkpoint:
		title_default=_add_button(actions,_t("Continue expedition","เล่นต่อจากจุดบันทึก"),"continue","",true)
		next_action=_add_button(actions,_t("Begin new expedition","เริ่มการสำรวจใหม่"),"review_new_run")
	else:
		title_default=_add_button(actions,_t("Begin expedition","เริ่มออกสำรวจ"),"new","",true)
	var coop_action:=_add_button(actions,_t("Play co-op","เล่นกับเพื่อน"),"coop_menu")
	for b: Button in [title_default,next_action,coop_action]:
		if not is_instance_valid(b): continue
		b.custom_minimum_size.x=compact_wrap(224,278,compact)
		b.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	if boot_fraction<1.0 or boot_waiting: _boot_progress_strip(actions)
	if review: return
	var quick:=GridContainer.new();v.add_child(quick)
	quick.columns=3 if stage.size.x<625. else 6
	quick.add_theme_constant_override("h_separation",6 if compact else 9);quick.add_theme_constant_override("v_separation",4)
	var role:=str(data.get("role",""))
	var role_btn:=_add_button(quick,_t("Role","บทบาท"),"classes")
	if not role.is_empty(): role_btn.tooltip_text=role
	_add_button(quick,_t("Legacy","สืบทอด"),"legacy")
	_add_button(quick,_t("Controls","วิธีเล่น"),"help")
	var graphics_text:=str(data.get("graphics_label",_t("Balanced","สมดุล")))
	if str(data.get("graphics_scale",""))!="": graphics_text+=" · "+str(data.get("graphics_scale"))
	var graphics_btn:=_add_button(quick,_t("Graphics","กราฟิก")+(" · "+str(data.get("graphics_scale")) if str(data.get("graphics_scale",""))!="" else ""),"quality")
	graphics_btn.tooltip_text=graphics_text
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

var boot_fraction := 1.0
var boot_waiting := false
var _boot_strip: Control
var _boot_bar: ColorRect
var _boot_label: Label

func set_boot_progress(fraction: float, waiting: bool=false) -> void:
	# Real construction progress on the title screen. The strip is only drawn
	# while the village is still being built; a waiting player who already
	# pressed Begin gets a clear "starting when ready" instead of a dead click.
	boot_fraction = clampf(fraction,0.0,1.0)
	boot_waiting = waiting
	if not is_instance_valid(_boot_bar): return
	_boot_bar.size.x = maxf(2.0,_boot_bar_width*boot_fraction)
	_boot_strip.visible = boot_fraction<1.0 or boot_waiting
	if is_instance_valid(_boot_label):
		if boot_waiting:
			_boot_label.text=_t("The village is almost ready — starting…","หมู่บ้านใกล้พร้อมแล้ว กำลังเริ่ม…")
		else:
			_boot_label.text=_t("Preparing the village","กำลังเตรียมหมู่บ้าน")

var _boot_bar_width := 150.0

func _boot_progress_strip(parent: Control) -> void:
	# Slim gauge under the expedition buttons. Framed as part of the tape-kit
	# visual language rather than a browser loading bar.
	var strip:=HBoxContainer.new()
	strip.custom_minimum_size.y=22
	strip.add_theme_constant_override("separation",9)
	parent.add_child(strip)
	_boot_strip=strip
	var note:=_label(_t("Preparing the village","กำลังเตรียมหมู่บ้าน"),13,GOLD)
	note.add_theme_color_override("font_shadow_color",Color("#00000088"))
	note.add_theme_constant_override("shadow_offset_x",1)
	note.add_theme_constant_override("shadow_offset_y",1)
	strip.add_child(note)
	_boot_label=note
	var frame:=ColorRect.new()
	frame.color=Color("#1a2c2ee6")
	frame.custom_minimum_size=Vector2(_boot_bar_width+4,12)
	strip.add_child(frame)
	_boot_bar=ColorRect.new()
	_boot_bar.color=GOLD
	_boot_bar.position=Vector2(2,2)
	_boot_bar.size=Vector2(2,8)
	frame.add_child(_boot_bar)
	strip.visible=boot_fraction<1.0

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
	var actions:=_row(parent) if active_screen!="pause" else null
	invite_value=_label("",24,GOLD);invite_value.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if is_instance_valid(actions):actions.add_child(invite_value)
	else:
		parent.add_child(invite_value)
		actions=_row(parent)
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
	if active_screen=="title" and is_instance_valid(title_default):
		title_default.grab_focus()
		return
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


func _talent_board(v:Control,legacy:bool)->void:
	var head:=_row(v)
	var heading:=_label(_t("Legacy workshop","โรงเก็บเทปข้ามคืน") if legacy else _t("Field tuning","ปรับคลื่นภาคสนาม"),30,PAPER,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(heading)
	_engrave(heading)
	_stamp_balance(head,int(status.get("shards" if legacy else "sp",0)),_t("Tape fragments","เศษเทป") if legacy else _t("Training points","แต้มฝึก"))
	_add_button(head,_t("Back","กลับ"),"resume")
	var rows:Dictionary={};var by_id:Dictionary={}
	for skill in status.get("skills",[]):
		if not skill is Dictionary:continue
		var branch:=str(skill.get("branch","Legacy"));by_id[str(skill.id)]=skill
		if not rows.has(branch):rows[branch]=[]
		rows[branch].append(skill)
	if by_id.is_empty():return
	if not by_id.has(selected_talent):selected_talent=str(by_id.keys()[0])
	var split:BoxContainer=HBoxContainer.new() if stage.size.x>=780. else VBoxContainer.new()
	v.add_child(split);split.add_theme_constant_override("separation",16);split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var paths:=_stack(split,9);paths.size_flags_horizontal=Control.SIZE_EXPAND_FILL;paths.alignment=BoxContainer.ALIGNMENT_CENTER
	for branch in rows:
		var row:=_row(paths,4)
		var branch_label:=_label(str({"Resonance":_t("Resonance","เสียงสะท้อน"),"Wayfarer":_t("Wayfarer","นักเดินทาง"),"Warden":_t("Warden","ผู้พิทักษ์"),"Legacy":_t("Legacy","สืบทอด")}.get(branch,branch)),16,SEA,true)
		branch_label.custom_minimum_size.x=98;row.add_child(branch_label)
		var broad:=stage.size.x>=1080.
		var first:=true
		for skill:Dictionary in rows[branch]:
			if not first and not legacy:
				var wire:=ColorRect.new();wire.color=Color("#8a8165");wire.custom_minimum_size=Vector2(26 if broad else 15,2);wire.size_flags_vertical=Control.SIZE_SHRINK_CENTER;wire.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(wire)
			first=false
			var k:=str(skill.id);var pick:=_add_button(row,"","inspect_talent",k);pick.custom_minimum_size=Vector2(74,74) if broad else Vector2(58,58)
			pick.accessibility_name=str(skill.title);pick.tooltip_text=str(skill.title)
			_ticket_button(pick,"seal",false,k==selected_talent)
			pick.add_theme_constant_override("icon_max_width",38)
			var med:=preload("res://src/systems/talent_medallion.gd").new();med.code=k;med.rank=int(skill.get("level",0));med.limit=int(skill.get("max_level",1));med.chosen=k==selected_talent
			var req:=str(skill.get("prerequisite",""));med.locked=not req.is_empty() and int(by_id.get(req,{}).get("level",0))==0
			pick.add_child(med);med.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);med.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var inset:=PanelContainer.new();split.add_child(inset);inset.add_theme_stylebox_override("panel",_print("cutout",Color("#192926"),Color("#958157"),20));inset.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var details:=_stack(inset,10);details.alignment=BoxContainer.ALIGNMENT_CENTER;var current:Dictionary=by_id[selected_talent]
	var emblem:=preload("res://src/systems/talent_medallion.gd").new();emblem.code=selected_talent;emblem.rank=int(current.get("level",0));emblem.limit=int(current.get("max_level",1));emblem.chosen=true;emblem.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if stage.size.x>=780.:details.add_child(emblem);emblem.custom_minimum_size=Vector2(96,96);emblem.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	else:emblem.free()
	var detail_head:=_row(details);var title:=_label(str(current.title),23,PAPER,true);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;detail_head.add_child(title)
	var level:=int(current.get("level",0));var cap:=int(current.get("max_level",1));detail_head.add_child(_label("%d / %d"%[level,cap],17,GOLD))
	var tuning_copy:=_label(str(current.get("description","")),17,MIST,true)
	details.add_child(tuning_copy)
	if talent_reveal_key!=selected_talent:_ink_in(tuning_copy)
	talent_reveal_key=selected_talent
	if level<cap:
		var stat_key:=str(current.id)
		var scale_bonus:Dictionary={"echo":4.,"overtone":10.,"thunder":10.,"stride":6.,"slip":15.,"compass":12.,"vital":15.,"ward":8.,"mend":.7,"vessel":8.,"wick":2.,"lesson":1.}
		if scale_bonus.has(stat_key):
			var amount:float=scale_bonus[stat_key]
			var unit:="%" if stat_key in ["overtone","stride","slip","ward"] else (" m" if stat_key=="compass" and lang!="th" else (" ม." if stat_key=="compass" else ""))
			var relation:=_row(details,14)
			relation.add_child(_label(_t("Current","ตอนนี้")+":  +"+_num(level*amount)+unit,16,MIST))
			relation.add_child(_label("›",19,GOLD))
			relation.add_child(_label(_t("Next rank","ขั้นถัดไป")+":  +"+_num((level+1)*amount)+unit,17,GOLD))
		else:details.add_child(_label(_t("Next rank","ขั้นถัดไป")+"  %d"%min(cap,level+1),16,GOLD))
	var req:=str(current.get("prerequisite",""));var locked:=not req.is_empty() and int(by_id.get(req,{}).get("level",0))==0
	var verb:=_t("Train","ฝึก")+"  ·  %d"%int(current.get("cost",1))
	if level>=cap:verb=_t("Mastered","เต็มขั้นแล้ว")
	elif locked:verb=_t("Requires: ","ต้องมี: ")+str(by_id.get(req,{}).get("title",req))
	elif not bool(current.get("available",false)):verb=_t("Not enough fragments","เศษเทปไม่พอ") if legacy else _t("No points available","แต้มไม่พอ")
	var buy:=_add_button(details,verb,"buy_skill",selected_talent,true)
	buy.disabled=not bool(current.get("available",false)) or level>=cap

func _motion_soft()->bool:
	if bool(status.get("reduce_motion",false)):return true
	if motion_override>=0:return motion_override==1
	if OS.get_environment("MONSOON_REDUCE_MOTION")=="1":return true
	if OS.has_feature("web"):
		var win=JavaScriptBridge.get_interface("window")
		return win!=null and bool(win.matchMedia("(prefers-reduced-motion: reduce)").matches)
	return false

func _ink_in(node:CanvasItem)->void:
	if _motion_soft():return
	node.modulate.a=.53
	node.create_tween().tween_property(node,"modulate:a",1.,.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _print(form:String,paper:Color,rim:Color,pad:int,highlight:=false,focus_only:=false)->StyleBox:
	var b:=PIER_PRINT.new();b.form=form;b.ground=paper;b.edge=rim;b.mark=rim;b.highlight=highlight;b.focus_only=focus_only
	b.content_margin_left=28. if form=="reply" else float(pad)
	b.content_margin_right=float(pad)
	b.content_margin_top=float(pad)*.52
	b.content_margin_bottom=float(pad)*.52
	return b

func _ticket_button(btn:Button,form:String,primary:=false,selected:=false)->void:
	var shell:=Color("#152d30ed")
	var metal:=Color("#8c785b")
	if primary:shell=Color("#d2ac73");metal=Color("#f1ce91")
	elif selected:shell=Color("#3a4136");metal=Color("#e7bd79")
	btn.add_theme_stylebox_override("normal",_print(form,shell,metal,13,primary or selected))
	btn.add_theme_stylebox_override("hover",_print(form,Color("#473b2c"),Color("#ffce87"),13,true))
	btn.add_theme_stylebox_override("pressed",_print(form,Color("#d8b079"),Color("#f3d8a6"),13,true))
	btn.add_theme_stylebox_override("disabled",_print(form,Color("#16272a"),Color("#65746e"),13))
	btn.add_theme_stylebox_override("focus",_print(form,Color.TRANSPARENT,GOLD,13,false,true))

func _num(value:float)->String:
	return str(roundi(value)) if is_equal_approx(value,roundf(value)) else "%.1f"%value

func _engrave(label:Label)->Label:
	if is_instance_valid(pier_title_font):label.add_theme_font_override("font",pier_title_font)
	return label

func _stamp_balance(parent:Control,num:int,meaning:String)->void:
	var badge:=PanelContainer.new()
	badge.add_theme_stylebox_override("panel",_print("cutout",Color("#302d23"),Color("#a58457"),12,true))
	parent.add_child(badge)
	var contents:=_row(badge,6)
	contents.add_child(_engrave(_label("%02d"%num,22,GOLD)))
	contents.add_child(_label(meaning,14,PAPER))

func _offer_counter(v:Control,mode:String,data:Dictionary)->void:
	var shop:=mode=="shop"
	var wide:=stage.size.x>=850. and stage.size.x/maxf(1.,stage.size.y)>=1.21
	var title_row:=_row(v,10)
	var mark:=OFFER_ART.new();mark.item="heal" if shop else "recorder";mark.custom_minimum_size=Vector2(56,56);mark.mouse_filter=Control.MOUSE_FILTER_IGNORE;title_row.add_child(mark)
	var heading:=_stack(title_row,0);heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(_label(_t("THA KHIT · MARKET COUNTER","ท่าขีด · แผงหน้าตลาด") if shop else _t("FIELD KIT","ชุดภาคสนาม"),13,SEA,true))
	heading.add_child(_engrave(_label(_t("Mali’s supplies","ของใช้ร้านป้ามะลิ") if shop else _t("Equipment","อุปกรณ์"),31,PAPER,true)))
	if shop and wide:_stamp_balance(title_row,int(data.get("balance",0)),_t("Tape fragments","เศษเทป"))
	_add_button(title_row,_t("Back","กลับ"),"resume")
	if shop and not wide:_stamp_balance(v,int(data.get("balance",0)),_t("Tape fragments","เศษเทป"))
	if not shop:
		v.add_child(_label(_t("Cycle: Q or ←/→   ·   Recharge: R or ↓","สลับ: Q หรือ ←/→   ·   ชาร์จ: R หรือ ↓"),15,SEA,true))
	var items:Array=data.get("items",[])
	var found:Dictionary={}
	for value in items:
		if value is Dictionary:found[str(value.id)]=value
	if found.is_empty():return
	var key:=str(selected_offer.get(mode,""))
	if not found.has(key):key=str(data.get("active",found.keys()[0]))
	if not found.has(key):key=str(found.keys()[0])
	selected_offer[mode]=key
	var selected:Dictionary=found[key]
	var split:BoxContainer=HBoxContainer.new() if wide else VBoxContainer.new()
	split.add_theme_constant_override("separation",18)
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(split)
	var shelf:=_stack(split,5);shelf.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for id in found:
		var item:Dictionary=found[id]
		var label:=str(item.title)
		var price:=str(item.get("price",0))
		var affordable:=int(data.get("balance",0))>=int(item.get("price",0))
		var tag:=price if shop else (_t("In hand","กำลังถือ") if str(data.get("active",""))==id else (_t("Locked","ล็อก") if not bool(item.get("owned",false)) else _t("Packed","มีแล้ว")))
		var btn:=_add_button(shelf,"","inspect_goods",id)
		_ticket_button(btn,"reply",false,id==key)
		btn.accessibility_name=label+"  ·  "+tag;btn.tooltip_text=btn.accessibility_name;btn.custom_minimum_size.y=44
		var contents:=HBoxContainer.new();btn.add_child(contents);_pin(contents,0,0,1,1,35,0,-15,0);contents.add_theme_constant_override("separation",6);contents.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var stamp:=OFFER_ART.new();stamp.item=id;stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE;stamp.custom_minimum_size=Vector2(34,38);contents.add_child(stamp)
		var name_label:=_label(label,16,PAPER);name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;contents.add_child(name_label)
		var tag_label:=_label(tag,15,GOLD if affordable or not shop else MIST);tag_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;contents.add_child(tag_label)
	var counter:=PanelContainer.new();split.add_child(counter)
	counter.add_theme_stylebox_override("panel",_print("cutout",Color("#192927"),Color("#9d825a"),19))
	counter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var details:=_stack(counter,8);details.alignment=BoxContainer.ALIGNMENT_CENTER
	var item_head:=_row(details,10)
	var poster:=OFFER_ART.new();poster.item=key;poster.custom_minimum_size=Vector2(104,97) if wide else Vector2(66,66);poster.mouse_filter=Control.MOUSE_FILTER_IGNORE;item_head.add_child(poster)
	var words:=_stack(item_head,2);words.size_flags_horizontal=Control.SIZE_EXPAND_FILL;words.alignment=BoxContainer.ALIGNMENT_CENTER
	words.add_child(_label(_t("SUPPLIES","ของใช้") if shop else _t("FIELD TOOL","เครื่องมือ"),13,SEA))
	words.add_child(_engrave(_label(str(selected.title),27,PAPER,true)))
	var item_copy:=_label(str(selected.get("description","")),17,MIST,true)
	details.add_child(item_copy)
	if offer_reveal_key!=mode+":"+key:_ink_in(item_copy)
	offer_reveal_key=mode+":"+key
	var price:=int(selected.get("price",0))
	var equipped:=str(data.get("active",""))==key
	var owns:=bool(selected.get("owned",false))
	var disabled:=bool(selected.get("disabled",false)) if shop else not owns or equipped
	var reason:=_t("Use now","ใช้ทันที") if key in ["heal","charge"] else _t("Keep in field kit","เก็บในชุดภาคสนาม")
	if shop and disabled:
		if key=="heal" and float(status.get("hp",0.))>=float(status.get("max_hp",100.))-.001:reason=_t("Health is full","พลังชีวิตเต็มแล้ว")
		elif key=="charge" and float(status.get("energy",0.))>=99.999:reason=_t("Signal is full","พลังคลื่นเต็มแล้ว")
		elif int(data.get("balance",0))<price:reason=_t("Need more fragments","เศษเทปไม่พอ")
		else:reason=_t("Already in your kit","มีในชุดแล้ว")
	if not shop:reason=_t("In hand","กำลังถือ") if equipped else (_t("Packed","มีแล้ว") if owns else _t("Not unlocked","ยังไม่ปลดล็อก"))
	details.add_child(_label(reason,15,GOLD,true))
	var take:=_add_button(details,(_t("Buy","ซื้อ")+"   ·   %d "%price+_t("fragments","เศษเทป")) if shop else _t("Equip","เลือกใช้"),"buy" if shop else "equip",key,true)
	take.disabled=disabled
	if shop and bool(data.get("talk",false)):
		var ask:=_add_button(v,_t("Ask Mali about the tape","ถามป้ามะลิเรื่องเทป"),"talk")
		ask.size_flags_horizontal=Control.SIZE_SHRINK_END

func _speaker_compact()->bool:
	return stage.size.x<690. or stage.size.x/maxf(1.,stage.size.y)<1.25

func _choice_beside_mali(data:Dictionary)->bool:
	return active_screen=="choice" and stage.size.x>=760. and not _speaker_compact() and data.get("replies",[]).size()==2

func _speaker_short()->bool:
	return stage.size.y<510.

func _counter_side_rail(data:Dictionary)->bool:
	return data.get("speaker_id","")=="mali" and stage.size.x>=480. and stage.size.x/maxf(1.,stage.size.y)>=1.35

func _resize_speaker_overlay()->void:
	if modal_data.has("speaker") and (_choice_beside_mali(modal_data)!=speaker_layout_key or _speaker_compact()!=speaker_compact_key or _speaker_short()!=speaker_short_key or _counter_side_rail(modal_data)!=speaker_counter_rail_key):
		var current:=get_viewport().gui_get_focus_owner()
		var had_focus:=is_instance_valid(current)
		var focused_action:=str(current.get_meta("playtest_action","")) if had_focus else ""
		var focused_arg:=str(current.get_meta("playtest_arg","")) if had_focus else ""
		var on_counter:bool=modal_data.get("speaker_id","")=="mali"
		show_screen(active_screen,modal_data)
		if had_focus:
			if on_counter and not focused_action.is_empty():
				_restore_speaker_focus.call_deferred(focused_action,focused_arg)
			else:focus_pad_menu.call_deferred()

func _restore_speaker_focus(id:String,arg:String)->void:
	if modal_data.get("speaker_id","")!="mali":return
	for node in overlay.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.get_meta("playtest_action","")==id and node.get_meta("playtest_arg","")==arg:
			node.grab_focus()
			return
	focus_pad_menu()

func _subtitle_halo(l:Label,size_px:int)->void:
	l.add_theme_constant_override("outline_size",size_px)
	l.add_theme_color_override("font_outline_color",Color("#081316"))
	l.add_theme_constant_override("shadow_offset_y",3)
	l.add_theme_constant_override("shadow_offset_x",1)
	l.add_theme_constant_override("shadow_outline_size",size_px+1)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.76))

func _speaker_overlay(data:Dictionary)->void:
	var compact:=_speaker_compact()
	speaker_compact_key=compact
	speaker_short_key=_speaker_short()
	speaker_counter_rail_key=_counter_side_rail(data)
	speaker_layout_key=_choice_beside_mali(data)
	var wide_anchor:bool=not compact and not speaker_layout_key and data.get("replies",[]).size()>1
	# No plate behind dialogue: opaque ivory glyph + thin double silhouette
	# is readable over the darkest roofs and the market's bright lanterns.
	var float_box:=MarginContainer.new();overlay.add_child(float_box)
	float_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_pin(float_box,.075 if compact else .16,0.,.925 if compact else .84,1.,0,0,0,-18)
	var bottom:=_stack(float_box,3);bottom.alignment=BoxContainer.ALIGNMENT_END;bottom.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var replies:VBoxContainer
	if speaker_layout_key or wide_anchor or speaker_counter_rail_key:
		replies=_stack(overlay,5 if speaker_counter_rail_key and speaker_short_key else 8)
		# Four replies beside a speaker need the whole right-hand rail on a
		# short landscape window; preserve the caption strip below them.
		var top:=.156 if speaker_layout_key or speaker_short_key else .46
		if speaker_counter_rail_key and stage.size.x<690.:
			top=.075
			_pin(replies,.555,top,.970,top,0,0,0,0)
		else:_pin(replies,.596,top,.879,top,0,0,0,0)
	else:
		replies=_stack(bottom,5)
		replies.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		replies.custom_minimum_size.x=220 if compact else 210
	replies.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for item:Dictionary in data.get("replies",[]):
		var btn:=_add_button(replies,str(item.text),str(item.id),str(item.get("arg","")))
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		btn.accessibility_name=str(item.text);btn.custom_minimum_size.y=48
		_ticket_button(btn,"reply")
	var name_tag:=_label(str(data.speaker),17,GOLD,true);name_tag.name="FloatingSpeaker";name_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var line:=_label(str(data.body),21 if compact else 25,PAPER,true);line.name="FloatingDialogue";line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_halo(name_tag,6);_subtitle_halo(line,7)
	bottom.add_child(name_tag);bottom.add_child(line)
	var token:=name_tag.text+":"+line.text
	if subtitle_reveal_key!=token:
		_ink_in(name_tag);_ink_in(line)
	subtitle_reveal_key=token
