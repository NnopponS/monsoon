extends CanvasLayer
signal selected(code:String)
signal interact
signal pause_requested
var pause_button:=Button.new()
var th := true
var root := Control.new()
var hud := MarginContainer.new()
var quest := Label.new()
var prompt := Button.new()
var caption := Label.new()
var chapter := Label.new()
var frame := VBoxContainer.new()
var panel := PanelContainer.new()
var stack := BoxContainer.new()
var reading := VBoxContainer.new()
var folio := BoxContainer.new()
var actions := VBoxContainer.new()
var decision_label := Label.new()
var dim := ColorRect.new()
var eyebrow := Label.new()
var title := Label.new()
var body := Label.new()
var buttons := GridContainer.new()
var buttons_scroll := ScrollContainer.new()
var source_copy := ""
var dot := Control.new()
var falloff := TextureRect.new()
var field_falloff := TextureRect.new()
var fade_in:GradientTexture2D
var fade_out:GradientTexture2D
const HUD_BONE:=Color("#f7edd7")
const HUD_HONEY:=Color("#e0ae72")
const HUD_QUIET:=Color("#c6c8be")
var compact_fight_prompt:=false
var touch_hud_active:=false
var large_subtitles:=false
var caption_age := 0.0
var modal := false
var active_style := ""
var reduced_motion := false
var front_tween: Tween
var front_left: GradientTexture2D
var front_ground: GradientTexture2D
var control_legend:=HBoxContainer.new()
var brand_logo:=TextureRect.new()
var speaker_portrait:=TextureRect.new()
var portrait_cache:Dictionary={}
var _font_display:Font
var _font_body:Font
var _font_mono:Font
var title_weather:=ColorRect.new()
var rain_material:=ShaderMaterial.new()
const BRAND_LOGO=preload("res://assets/ch1_menu/monsoon-logo.png")
const PAPER_HIGHLIGHT=preload("res://assets/ch1_menu/selected-paper.svg")
const COVER_RAIN=preload("res://assets/ch1_menu/cover_rain.gdshader")
var legend_density:=-1
var legend_th:=false
var legend_sig:=""
var input_cfg_ref=null
const FRONT := ["cover","online","pause","settings","controls","restart_confirm"]

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_font_display = load("res://assets/fonts/Norasi-Bold.ttf") if ResourceLoader.exists("res://assets/fonts/Norasi-Bold.ttf") else load("res://assets/fonts/Waree.ttf")
	_font_body = load("res://assets/fonts/Laksaman.ttf") if ResourceLoader.exists("res://assets/fonts/Laksaman.ttf") else load("res://assets/fonts/Waree.ttf")
	_font_mono = load("res://assets/fonts/TlwgTypewriter.ttf") if ResourceLoader.exists("res://assets/fonts/TlwgTypewriter.ttf") else load("res://assets/fonts/Waree.ttf")
	var theme := Theme.new()
	theme.default_font = _font_body
	theme.default_font_size=19
	root.theme=theme
	rain_material.shader=COVER_RAIN
	title_weather.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_weather.material=rain_material
	root.add_child(title_weather)
	title_weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_weather.hide()
	fade_in=light_falloff(false)
	fade_out=light_falloff(true)
	front_left=menu_gradient(true)
	front_ground=menu_gradient(false)
	field_falloff.mouse_filter=Control.MOUSE_FILTER_IGNORE
	field_falloff.texture=fade_out
	field_falloff.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(field_falloff)
	field_falloff.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	field_falloff.offset_bottom=114
	root.add_child(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.position=Vector2(24,21)
	var item:=HBoxContainer.new()
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	item.add_theme_constant_override("separation",11)
	hud.add_child(item)
	var mark:=Control.new()
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mark.custom_minimum_size=Vector2(11,0)
	mark.draw.connect(func():draw_index_mark(mark))
	item.add_child(mark)
	var col:=VBoxContainer.new()
	col.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation",2)
	item.add_child(col)
	col.add_child(chapter)
	col.add_child(quest)
	label_style(chapter,13,HUD_HONEY)
	label_style(quest,18,HUD_BONE)
	root.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.draw.connect(func():
		dot.draw_circle(Vector2(0,1),2.2,Color(0.02,0.025,0.02,0.6),true,-1.0,true)
		dot.draw_circle(Vector2.ZERO,1.4,Color(0.95,0.91,0.8,0.86),true,-1.0,true))
	root.add_child(prompt)
	prompt.focus_mode=Control.FOCUS_NONE
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-205; prompt.offset_right=205; prompt.offset_top=-84; prompt.offset_bottom=-30
	button_style(prompt,false)
	tool_key_style(prompt,false)
	prompt.pressed.connect(func(): interact.emit())
	root.add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left=-55;pause_button.offset_right=-11
	pause_button.offset_top=10;pause_button.offset_bottom=54
	button_style(pause_button,false)
	tool_key_style(pause_button,true)
	pause_button.draw.connect(func():
		var c:=pause_button.size*0.5
		for dx in [-3.0,3.0]:
			pause_button.draw_line(c+Vector2(dx,-5),c+Vector2(dx,5),HUD_BONE,2.0,true))
	pause_button.pressed.connect(func():pause_requested.emit())
	root.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left=220; caption.offset_right=-310; caption.offset_top=-138; caption.offset_bottom=-66
	caption.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	caption.grow_vertical=Control.GROW_DIRECTION_BEGIN
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color(0.03, 0.06, 0.07, 0.74)
	cap_sb.set_corner_radius_all(6)
	cap_sb.content_margin_left = 14
	cap_sb.content_margin_right = 14
	cap_sb.content_margin_top = 5
	cap_sb.content_margin_bottom = 5
	caption.add_theme_stylebox_override("normal", cap_sb)
	label_style(caption,18,Color.WHITE)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color(0,0,0,0)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	falloff.name="CinemaFalloff"
	falloff.mouse_filter=Control.MOUSE_FILTER_IGNORE
	falloff.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(falloff)
	root.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.alignment=BoxContainer.ALIGNMENT_CENTER
	panel.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	frame.add_child(panel)
	panel.add_theme_stylebox_override("panel",paper_style(Color("#192a29"),true))
	panel.add_child(stack)
	stack.add_theme_constant_override("separation",11)
	stack.add_child(reading);stack.add_child(actions)
	reading.add_child(brand_logo)
	brand_logo.texture=BRAND_LOGO
	brand_logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	brand_logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	brand_logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_logo.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	brand_logo.hide()
	reading.add_child(folio)
	speaker_portrait.custom_minimum_size=Vector2(66,66)
	speaker_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	speaker_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	speaker_portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
	speaker_portrait.hide()
	folio.add_child(eyebrow);folio.add_child(title)
	var body_row:=HBoxContainer.new()
	body_row.name="BodyRow"
	body_row.add_theme_constant_override("separation",10)
	body_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body_row.add_child(speaker_portrait)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body_row.add_child(body)
	reading.add_child(body_row)
	reading.add_child(control_legend)
	control_legend.hide()
	panel.resized.connect(align_rail)
	panel.draw.connect(draw_front_register)
	body.draw.connect(add_folio_corner)
	actions.add_child(decision_label);actions.add_child(buttons_scroll)
	buttons_scroll.add_child(buttons)
	buttons.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	buttons_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	# focus-aware scrolling: keyboard/controller/touch focus always stays visible,
	# so a small screen never strands the last choices below the frame
	buttons_scroll.follow_focus=true
	label_style(decision_label,16,Color("#bfd0c9"))
	decision_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	reading.add_theme_constant_override("separation",1)
	actions.add_theme_constant_override("separation",2)
	label_style(eyebrow,15,Color("#dbb58a")); label_style(title,29,Color("#fff3d9")); label_style(body,19,Color("#deded0"))
	eyebrow.add_theme_font_override("font",_font_mono)
	title.add_theme_font_override("font",_font_display)
	body.add_theme_font_override("font",_font_body)
	for lab in [eyebrow,title,body]:
		lab.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	buttons.add_theme_constant_override("h_separation",6)
	buttons.add_theme_constant_override("v_separation",5)
	get_viewport().size_changed.connect(layout_active)
	fit(); clear_modal()

func set_speaker_portrait(char_id:String):
	if char_id=="":
		speaker_portrait.texture=null
		speaker_portrait.hide()
		return
	var tex:Texture2D=portrait_cache.get(char_id,null)
	if tex==null:
		var path:="res://assets/ui/portraits/%s.png"%char_id
		if not ResourceLoader.exists(path):
			path="res://assets/ui/portraits/villager.png"
		if ResourceLoader.exists(path):
			tex=load(path)
			portrait_cache[char_id]=tex
	speaker_portrait.texture=tex
	var area:=root.get_viewport_rect().size
	speaker_portrait.visible=(tex!=null and area.x>=640 and area.y>=520)

func clamp_button_scroll():
	var area:=root.get_viewport_rect().size
	var content_h:float=buttons.get_combined_minimum_size().y
	var avail:float=maxf(96.0,area.y-272.0)
	var pad_h:float=2.0 if active_style=="tune" else 8.0
	buttons_scroll.custom_minimum_size.y=minf(content_h+pad_h,avail)

func set_subtitle_layout(touch_on: bool) -> void:
	if touch_hud_active != touch_on:
		touch_hud_active = touch_on
		fit()

func _layout_caption_and_prompt() -> void:
	var area := root.get_viewport_rect().size
	var narrow := area.x < 640.0
	var compact_h := area.y <= 450.0 and not narrow
	var sub_bump := 3 if large_subtitles else 0
	if touch_hud_active:
		# Mobile touch controls occupy bottom-left & bottom-right: float subtitles in upper-center clear of party_strip
		caption.anchor_left = 0.0; caption.anchor_right = 1.0
		caption.anchor_top = 0.0; caption.anchor_bottom = 0.0
		if narrow:
			caption.offset_left = 14.0; caption.offset_right = -14.0
			caption.offset_top = 122.0; caption.offset_bottom = 204.0 if large_subtitles else 192.0
		else:
			caption.offset_left = 220.0; caption.offset_right = -260.0
			caption.offset_top = 74.0; caption.offset_bottom = 142.0 if large_subtitles else 132.0
		caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		caption.grow_vertical = Control.GROW_DIRECTION_END
		caption.add_theme_font_size_override("font_size", 15 + sub_bump)
	else:
		caption.anchor_left = 0.0; caption.anchor_right = 1.0
		caption.anchor_top = 1.0; caption.anchor_bottom = 1.0
		var safe_l := 14.0 if narrow else (24.0 if compact_h else 220.0)
		var safe_r := 14.0 if narrow else (256.0 if compact_h else 310.0)
		var bot_y := -96.0 if narrow else (-54.0 if compact_h else -66.0)
		var top_y := (-186.0 if narrow else (-128.0 if compact_h else -152.0)) if large_subtitles else (-172.0 if narrow else (-114.0 if compact_h else -138.0))
		caption.offset_left = safe_l; caption.offset_right = -safe_r
		caption.offset_top = top_y; caption.offset_bottom = bot_y
		caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
		caption.add_theme_font_size_override("font_size", (15 if (narrow or compact_h) else 18) + sub_bump)
	if not compact_fight_prompt:
		prompt.anchor_left = 0.0; prompt.anchor_right = 0.0
		prompt.anchor_top = 1.0; prompt.anchor_bottom = 1.0
		var p_safe_l := 16.0 if narrow else (24.0 if compact_h else 220.0)
		var p_safe_r := 16.0 if narrow else (256.0 if compact_h else 310.0)
		var safe_w := maxf(140.0, area.x - p_safe_l - p_safe_r)
		var half := minf(170.0, (safe_w - 16.0) * 0.5)
		var cx := p_safe_l + safe_w * 0.5
		var ph := 44.0 if DisplayServer.is_touchscreen_available() else 38.0
		prompt.offset_left = cx - half; prompt.offset_right = cx + half
		prompt.offset_bottom = -10.0; prompt.offset_top = -(10.0 + ph)

func fit():
	var area:=root.get_viewport_rect().size
	stack.custom_minimum_size.x=minf(620.0,maxf(232.0,area.x-86.0))
	quest.custom_minimum_size.x=minf(560.0,maxf(155.0,area.x-125.0))
	# the button list takes the space left after the sheet chrome, but never more
	# than its content needs: short sheets stay compact, long ones scroll
	clamp_button_scroll()
	quest.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label_style(quest,17 if area.x<480 else 18,HUD_BONE)
	hud.position=Vector2(16 if area.x<480 else 24,18 if area.x<480 else 21)
	_layout_caption_and_prompt()

# Keep the sweep and the walker's feet visible. A touch device still uses the
# ordinary 44+ px field button; desktop gets one quiet line below the objective.
func combat_prompt_mode(active:bool):
	var compact:=active and not DisplayServer.is_touchscreen_available()
	if compact!=compact_fight_prompt:
		compact_fight_prompt=compact
		if compact:
			prompt.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
			prompt.custom_minimum_size.y=26
			prompt.alignment=HORIZONTAL_ALIGNMENT_LEFT
			var clear:=StyleBoxEmpty.new()
			for state in ["normal","hover","pressed","focus"]:prompt.add_theme_stylebox_override(state,clear)
			prompt.add_theme_color_override("font_shadow_color",Color(0.01,0.015,0.012,.95))
			prompt.add_theme_constant_override("shadow_offset_y",2)
		else:
			prompt.mouse_filter=Control.MOUSE_FILTER_STOP
			button_style(prompt,false);tool_key_style(prompt,false);fit()
	if compact:
		var quest_rect:=quest.get_global_rect()
		prompt.position=Vector2(quest_rect.position.x,quest_rect.end.y+2)
		prompt.size=Vector2(maxf(120,minf(480,root.size.x-prompt.position.x-12)),30)

var inv_box:VBoxContainer=null
var inv_items:Dictionary={}

func add_inventory(id:String,label:String):
	if inv_items.has(id):return
	if inv_box==null:
		inv_box=VBoxContainer.new()
		inv_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
		inv_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		inv_box.offset_right=-14;inv_box.offset_left=-210;inv_box.offset_top=60;inv_box.offset_bottom=260
		inv_box.add_theme_constant_override("separation",2)
		root.add_child(inv_box)
	var row:=Label.new()
	row.text="◈ "+label
	row.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	label_style(row,12,Color("#d8c99b"))
	inv_box.add_child(row)
	inv_items[id]=row

func remove_inventory(id:String):
	if not inv_items.has(id):return
	inv_items[id].queue_free()
	inv_items.erase(id)

func label_style(l:Label,n:int,c:Color):
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",c)
	l.add_theme_color_override("font_shadow_color",Color(0.028,0.046,0.04,0.93))
	l.add_theme_constant_override("shadow_offset_y",2)

func paper_style(c:Color,large:bool)->StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=c
	b.border_color=Color("#ba9065" if large else "#667575")
	b.border_width_left=4 if large else 2
	b.content_margin_left=24 if large else 13
	b.content_margin_right=24 if large else 13
	b.content_margin_top=18 if large else 6
	b.content_margin_bottom=18 if large else 6
	return b

func button_style(b:Button,align_left:bool):
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT if align_left else HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_stylebox_override("normal",paper_style(Color("#30413e"),false))
	b.add_theme_stylebox_override("hover",paper_style(Color("#51604f"),false))
	b.add_theme_stylebox_override("pressed",paper_style(Color("#605545"),false))
	var ring:=StyleBoxFlat.new()
	ring.draw_center=false
	ring.set_border_width_all(2)
	ring.border_color=Color("#ffe5a3")
	b.add_theme_stylebox_override("focus",ring)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",17)
	b.custom_minimum_size.y=44
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_color_override("font_color",Color("#fff6dc"))
	b.add_theme_color_override("font_hover_color",Color.WHITE)

func pair(a:String,b:String)->String: return str(WRAPPED_TH.get(a,a)) if th else b

func show_sheet(kicker:String,heading:String,copy:String,opts:Array):
	modal=true
	show_title_weather(false)
	pause_button.hide();field_falloff.hide();dim.show();falloff.show();frame.show();hud.hide();prompt.hide();dot.hide();caption.hide()
	eyebrow.text=kicker;title.text=heading;body.text=copy;source_copy=copy
	while buttons.get_child_count()>0:
		var old:=buttons.get_child(0)
		buttons.remove_child(old)
		old.queue_free()
	for opt in opts:
		var b:=Button.new()
		b.text=opt[1];button_style(b,true)
		b.set_meta("choice",opt[0])
		b.set_meta("has_value",opt.size()>2)
		b.set_meta("value_step",opt[3] if opt.size()>3 else -1)
		buttons.add_child(b)
		if opt.size()>2:
			var value:=Label.new()
			value.name="CurrentValue"
			value.text=opt[2]
			b.tooltip_text=b.text+": "+value.text
			b.add_child(value)
			value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			value.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			value.offset_right=-37
			label_style(value,17,HUD_HONEY)
		b.draw.connect(func():draw_choice_mark(b))
		b.focus_entered.connect(b.queue_redraw)
		b.focus_exited.connect(b.queue_redraw)
		b.mouse_entered.connect(func():
			if active_style=="cover":b.grab_focus()
			b.queue_redraw())
		b.mouse_exited.connect(b.queue_redraw)
		b.pressed.connect(func(): selected.emit(opt[0]))
	var opts_nodes:=buttons.get_children()
	for i in opts_nodes.size():
		var b:Button=opts_nodes[i]
		var earlier=b.get_path_to(opts_nodes[posmod(i-1,opts_nodes.size())])
		var later=b.get_path_to(opts_nodes[(i+1)%opts_nodes.size()])
		b.focus_previous=earlier;b.focus_next=later
		b.focus_neighbor_top=earlier;b.focus_neighbor_bottom=later
		b.focus_neighbor_left=earlier;b.focus_neighbor_right=later
	if not opts_nodes.is_empty():opts_nodes[0].grab_focus()
	clamp_button_scroll()

func focus_choice(code:String):
	for b in buttons.get_children():
		if b.get_meta("choice")==code:b.grab_focus();return

func show_title_weather(visible_in_menu:bool):
	title_weather.visible=visible_in_menu
	rain_material.set_shader_parameter("reduced_motion",reduced_motion)

func clear_modal():
	show_title_weather(false)
	brand_logo.hide()
	speaker_portrait.hide()
	modal=false
	active_style=""
	if front_tween:front_tween.kill()
	panel.modulate=Color.WHITE
	pause_button.text=""
	pause_button.tooltip_text="พักเกม" if th else "Pause game"
	pause_button.visible=DisplayServer.is_touchscreen_available()
	dim.hide(); falloff.hide(); frame.hide(); field_falloff.show(); hud.show(); dot.show(); prompt.hide()
	if caption_age>0: caption.show()

var say_queue:Array=[]

func say(line:String):
	# consecutive says must not erase each other: the second line of a pair
	# (the parenthetical hint, the family voice) is exactly what players need.
	# queue up to 3 behind the live caption; a flood keeps only the freshest.
	if caption.visible and caption_age>0.4:
		say_queue.append(line)
		if say_queue.size()>3: say_queue.pop_front()
		return
	caption.text=line
	caption_age=4.5
	caption.visible=not modal

func _process(dt):
	if modal:return
	caption_age-=dt
	if caption_age<=0:
		if say_queue.size()>0:
			caption.text=say_queue.pop_front()
			caption_age=4.5
			caption.visible=true
		else: caption.hide()

func layout_active():
	if active_style!="":visual_mode(active_style)
	else:fit()

# These panels are placed against a screen edge. The unchanged camera composition
# reads panel.get_global_rect() to frame Mali's face or the open ledger in free space.
func flat_stock(fill:Color,l:float,r:float,t:float,b:float)->StyleBoxFlat:
	var stock:=StyleBoxFlat.new()
	stock.bg_color=fill
	stock.content_margin_left=l;stock.content_margin_right=r
	stock.content_margin_top=t;stock.content_margin_bottom=b
	return stock

# Wrap metrics on a multilingual label can change in a later container pass.
# Keep the bottom edge pinned during that same resize, not one frame later.
func align_rail():
	if active_style=="":return
	if active_style not in ["tune","pause","settings","controls","restart_confirm"]:
		panel.position.y=clampf(frame.size.y-panel.size.y,0.0,maxf(0.0,frame.size.y-panel.size.y))
	position_falloff()

func refit_rail():
	if active_style!="" and active_style not in FRONT:
		clamp_button_scroll()
	align_rail()

func light_falloff(top:bool)->GradientTexture2D:
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.0,0.22,0.58,1.0])
	# Dim through natural-looking darkness; never color-wash the whole shot.
	var colors:=PackedColorArray([Color(0.013,0.017,0.015,0.0),Color(0.013,0.017,0.015,0.36),Color(0.013,0.017,0.015,0.79),Color(0.013,0.017,0.015,0.97)])
	if top:
		colors=PackedColorArray([Color(0.013,0.017,0.015,0.92),Color(0.013,0.017,0.015,0.80),Color(0.013,0.017,0.015,0.48),Color(0.013,0.017,0.015,0.0)])
	g.colors=colors
	var t:=GradientTexture2D.new()
	t.width=4;t.height=256;t.gradient=g
	t.fill_to=Vector2(0,1)
	return t

func position_falloff():
	var area:=root.get_viewport_rect().size
	if active_style in FRONT:
		var portrait:=area.x<area.y
		falloff.texture=front_ground if portrait else front_left
		var depth:=minf(area.y,maxf(218.0,panel.size.y+(146.0 if active_style=="settings" else 112.0)))
		falloff.position=Vector2(0,area.y-depth) if portrait else Vector2.ZERO
		falloff.size=Vector2(area.x,depth) if portrait else Vector2(minf(area.x,panel.size.x+245),area.y)
		return
	falloff.texture=fade_out if active_style=="tune" else fade_in
	if active_style=="tune":
		falloff.position=Vector2.ZERO
		falloff.size=Vector2(area.x,panel.size.y+72)
	elif active_style=="pause":
		falloff.position=Vector2(0, maxf(0.0,area.y*0.5-panel.size.y*0.5-95.0))
		falloff.size=Vector2(area.x,area.y-falloff.position.y)
	else:
		var bleed:=92.0 if area.y<550 else 130.0
		if active_style in ["cover","done"]:bleed*=1.20
		falloff.position=Vector2(0,maxf(0.0,area.y-panel.size.y-bleed))
		falloff.size=Vector2(area.x,area.y-falloff.position.y)

func tool_key_style(b:Button,is_pause:bool):
	var fill:=Color(0.02,0.032,0.029,0.74 if is_pause else 0.84)
	b.alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_stylebox_override("normal",flat_stock(fill,5,5,0,0))
	b.add_theme_stylebox_override("hover",flat_stock(Color(0.10,0.13,0.10,0.95),5,5,0,0))
	b.add_theme_stylebox_override("pressed",flat_stock(Color(0.19,0.19,0.14,0.97),5,5,0,0))
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",HUD_BONE)
	b.add_theme_color_override("font_pressed_color",HUD_BONE)

func draw_index_mark(mark:Control):
	# The mark is an abstract survey pin, not a second objective indicator.
	mark.draw_polyline(PackedVector2Array([Vector2(5,9),Vector2(9,13),Vector2(5,17),Vector2(1,13),Vector2(5,9)]),HUD_HONEY,1.5,true)
	mark.draw_line(Vector2(5,23),Vector2(5,maxf(24,mark.size.y-4)),Color(0.80,0.60,0.36,0.53),1,true)

func draw_choice_mark(b:Button):
	var c:=b.size*0.5
	var active:=b.has_focus() or b.is_hovered()
	if active_style in FRONT:
		draw_menu_choice(b,active)
		return
	if active_style=="tune":
		if str(b.get_meta("choice")).begins_with("band"):
			var n:=str(b.get_meta("choice")).right(1).to_int()
			for i in n:
				var x:=c.x+(i-(n-1)*0.5)*6.0
				b.draw_line(Vector2(x,c.y+10),Vector2(x,c.y+15),HUD_HONEY if active else HUD_QUIET,1.5,true)
		else:
			var ink:=HUD_HONEY if active else HUD_QUIET
			b.draw_polyline(PackedVector2Array([Vector2(5,c.y),Vector2(9,c.y+4),Vector2(13,c.y)]),ink,1.4,true)
		return
	if active:
		b.draw_colored_polygon(PackedVector2Array([Vector2(5,c.y-5),Vector2(12,c.y),Vector2(5,c.y+5)]),HUD_HONEY)
	else:
		b.draw_line(Vector2(5,c.y),Vector2(10,c.y),Color(0.78,0.78,0.72,0.65),1,true)

func add_folio_corner():
	if active_style not in ["ledger","notice","crate"]:return
	var at:=body.size
	body.draw_colored_polygon(PackedVector2Array([Vector2(at.x-10,at.y),at-Vector2(0,10),at]),Color("#ae9e7b"))

func chapter_choice(b:Button,secondary:bool,tune:bool,compact:bool):
	var dialog:=active_style in ["talk","ask","shutter"]
	var fill:=0.0 if dialog or secondary else (0.11 if tune else 0.055)
	var base:=flat_stock(Color(0.78,0.71,0.55,fill),(20 if secondary else 5) if tune else 21,5 if tune else 8,0,9 if tune and not secondary else 0)
	b.add_theme_stylebox_override("normal",base)
	var hover:=base.duplicate() as StyleBoxFlat
	hover.bg_color=Color(0.92,0.79,0.59,0.16)
	b.add_theme_stylebox_override("hover",hover)
	var pressed:=base.duplicate() as StyleBoxFlat
	pressed.bg_color=Color(0.92,0.79,0.59,0.24)
	b.add_theme_stylebox_override("pressed",pressed)
	var focus:=flat_stock(Color.TRANSPARENT,0,0,0,0)
	focus.draw_center=false
	focus.border_width_bottom=1
	focus.border_color=HUD_HONEY
	b.add_theme_stylebox_override("focus",focus)
	b.add_theme_color_override("font_color",HUD_QUIET if secondary else HUD_BONE)
	b.add_theme_color_override("font_focus_color",Color("#fff8e8"))
	b.add_theme_color_override("font_pressed_color",Color("#fff8e8"))
	b.add_theme_font_size_override("font_size",16 if compact else 17)
	b.alignment=HORIZONTAL_ALIGNMENT_CENTER if tune else HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size=Vector2(44,44)
	b.autowrap_mode=TextServer.AUTOWRAP_OFF if tune else TextServer.AUTOWRAP_WORD_SMART
	b.queue_redraw()

func visual_mode(id:String):
	var previous:=active_style
	active_style=id
	brand_logo.visible=id=="cover"
	if id not in FRONT:
		if front_tween:front_tween.kill()
		panel.modulate=Color.WHITE
	var area:=root.get_viewport_rect().size
	var portrait:=area.x<area.y
	var compact:=area.y<=550 or portrait
	var tune:=id=="tune"
	var latch:=id=="shutter"
	var dialog:=id in ["talk","ask"]
	var record:=id in ["ledger","notice","crate"]
	var doc:=record or id=="compare"
	var menu:=id in FRONT or id=="done"
	var across:=not portrait and not tune and not menu
	fit()
	stack.vertical=not across
	stack.add_theme_constant_override("separation",16 if across else (1 if tune else 6))
	folio.vertical=not (record and across)
	folio.add_theme_constant_override("separation",5 if not folio.vertical else 0)
	if not folio.vertical:
		folio.move_child(title,0)
		title.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		title.autowrap_mode=TextServer.AUTOWRAP_OFF
		eyebrow.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		eyebrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	else:
		folio.move_child(eyebrow,0)
		title.size_flags_horizontal=Control.SIZE_FILL
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		eyebrow.size_flags_horizontal=Control.SIZE_FILL
	reading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.size_flags_vertical=Control.SIZE_SHRINK_CENTER if across else Control.SIZE_FILL
	var width:=minf(area.x-(24 if portrait else 32),980 if not menu else 530)
	if tune:width=minf(width,445 if not portrait else 365)
	if latch:width=minf(width,540.0)
	# A discrete rail, not a second full-screen dim or a centered application modal.
	var title_card:=id in ["cover","done"] and not portrait
	frame.offset_left=clampf(area.x*0.08,32.0,106.0) if title_card else 0.0
	frame.offset_right=0
	frame.offset_top=(4 if compact else 8) if tune else 0
	frame.offset_bottom=0 if tune or id=="pause" else (-18 if menu else (-16 if portrait else -10))
	frame.alignment=BoxContainer.ALIGNMENT_BEGIN if tune else (BoxContainer.ALIGNMENT_CENTER if id=="pause" else BoxContainer.ALIGNMENT_END)
	panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN if title_card else Control.SIZE_SHRINK_CENTER
	if id=="talk" or id=="ask" or id=="decide":
		set_speaker_portrait("mali")
	elif id!="p00":
		set_speaker_portrait("")
	var padding:=10.0 if compact else 14.0
	var pad_y:=2 if tune and compact else (4 if compact else 7)
	var stock:=flat_stock(Color.TRANSPARENT,padding,padding,pad_y,pad_y)
	panel.add_theme_stylebox_override("panel",stock)
	dim.color=Color(0.0,0.009,0.006,0.40 if id=="pause" else 0.04 if menu else 0.0)
	stack.custom_minimum_size.x=width-2*padding
	var inner:=stack.custom_minimum_size.x
	# Explicit columns provide stable wrapping before queued Godot container sorting.
	reading.custom_minimum_size.x=floorf((inner-16)*(0.62 if id=="ask" else 0.56)) if across else 0.0
	actions.custom_minimum_size.x=inner-16-reading.custom_minimum_size.x if across else 0.0
	eyebrow.visible=tune or doc or menu
	title.visible=not tune
	body.visible=not latch
	control_legend.hide()
	decision_label.visible=doc
	decision_label.text=("ข้อสรุปของต้น" if th else "Ton’s reading") if doc else ""
	eyebrow.add_theme_font_size_override("font_size",(18 if compact else 21) if tune else 15)
	var title_size:=(28 if compact else 36) if id in ["cover","done"] else (23 if id=="pause" else (18 if compact else 21))
	if dialog:title_size=14 if compact else 15
	title.add_theme_font_size_override("font_size",title_size)
	var body_size:=16 if compact else 18
	if dialog:body_size=17 if compact else 21
	if tune:body_size=16
	body.add_theme_font_size_override("font_size",body_size)
	for l in [eyebrow,title,body,decision_label]:
		l.add_theme_color_override("font_shadow_color",Color(0.01,0.015,0.012,0.9))
		l.add_theme_constant_override("shadow_offset_y",2)
	eyebrow.add_theme_color_override("font_color",HUD_BONE if tune else HUD_HONEY)
	title.add_theme_color_override("font_color",HUD_BONE if menu or doc else HUD_HONEY)
	body.add_theme_color_override("font_color",Color("#202822") if record else HUD_BONE)
	if record:body.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	body.add_theme_constant_override("line_spacing",-4 if compact else -3)
	body.text=source_copy
	# Only the transcription itself sits on paper. Actions and deduction feedback
	# cannot be mistaken for part of the original record.
	var original:=flat_stock(Color("#dacbad"),12,12,4,5) if record else flat_stock(Color.TRANSPARENT,0,0,0,0)
	if record:
		original.border_width_left=3
		original.border_color=Color("#8f5143")
	var parts:=source_copy.split("\n\n",true,1)
	if doc and parts.size()>1:
		body.text=parts[0]
		decision_label.text=parts[1]
	body.add_theme_stylebox_override("normal",original)
	buttons.columns=3 if tune else (2 if latch and portrait else 1)
	if latch:title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	else:title.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	buttons.add_theme_constant_override("v_separation",1 if compact else 3)
	buttons.add_theme_constant_override("h_separation",4)
	for b in buttons.get_children():
		var code:String=b.get_meta("choice")
		chapter_choice(b,code=="leave" and id!="pause",tune,compact)
		if tune and code.begins_with("band"):b.text=code.right(1)+(" ครั้ง" if th else (" knock" if code=="band1" else " knocks"))
		if tune and code=="leave":
			b.text="เก็บเครื่อง" if th else "Lower recorder"
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	if tune:
		var pos:=parts[0].rfind("   ")
		var progress:=parts[0].substr(pos+3) if pos>=0 else ""
		var note:="นับเสียงเคาะ · ตอบแล้ว" if th else "Count the knocks · Answered"
		if parts.size()>1:note="คลื่นขาด · เริ่มนับใหม่" if th else "Signal lost · Start again"
		body.text=note+"  "+progress
	if id in FRONT:layout_front(id,area,previous)
	clamp_button_scroll()
	body.queue_redraw()
	panel.queue_redraw()
	position_falloff()
	refit_rail.call_deferred()

# The front end leaves the real scene in frame. The printed register, scale ticks
# and reed-shaped focus marker borrow their shapes from the game's recorder.
func menu_gradient(horizontal:bool)->GradientTexture2D:
	var g:=Gradient.new()
	if horizontal:
		g.offsets=PackedFloat32Array([0.0,0.35,0.62,0.84,1.0])
		g.colors=PackedColorArray([Color("#080d0d"),Color(0.035,0.057,0.055,0.97),Color(0.035,0.057,0.055,0.78),Color(0.035,0.057,0.055,0.20),Color(0.035,0.057,0.055,0)])
	else:
		g.offsets=PackedFloat32Array([0,0.22,0.47,1])
		g.colors=PackedColorArray([Color(0.035,0.057,0.055,0),Color(0.035,0.057,0.055,0.82),Color(0.035,0.057,0.055,0.96),Color("#080d0d")])
	var tex:=GradientTexture2D.new()
	tex.width=256 if horizontal else 4
	tex.height=4 if horizontal else 256
	tex.fill_to=Vector2(1,0) if horizontal else Vector2(0,1)
	tex.gradient=g
	return tex

func layout_front(id:String,area:Vector2,previous:String):
	var portrait:=area.x<area.y
	var short:=area.y<=520
	var mast:=id=="cover"
	var online_page:=id=="online"
	var sets:=id=="settings"
	var confirm:=id=="restart_confirm"
	var inset:=18.0 if portrait or short else clampf(area.x*0.058,32,90)
	var width:=minf(area.x-inset*2, (410.0 if short else 486.0) if sets else (430.0 if mast or online_page else 464.0))
	frame.offset_left=inset;frame.offset_right=-inset
	frame.offset_top=0;frame.offset_bottom=-(16.0 if short else 28.0)
	frame.alignment=BoxContainer.ALIGNMENT_END if portrait or (mast and short) else BoxContainer.ALIGNMENT_CENTER
	if mast and portrait:frame.offset_bottom=-36.0
	if mast:
		var logo_width:=minf(width-18.0,228.0 if portrait else (202.0 if short else 292.0))
		brand_logo.custom_minimum_size=Vector2(logo_width,logo_width*float(BRAND_LOGO.get_height())/float(BRAND_LOGO.get_width()))
	panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	stack.custom_minimum_size.x=width-18.0
	panel.add_theme_stylebox_override("panel",flat_stock(Color.TRANSPARENT,9,9,11,5))
	reading.add_theme_constant_override("separation",0 if short else 4)
	stack.add_theme_constant_override("separation",2 if short else (15 if mast else 12))
	var front_title:= (39 if portrait else (42 if short else 63)) if mast else (31 if short or portrait else 42)
	title.add_theme_font_size_override("font_size",front_title)
	title.add_theme_constant_override("line_spacing",(-16 if not short and not portrait else -12) if mast else -3)
	eyebrow.visible=true
	eyebrow.add_theme_color_override("font_color",HUD_HONEY)
	eyebrow.add_theme_font_size_override("font_size",14 if short or portrait else 17)
	if mast:title.add_theme_color_override("font_color",Color("#ebd8b5"))
	body.visible=not source_copy.is_empty()
	body.add_theme_font_size_override("font_size",16 if short or portrait else 19)
	body.add_theme_color_override("font_color",HUD_QUIET)
	body.add_theme_constant_override("line_spacing",1 if id=="controls" else -2)
	if id=="controls":
		show_controls_legend(short or portrait)
	if mast:
		body.add_theme_constant_override("line_spacing",1)
	buttons.add_theme_constant_override("v_separation",1 if short else 3)
	for b in buttons.get_children():
		var code:String=b.get_meta("choice")
		var primary:=code in ["begin","leave"]
		var danger:=code=="restart"
		var value:Label=b.get_node_or_null("CurrentValue")
		var text_right:=142.0 if value else 34.0
		var base:=flat_stock(Color(0.28,0.29,0.22,0.095 if primary else 0.0),30,text_right,0,0)
		var over:=base.duplicate() as StyleBoxFlat
		over.bg_color=Color(0.39,0.36,0.23,0.23)
		var down:=over.duplicate() as StyleBoxFlat
		down.bg_color=Color(0.52,0.38,0.22,0.26)
		var ring:=base.duplicate() as StyleBoxFlat
		ring.draw_center=false
		ring.border_width_left=2;ring.border_color=HUD_HONEY
		b.add_theme_stylebox_override("normal",base)
		b.add_theme_stylebox_override("hover",over)
		b.add_theme_stylebox_override("pressed",down)
		b.add_theme_stylebox_override("focus",ring)
		b.add_theme_color_override("font_color",Color("#f2ae8d") if danger else (HUD_BONE if primary or value else HUD_QUIET))
		b.add_theme_color_override("font_focus_color",HUD_BONE)
		b.add_theme_font_size_override("font_size",20 if primary and not short else (16 if short or portrait else 19))
		b.custom_minimum_size=Vector2(44,44 if short or portrait else (52 if primary else 46))
		if mast:
			var plain:=flat_stock(Color.TRANSPARENT,43,16,0,0)
			var paper:=StyleBoxTexture.new()
			paper.texture=PAPER_HIGHLIGHT
			paper.content_margin_left=43
			paper.content_margin_right=16
			paper.content_margin_top=0
			paper.content_margin_bottom=0
			b.add_theme_stylebox_override("normal",plain)
			for variant in ["hover","pressed","focus","hover_pressed"]:
				b.add_theme_stylebox_override(variant,paper)
			for variant in ["font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
				b.add_theme_color_override(variant,Color("#1a1510"))
			b.add_theme_color_override("font_color",Color("#e9ddc0"))
			b.add_theme_font_size_override("font_size",19 if short or portrait else 23)
		if value:
			value.add_theme_font_size_override("font_size",16 if short or portrait else 18)
			value.offset_right=-55.0 if b.get_meta("value_step")>=0 else -32.0
		b.queue_redraw()
	var entering:=previous!=id
	if entering:
		if front_tween:front_tween.kill()
		panel.modulate=Color.WHITE
		if not reduced_motion:
			panel.modulate.a=0.55
			front_tween=create_tween()
			front_tween.tween_property(panel,"modulate:a",1.0,0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if reduced_motion and front_tween:
		front_tween.kill()
		panel.modulate=Color.WHITE

func invalidate_controls_legend():
	legend_sig=""
	legend_density=-1

func show_controls_legend(compact:bool):
	var fam:="xbox"
	var i_lbl:="A"
	var p_lbl:="Start"
	var w_lbl:="RB"
	var m_lbl:="View"
	if input_cfg_ref!=null:
		fam=input_cfg_ref.resolved_family()
		i_lbl=input_cfg_ref.token_label(input_cfg_ref.binding_of("interact"),fam)
		p_lbl=input_cfg_ref.token_label(input_cfg_ref.binding_of("pause"),fam)
		w_lbl=input_cfg_ref.token_label(input_cfg_ref.binding_of("command_wheel"),fam)
		m_lbl=input_cfg_ref.token_label(input_cfg_ref.binding_of("dossier"),fam)
	var sig:=fam+"|"+i_lbl+"|"+p_lbl+"|"+w_lbl+"|"+m_lbl
	if legend_density==int(compact) and legend_th==th and legend_sig==sig:
		control_legend.show();return
	legend_density=int(compact);legend_th=th;legend_sig=sig
	for item in control_legend.get_children():
		control_legend.remove_child(item);item.queue_free()
	control_legend.add_theme_constant_override("separation",8)
	var pad_hdr:=pair("จอย (PS)","CONTROLLER (PS)") if fam=="ps" else pair("จอย (Xbox)","CONTROLLER (Xbox)")
	var inputs:=[
		[pair("คีย์บอร์ด","KEYBOARD"),pair("WASD  เดิน","WASD  Move"),pair("เมาส์  มอง","Mouse  Look"),pair("E  สำรวจ","E  Inspect"),pair("Tab / C  แผนที่·ทีม","Tab / C  Map·Team")],
		[pad_hdr,pair("ก้านซ้าย/ขวา  เดิน·มอง","L/R stick  Move·Look"),i_lbl+"  "+pair("สำรวจ","Inspect"),w_lbl+" / "+m_lbl+"  "+pair("ทีม·แผนที่","Team·Map"),p_lbl+"  "+pair("พัก","Pause")],
		[pair("จอสัมผัส","TOUCH"),pair("จอยซ้าย  เดิน","Stick  Move"),pair("ลากขวา  มอง","Drag right  Look"),pair("ปุ่มขวา  สำรวจ·สู้","Buttons  Act·Fight"),pair("จัดตำแหน่งได้","Editable layout")]
	]
	for index in inputs.size():
		var group:=VBoxContainer.new()
		group.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		group.add_theme_constant_override("separation",0)
		control_legend.add_child(group)
		var glyph:=Control.new()
		glyph.custom_minimum_size.y=28 if compact else 33
		glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
		group.add_child(glyph)
		glyph.draw.connect(func():draw_input_device(glyph,index))
		for line in inputs[index].size():
			var lab:=Label.new()
			lab.text=inputs[index][line]
			lab.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			label_style(lab, (13 if compact else 15) if line==0 else (14 if compact else 17), HUD_HONEY if line==0 else HUD_BONE)
			group.add_child(lab)
	control_legend.show()

func draw_input_device(glyph:Control,index:int):
	var c:=HUD_HONEY
	var y:=glyph.size.y-6.0
	match index:
		0:
			glyph.draw_rect(Rect2(0,y-12,26,12),c,false,1.3)
			for i in 4:
				var x:=4+i*5
				glyph.draw_line(Vector2(x,y-9),Vector2(x+2,y-9),c,1.0)
			glyph.draw_line(Vector2(7,y-4),Vector2(19,y-4),c,1.0)
		1:
			glyph.draw_polyline(PackedVector2Array([Vector2(0,y-1),Vector2(3,y-13),Vector2(8,y-15),Vector2(19,y-15),Vector2(24,y-13),Vector2(28,y-1),Vector2(24,y+1),Vector2(18,y-5),Vector2(10,y-5),Vector2(4,y+1),Vector2(0,y-1)]),c,1.3,true)
			glyph.draw_line(Vector2(6,y-10),Vector2(12,y-10),c)
			glyph.draw_line(Vector2(9,y-13),Vector2(9,y-7),c)
			glyph.draw_circle(Vector2(20,y-10),1.2,c)
			glyph.draw_circle(Vector2(24,y-10),1.2,c)
		2:
			glyph.draw_rect(Rect2(1,y-18,12,19),c,false,1.3)
			glyph.draw_line(Vector2(5,y-2),Vector2(9,y-2),c,1.0)
			glyph.draw_arc(Vector2(15,y-15),6.0,-0.8,0.8,10,c,1.2,true)

func draw_front_register():
	if active_style not in FRONT or active_style=="cover":return
	var ink:=Color(0.85,0.69,0.49,0.66)
	var y:=2.0
	var width:= minf(panel.size.x-18.0, 188.0 if active_style=="cover" else 112.0)
	panel.draw_line(Vector2(9,y),Vector2(9+width,y),ink,1.0,true)
	for i in 8:
		var x:=9+float(i)*7.0
		panel.draw_line(Vector2(x,y),Vector2(x,y+(5 if i%3==0 else 3)),ink,1.0,true)
	panel.draw_line(Vector2(9+width+3,y),Vector2(17+width,y),Color("#b96a55"),2.0,true)

func draw_menu_choice(b:Button,active:bool):
	var code:String=b.get_meta("choice")
	var h:=b.size.y/2.0
	if active_style=="cover":
		if active:
			b.draw_colored_polygon(PackedVector2Array([Vector2(20,h-6),Vector2(30,h),Vector2(20,h+6)]),Color("#1a1510"))
		return
	var ink:=HUD_HONEY if active else Color(0.77,0.76,0.68,0.72)
	var x:=b.size.x-13.0
	if active or code=="begin":
		b.draw_colored_polygon(PackedVector2Array([Vector2(13,h-4),Vector2(19,h),Vector2(13,h+4)]),ink)
	else:
		b.draw_line(Vector2(13,h),Vector2(19,h),ink,1.0,true)
	if b.get_meta("has_value"):
		var step:int=b.get_meta("value_step")
		var quiet:=Color(0.70,0.66,0.55,0.5)
		if code=="sensitivity":
			# Graduated slider mark on the right; the label still names the selected level.
			b.draw_line(Vector2(x-28,h+5),Vector2(x,h+5),quiet,1.0)
			for i in 3:
				var at:=x-26.0+i*12.0
				b.draw_line(Vector2(at,h+4),Vector2(at,h+1-(i+1)*3),Color("#ffe1ad") if step==i else quiet,3.5 if step==i else 1.6,true)
		elif step>=0:
			b.draw_rect(Rect2(x-26,h-7,26,14),Color("#675139") if step==1 else Color("#262c27"))
			b.draw_rect(Rect2(x-26,h-7,26,14),HUD_HONEY if step==1 else quiet,false,1.2)
			b.draw_rect(Rect2(x-23+step*12,h-4,8,8),Color("#ffe1ad") if step==1 else HUD_QUIET)
		else:
			b.draw_polyline(PackedVector2Array([Vector2(x-4,h-4),Vector2(x,h),Vector2(x-4,h+4)]),ink,1.4,true)
		b.draw_line(Vector2(28,b.size.y-1),Vector2(b.size.x-12,b.size.y-1),Color(0.75,0.69,0.52,0.16),1.0)
	elif code in ["settings","controls","controller_cfg","touch_editor","restart_confirm"]:
		b.draw_polyline(PackedVector2Array([Vector2(x-4,h-4),Vector2(x,h),Vector2(x-4,h+4)]),ink,1.2,true)

# GENERATED THAI WORD BOUNDARIES (tests/segment_thai.cjs)
const WRAPPED_TH := {
	"“เรือโดยสารหยุด แต่เรือข้าวของป้าไม่หยุด ลองดูบัญชีนี้ เทียบกับประกาศที่เสาและใบรับข้าวที่ริมน้ำ”":"“เรือ\u200bโดยสาร\u200bหยุด แต่เรือ\u200bข้าวของป้า\u200bไม่หยุด ลองดู\u200bบัญชีนี้ เทียบกับ\u200bประกาศที่เสา\u200bและใบรับข้าว\u200bที่ริมน้ำ”",
	"บานเลื่อนหน้าตลาด":"บาน\u200bเลื่อน\u200bหน้า\u200bตลาด",
	"ป้ามะลิ":"ป้า\u200bมะลิ",
	"สมุดรับของ":"สมุด\u200bรับ\u200bของ",
	"ประกาศท่าเรือ":"ประกาศ\u200bท่าเรือ",
	"ใบรับข้าว":"ใบรับ\u200bข้าว",
	"เงาที่ท่าน้ำ":"เงา\u200bที่\u200bท่าน้ำ",
	"เรือที่นัดไว้":"เรือ\u200bที่\u200bนัด\u200bไว้",
	"คลองตาล    /    ตุลาคม ๒๕๔๗":"คลอง\u200bตาล    /    ตุลาคม ๒๕๔๗",
	"เปิดบานไม้เข้าตลาด":"เปิด\u200bบาน\u200bไม้\u200bเข้า\u200bตลาด",
	"หาร้านของชำ คุยกับป้ามะลิ":"หา\u200bร้าน\u200bของชำ คุย\u200bกับ\u200bป้า\u200bมะลิ",
	"ตรวจสมุด ประกาศ และใบรับข้าว":"ตรวจ\u200bสมุด ประกาศ และ\u200bใบรับ\u200bข้าว",
	"กลับไปเทียบหลักฐานกับป้ามะลิ":"กลับ\u200bไป\u200bเทียบ\u200bหลัก\u200bฐาน\u200bกับ\u200bป้า\u200bมะลิ",
	"ตามเสียงไปหาเงาที่ท่าน้ำ":"ตาม\u200bเสียง\u200bไป\u200bหา\u200bเงา\u200bที่\u200bท่าน้ำ",
	"กลับไปรวมทีมที่เรือ":"กลับ\u200bไป\u200bรวม\u200bทีม\u200bที่\u200bเรือ",
	"บ้านคลองตาล  /  ตุลาคม ๒๕๔๗":"บ้าน\u200bคลอง\u200bตาล  /  ตุลาคม ๒๕๔๗",
	"เที่ยวสุดท้ายที่ไม่ได้กลับ":"เที่ยว\u200bสุดท้าย\u200bที่\u200bไม่\u200bได้\u200bกลับ",
	"ปีที่แล้ว ทางการบอกว่าคนท้ายคุ้งขึ้นรถเที่ยวสุดท้ายหมดแล้ว คืนนี้มีเสียงคนขอให้เซ็นรับของ ดังมาจากท่าน้ำที่ไม่มีใครอยู่":"ปี\u200bที่\u200bแล้ว ทางการ\u200bบอก\u200bว่า\u200bคน\u200bท้าย\u200bคุ้ง\u200bขึ้น\u200bรถ\u200bเที่ยว\u200bสุดท้าย\u200bหมด\u200bแล้ว คืน\u200bนี้\u200bมี\u200bเสียง\u200bคน\u200bขอ\u200bให้\u200bเซ็น\u200bรับ\u200bของ ดัง\u200bมา\u200bจาก\u200bท่าน้ำ\u200bที่\u200bไม่มี\u200bใคร\u200bอยู่",
	"เข้าเล่นเป็นต้น":"เข้า\u200bเล่น\u200bเป็นต้น",
	"ภาษาไทย":"ภาษา\u200bไทย",
	"พักที่ชายคา":"พัก\u200bที่\u200bชายคา",
	"เดิน WASD / ลูกศร · เมาส์มอง · E สำรวจ · Esc พัก   |   จอสัมผัส: ลากซ้ายเดิน ลากขวามอง":"เดิน WASD / ลูก\u200bศร · เมาส์\u200bมอง · E สำรวจ · Esc พัก   |   จอ\u200bสัมผัส: ลาก\u200bซ้าย\u200bเดิน ลาก\u200bขวา\u200bมอง",
	"เล่นต่อ":"เล่น\u200bต่อ",
	"เริ่มบทใหม่":"เริ่ม\u200bบท\u200bใหม่",
	"ชายบานเหล็กติดพื้น เอกยกบานค้างไว้ แสงจากร้านของชำลอดออกมาตามร่อง":"ชาย\u200bบาน\u200bเหล็ก\u200bติด\u200bพื้น เอก\u200bยก\u200bบาน\u200bค้าง\u200bไว้ แสง\u200bจาก\u200bร้าน\u200bของชำ\u200bลอด\u200bออก\u200bมา\u200bตาม\u200bร่อง",
	"ดึงสลักขณะเอกยกบาน":"ดึงส\u200bลักขณะ\u200bเอก\u200bยก\u200bบาน",
	"ถอยออกมา":"ถอย\u200bออก\u200bมา",
	"มะลิ  /  ร้านของชำ":"มะลิ  /  ร้าน\u200bของชำ",
	"“ป้าไม่อยากให้เอ็งอ่านบัญชีเล่มนี้ต่อหน้าคนทั้งตลาด … เพราะมีชื่อคนที่ยังหายใจอยู่”":"“ป้า\u200bไม่\u200bอยาก\u200bให้\u200bเอ็ง\u200bอ่าน\u200bบัญชี\u200bเล่ม\u200bนี้\u200bต่อ\u200bหน้า\u200bคน\u200bทั้ง\u200bตลาด … เพราะ\u200bมีชื่อ\u200bคน\u200bที่\u200bยัง\u200bหายใจ\u200bอยู่”",
	"ถามเรื่องเรือที่ยังออกหลังน้ำมา":"ถาม\u200bเรื่อง\u200bเรือ\u200bที่\u200bยัง\u200bออก\u200bหลัง\u200bน้ำ\u200bมา",
	"ไว้ค่อยคุย":"ไว้\u200bค่อย\u200bคุย",
	"เรือข้าวของป้า":"เรือ\u200bข้าว\u200bของ\u200bป้า",
	"“เรือโดยสารหยุด แต่เรือขนข้าวของป้าไม่ได้หยุด” มะลิดันบัญชีมาให้ บอกให้เทียบกับประกาศที่เสากับใบรับบนกระสอบริมน้ำ":"“เรือ\u200bโดยสาร\u200bหยุด แต่\u200bเรือ\u200bขน\u200bข้าว\u200bของ\u200bป้า\u200bไม่\u200bได้\u200bหยุด” มะลิ\u200bดัน\u200bบัญชี\u200bมา\u200bให้ บอก\u200bให้\u200bเทียบ\u200bกับ\u200bประกาศ\u200bที่\u200bเสา\u200bกับ\u200bใบรับ\u200bบน\u200bกระสอบ\u200bริม\u200bน้ำ",
	"รับปากว่าจะตรวจเอกสารเอง":"รับปาก\u200bว่า\u200bจะ\u200bตรวจ\u200bเอกสาร\u200bเอง",
	"เอกสารตัวจริง   /   คืนอพยพ ๒๕๔๖":"เอกสาร\u200bตัว\u200bจริง   /   คืน\u200bอพยพ ๒๕๔๖",
	"ท่าตลาด  ๑๘.๑๐ น.\nรถเที่ยวสุดท้ายออกแล้ว · ช่องนับคน: ไม่ได้ลงยอด\nกระดาษคนละหมึกเย็บทับ: “อพยพครบ”":"ท่า\u200bตลาด  ๑๘.๑๐ น.\nรถ\u200bเที่ยว\u200bสุดท้าย\u200bออก\u200bแล้ว · ช่อง\u200bนับ\u200bคน: ไม่\u200bได้\u200bลง\u200bยอด\nกระดาษ\u200bคนละ\u200bหมึก\u200bเย็บ\u200bทับ: “อพยพ\u200bครบ”",
	"ขีดเส้นใต้: รถออก ไม่ได้ระบุจำนวนคน":"ขีด\u200bเส้น\u200bใต้: รถ\u200bออก ไม่\u200bได้\u200bระบุ\u200bจำนวน\u200bคน",
	"สรุป: ทุกคนขึ้นรถแล้ว":"สรุป: ทุก\u200bคน\u200bขึ้น\u200bรถ\u200bแล้ว",
	"ติดประกาศ  ๑๗.๓๐ น.\nงดเดินเรือโดยสารที่ท่าบน จนกว่าระดับน้ำจะลด\nนายท่า · หมึกสีน้ำเงิน":"ติด\u200bประกาศ  ๑๗.๓๐ น.\nงด\u200bเดิน\u200bเรือ\u200bโดยสาร\u200bที่\u200bท่า\u200bบน จนกว่า\u200bระดับ\u200bน้ำ\u200bจะ\u200bลด\nนายท่า · หมึก\u200bสีน้ำเงิน",
	"ขีดเส้นใต้: เรือทุกลำหยุด":"ขีด\u200bเส้น\u200bใต้: เรือ\u200bทุก\u200bลำ\u200bหยุด",
	"ขีดเส้นใต้: เฉพาะเรือโดยสารท่าบน":"ขีด\u200bเส้น\u200bใต้: เฉพาะ\u200bเรือ\u200bโดยสาร\u200bท่า\u200bบน",
	"สำเนาใบรับสินค้า  ๑๙.๒๕ น.\nข้าวสาร ๓ กระสอบ · ท่าล่าง · มีตรารับเปียกฝน\nชื่อผู้รับอ่านไม่ออก":"สำเนา\u200bใบรับ\u200bสินค้า  ๑๙.๒๕ น.\nข้าวสาร ๓ กระสอบ · ท่า\u200bล่าง · มี\u200bตรา\u200bรับ\u200bเปียก\u200bฝน\nชื่อ\u200bผู้รับ\u200bอ่าน\u200bไม่\u200bออก",
	"วงตรารับข้าวที่ท่าล่าง":"วง\u200bตรา\u200bรับ\u200bข้าว\u200bที่\u200bท่า\u200bล่าง",
	"จดว่าไม่มีใครมารับข้าว":"จด\u200bว่า\u200bไม่มี\u200bใคร\u200bมา\u200bรับ\u200bข้าว",
	"วางเอกสาร":"วาง\u200bเอกสาร",
	"ที่โต๊ะป้ามะลิ    /    เรียงเวลา":"ที่\u200bโต๊ะ\u200bป้า\u200bมะลิ    /    เรียง\u200bเวลา",
	"สามใบนี้บอกอะไรได้จริง?":"สาม\u200bใบ\u200bนี้\u200bบอก\u200bอะไร\u200bได้\u200bจริง?",
	"๑๗.๓๐ ท่าบนงดเรือโดยสาร  •  ๑๘.๑๐ รถเที่ยวสุดท้ายออก  •  ๑๙.๒๕ ท่าล่างรับข้าว":"๑๗.๓๐ ท่า\u200bบน\u200bงด\u200bเรือ\u200bโดยสาร  •  ๑๘.๑๐ รถ\u200bเที่ยว\u200bสุดท้าย\u200bออก  •  ๑๙.๒๕ ท่า\u200bล่าง\u200bรับ\u200bข้าว",
	"เรือโดยสารพาคนที่เหลือออกไปหมด":"เรือ\u200bโดยสาร\u200bพา\u200bคน\u200bที่\u200bเหลือ\u200bออก\u200bไป\u200bหมด",
	"ยังมีคนรับข้าว หลังรายงานว่าอพยพครบ":"ยัง\u200bมี\u200bคน\u200bรับ\u200bข้าว หลัง\u200bรายงาน\u200bว่า\u200bอพยพ\u200bครบ",
	"ชื่อคนเซ็นรับคือคนขับรถ":"ชื่อ\u200bคน\u200bเซ็น\u200bรับ\u200bคือ\u200bคน\u200bขับ\u200bรถ",
	"บัญชีนี้เป็นของใคร?":"บัญชี\u200bนี้\u200bเป็น\u200bของ\u200bใคร?",
	"อ้อม: “คนบ้านกูยังอยู่กันตอนนั้น... พวกมึงเขียนว่าอพยพหมดได้ไง”\nมะลิมองไปที่ลายมือผู้รับ ต้นตัดสินใจว่าจะเก็บหรือเปิดหลักฐานอย่างไร":"อ้อม: “คน\u200bบ้าน\u200bกู\u200bยัง\u200bอยู่\u200bกัน\u200bตอน\u200bนั้น... พวก\u200bมึง\u200bเขียน\u200bว่า\u200bอพยพ\u200bหมด\u200bได้\u200bไง”\nมะลิ\u200bมอง\u200bไป\u200bที่\u200bลายมือ\u200bผู้รับ ต้น\u200bตัดสิน\u200bใจ\u200bว่า\u200bจะ\u200bเก็บ\u200bหรือ\u200bเปิด\u200bหลัก\u200bฐาน\u200bอย่างไร",
	"ทำสำเนา ปิดชื่อ เก็บพยานไว้กับป้า":"ทำ\u200bสำเนา ปิด\u200bชื่อ เก็บ\u200bพยาน\u200bไว้\u200bกับ\u200bป้า",
	"นำรายการไปประกาศ แต่ไม่อ่านชื่อออกอากาศ":"นำ\u200bรายการ\u200bไป\u200bประกาศ แต่\u200bไม่\u200bอ่าน\u200bชื่อ\u200bออก\u200bอากาศ",
	"เสียงจากท่าล่าง":"เสียง\u200bจาก\u200bท่า\u200bล่าง",
	"เสียงเคาะแบ่งเป็นสามกลุ่ม ฟังหรือดูขีดสัญญาณบนเครื่องอัด แล้วกดจำนวนครั้งทีละกลุ่ม":"เสียง\u200bเคาะ\u200bแบ่ง\u200bเป็น\u200bสาม\u200bกลุ่ม ฟัง\u200bหรือ\u200bดู\u200bขีด\u200bสัญญาณ\u200bบน\u200bเครื่อง\u200bอัด แล้ว\u200bกด\u200bจำนวน\u200bครั้ง\u200bที\u200bละ\u200bกลุ่ม",
	"I     หนึ่งครั้ง":"I     หนึ่ง\u200bครั้ง",
	"II    สองครั้ง":"II    สอง\u200bครั้ง",
	"III   สามครั้ง":"III   สาม\u200bครั้ง",
	"ลดเครื่องอัดเสียง":"ลด\u200bเครื่อง\u200bอัด\u200bเสียง",
	"จบบททดลอง    /    คลองตาล":"จบ\u200bบท\u200bทดลอง    /    คลอง\u200bตาล",
	"สำเนาที่ไม่มีชื่อ":"สำเนา\u200bที่\u200bไม่มี\u200bชื่อ",
	"ข่าวจากท่าล่าง":"ข่าว\u200bจาก\u200bท่า\u200bล่าง",
	"มะลิเก็บต้นฉบับไว้ คืนนี้ไม่มีชื่อใครออกจากร้าน แต่เวลาบนใบรับข้าวจะไม่หายไปอีก":"มะลิ\u200bเก็บ\u200bต้นฉบับ\u200bไว้ คืน\u200bนี้\u200bไม่มี\u200bชื่อ\u200bใคร\u200bออก\u200bจาก\u200bร้าน แต่\u200bเวลา\u200bบน\u200bใบรับ\u200bข้าว\u200bจะ\u200bไม่\u200bหาย\u200bไป\u200bอีก",
	"ชาวตลาดรวมตัวกันฟังเวลารับของจากต้น มะลิพับบัญชีเก็บเองและไม่ยอมให้ต้นยืมอีก":"ชาว\u200bตลาด\u200bรวม\u200bตัว\u200bกัน\u200bฟัง\u200bเวลา\u200bรับ\u200bของ\u200bจาก\u200bต้น มะลิ\u200bพับ\u200bบัญชี\u200bเก็บ\u200bเอง\u200bและ\u200bไม่\u200bยอม\u200bให้\u200bต้น\u200bยืม\u200bอีก",
	"เล่นใหม่ ลองอีกทาง":"เล่น\u200bใหม่ ลอง\u200bอีก\u200bทาง",
	"WASD เดิน · เมาส์มอง · E สำรวจ   |   มือถือ: ลากซ้ายเดิน ลากขวามอง":"WASD เดิน · เมาส์\u200bมอง · E สำรวจ   |   มือ\u200bถือ: ลาก\u200bซ้าย\u200bเดิน ลาก\u200bขวา\u200bมอง",
	"เอก: ไปเลยต้น เดี๋ยวทางนี้กูจัดการเอง":"เอก: ไป\u200bเลย\u200bต้น เดี๋ยว\u200bทาง\u200bนี้\u200bกู\u200bจัดการ\u200bเอง",
	"ขิม: รถออกไปแล้วจริง แต่ไม่มีใครจดว่าคนขึ้นรถกี่คน อย่าเพิ่งเชื่อกระดาษที่เย็บทับเลยนะต้น":"ขิม: รถ\u200bออก\u200bไป\u200bแล้ว\u200bจริง แต่\u200bไม่มี\u200bใคร\u200bจด\u200bว่า\u200bคน\u200bขึ้น\u200bรถ\u200bกี่\u200bคน อย่า\u200bเพิ่ง\u200bเชื่อ\u200bกระดาษ\u200bที่\u200bเย็บ\u200bทับ\u200bเลย\u200bนะ\u200bต้น",
	"เอก: เขางดเรือโดยสารที่ท่าบน ไม่ได้สั่งปิดท่าล่างเสียหน่อย":"เอก: เขา\u200bงด\u200bเรือ\u200bโดยสาร\u200bที่\u200bท่า\u200bบน ไม่\u200bได้\u200bสั่ง\u200bปิด\u200bท่า\u200bล่าง\u200bเสีย\u200bหน่อย",
	"อ้อม: ตรารับยังอยู่ แต่น้ำลบชื่อคนเซ็นไปแล้ว":"อ้อม: ตรา\u200bรับ\u200bยัง\u200bอยู่ แต่\u200bน้ำ\u200bลบ\u200bชื่อ\u200bคน\u200bเซ็น\u200bไป\u200bแล้ว",
	"ต้น: ตัวหนังสือตรงไหนยืนยันข้อสรุปนั้น?":"ต้น: ตัว\u200bหนังสือ\u200bตรง\u200bไหน\u200bยืนยัน\u200bข้อ\u200bสรุป\u200bนั้น?",
	"ขิม: เรารู้ว่าเกิดอะไรขึ้น แต่ยังไม่รู้ว่าใคร":"ขิม: เรา\u200bรู้\u200bว่า\u200bเกิด\u200bอะไร\u200bขึ้น แต่\u200bยัง\u200bไม่รู้\u200bว่า\u200bใคร",
	"มีเสียงเคาะดังมาจากหลังร้าน":"มี\u200bเสียง\u200bเคาะ\u200bดัง\u200bมา\u200bจาก\u200bหลัง\u200bร้าน",
	"ขิม: คุณปรีชา เรารู้แล้วว่าคุณอยู่ที่นี่":"ขิม: คุณ\u200bปรีชา เรา\u200bรู้\u200bแล้ว\u200bว่า\u200bคุณ\u200bอยู่\u200bที่\u200bนี่",
	"คลื่นขาด ลองฟังจังหวะแรกใหม่":"คลื่น\u200bขาด ลอง\u200bฟัง\u200bจังหวะ\u200bแรก\u200bใหม่",
	"หัวอ่าน":"หัว\u200bอ่าน"
}
