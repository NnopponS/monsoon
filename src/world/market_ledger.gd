extends CanvasLayer
## A close inspection of the existing market clue, not a new reward table.
## The fold, brass token, dry thumbprint and bus strip are real 3D objects.
signal completed
signal closed
signal handling
const BRASS:=Color("#b89654")
const TEAK:=Color("#3d2c23")
const PAPER:=Color("#d8c6a0")
const INK:=Color("#273131")
const RUST:=Color("#9c5242")
const TOKEN_AT:=Vector3(.47,.152,.01)
const TOKEN_TRAY:=Vector3(1.76,.095,.70)
const PAPER_GRAIN:=preload("res://src/world/market_ledger_paper.gdshader")
const DEDUCTION:=preload("res://src/world/market_deduction.gd")
const WORKSPACE:=preload("res://src/world/market_documents.gd")
const BOARD_EYE:=Vector3(0,5.,3.36)
const PHASE_INSPECT:="inspect"
const PHASE_PIN:="pin"
const PHASE_COMPARE:="compare"
const PHASE_CONFIRM:="confirm"
const PHASE_FEEDBACK:="feedback"
const PHASE_FILE:="file"
const PAGE_CENTRES:={"bus_strip":Vector3(-.91,.11,.52),"ferry_notice":Vector3(-.91,.11,-.58),"ice_receipt":Vector3(.54,.135,.04)}
const COMPARE_CENTRES:={"bus_strip":Vector3(-1.44,.15,.13),"ferry_notice":Vector3(-.10,.15,.08),"ice_receipt":Vector3(1.29,.16,.13)}
const PAPER_SIZES:={"bus_strip":Vector2(.91,.69),"ferry_notice":Vector2(1.32,1.39),"ice_receipt":Vector2(1.36,1.86)}
const POCKET_CENTRES:={"bus_strip":Vector3(-.73,.18,-.72),"ferry_notice":Vector3(-.72,.18,.49),"ice_receipt":Vector3(.79,.19,.01)}
const STOCK:=Color("#e6dec9")
const RULE:=Color("#baaf96")
const HEADING:=preload("res://assets/fonts/NotoSerifThai-Bold.ttf")
var compact:=false
var veil:ColorRect
var notes:VBoxContainer
var spread:BoxContainer
var stage:=0
var phase:=PHASE_INSPECT
var reduced:=false
var active:=false
var locale:="en"
var scene:Node3D
var viewport:SubViewport
var lens:Camera3D
var token:Node3D
var hinge:Node3D
var stamp:Node3D
var row_label:Label
var panel:PanelContainer
var buttons:VBoxContainer
var shortcuts:HFlowContainer
var readable:Label
var doc_count:Label
var close_button:Button
var document_id:=""
var document_nodes:Dictionary={}
var document_points:Dictionary=PAGE_CENTRES.duplicate()
var document_marks:Dictionary={}
var pin_nodes:Dictionary={}
var pin_visuals:Array=[]
var sheet_motion:Tween
var deduction_state:Dictionary={}
var paper_feedback:=""
var feedback_status:=""
var feedback_quality:=""
var zoom:=1.
var pan:=Vector2.ZERO
var lens_motion:Tween
var fingers:Dictionary={}
var pinching:=false
var pinch_span:=0.
var pinch_zoom:=1.
var body:SubViewportContainer
var token_motion:Tween
var fold_motion:Tween
var press_start:=Vector2.INF
var press_kind:=""
var touch_owner:=-1
var glyph_font:Font

func tx(en:String,th:String)->String:return th if locale=="th" else en

func _ready()->void:
	layer=41
	var fallback:=FontVariation.new()
	fallback.base_font=ThemeDB.fallback_font
	fallback.fallbacks=[preload("res://assets/NotoSansThai-Regular.ttf")]
	glyph_font=fallback
	hide()

func _style(fill:Color,edge:Color,pad:=12)->StyleBoxFlat:
	var box:=StyleBoxFlat.new();box.bg_color=fill;box.border_color=edge
	box.set_border_width_all(1);box.set_corner_radius_all(4)
	box.content_margin_left=pad;box.content_margin_right=pad;box.content_margin_top=8;box.content_margin_bottom=8
	return box

func _label(text:String,px:int,color:Color)->Label:
	var l:=Label.new();l.text=text;l.add_theme_font_override("font",glyph_font)
	l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func _ink_rule(color:Color,height:float=1.)->ColorRect:
	var rule:=ColorRect.new();rule.color=color;rule.custom_minimum_size.y=height;rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return rule

func _ink_style(fill:Color,edge:Color,underline:int=0)->StyleBoxFlat:
	var box:=StyleBoxFlat.new();box.bg_color=fill;box.border_color=edge;box.border_width_bottom=underline
	box.content_margin_left=8;box.content_margin_right=8;box.content_margin_top=3;box.content_margin_bottom=3
	return box

func _button(text:String,id:String)->Button:
	var b:=Button.new();b.text=text;b.accessibility_name=text;b.custom_minimum_size=Vector2(44,44)
	b.set_meta("playtest_action","ledger");b.set_meta("playtest_arg",id)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",glyph_font);b.add_theme_font_size_override("font_size",17)
	for key:String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(key,INK)
	b.add_theme_color_override("font_disabled_color",Color("#686251"))
	b.add_theme_stylebox_override("normal",_ink_style(Color.TRANSPARENT,RULE,1))
	b.add_theme_stylebox_override("disabled",_ink_style(Color.TRANSPARENT,RULE,1))
	b.add_theme_stylebox_override("hover",_ink_style(Color("#d8cdb3"),RUST,1))
	b.add_theme_stylebox_override("pressed",_ink_style(Color("#cabaa1"),RUST,1))
	var focus:=_ink_style(Color.TRANSPARENT,RUST,2);focus.border_width_left=3
	b.add_theme_stylebox_override("focus",focus)
	b.pressed.connect(turn.bind(id))
	return b

func dismiss()->void:
	active=false
	touch_owner=-1
	fingers.clear()
	pinching=false
	hide()
	if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func open_book(new_locale:String,reduce:bool,prior:Dictionary={})->void:
	if is_instance_valid(panel):
		remove_child(panel);panel.queue_free()
	stage=0;phase=PHASE_INSPECT;locale=new_locale;reduced=reduce;active=true;touch_owner=-1
	document_id="";zoom=1.;pan=Vector2.ZERO;paper_feedback="";feedback_status="";feedback_quality="";document_nodes.clear();document_marks.clear()
	deduction_state=DEDUCTION.restore(prior)
	document_points=PAGE_CENTRES.duplicate()
	fingers.clear();pinching=false;press_kind="";press_start=Vector2.INF
	if is_instance_valid(veil):veil.queue_free()
	var frame_size:=get_viewport().get_visible_rect().size
	compact=frame_size.x<620. or frame_size.x<frame_size.y*.98
	veil=ColorRect.new();veil.color=Color("#211e1bf8");add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new()
	var stock:=_ink_style(STOCK,Color.TRANSPARENT)
	stock.content_margin_left=15 if compact else 26;stock.content_margin_right=stock.content_margin_left
	stock.content_margin_top=11;stock.content_margin_bottom=12
	panel.add_theme_stylebox_override("panel",stock)
	add_child(panel)
	var margin:=minf(13.,frame_size.x*.022) if compact else maxf(18.,(frame_size.x-1152.)*.5)
	panel.anchor_left=0.;panel.anchor_right=1.;panel.anchor_top=.5;panel.anchor_bottom=.5
	panel.offset_left=margin;panel.offset_right=-margin
	var target_height:=minf(frame_size.y-20.,frame_size.x*.88+350.) if compact else minf(frame_size.y-24.,525.)
	panel.offset_top=-target_height*.5;panel.offset_bottom=target_height*.5
	var content:=VBoxContainer.new();content.add_theme_constant_override("separation",5 if compact else 10);panel.add_child(content)
	var cap:=HBoxContainer.new();content.add_child(cap)
	var title:=_label(tx("Mali’s rice ledger","บัญชีข้าวของป้ามะลิ"),23 if compact else 30,INK)
	title.add_theme_font_override("font",HEADING)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;cap.add_child(title)
	doc_count=_label("",14,Color("#685c49"));doc_count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	doc_count.autowrap_mode=TextServer.AUTOWRAP_OFF
	cap.add_child(doc_count)
	close_button=_button("×","close");close_button.accessibility_name=tx("Close ledger","วางสมุดคืน");close_button.tooltip_text=close_button.accessibility_name
	close_button.add_theme_stylebox_override("normal",_ink_style(Color.TRANSPARENT,RULE));cap.add_child(close_button)
	content.add_child(_ink_rule(INK,2.))
	spread=VBoxContainer.new() if compact else HBoxContainer.new()
	spread.size_flags_vertical=Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation",12 if compact else 20);content.add_child(spread)
	body=SubViewportContainer.new();body.stretch=true
	body.custom_minimum_size=Vector2(140,120 if compact else 146)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.size_flags_stretch_ratio=1.75
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	body.gui_input.connect(_desk_input);body.resized.connect(_reframe_book);spread.add_child(body)
	viewport=SubViewport.new();viewport.own_world_3d=true;viewport.msaa_3d=Viewport.MSAA_DISABLED
	body.add_child(viewport)
	scene=Node3D.new();viewport.add_child(scene)
	_book()
	_rebuild_pin_visuals()
	_restore_workspace_stage()
	_reframe_book.call_deferred()
	notes=VBoxContainer.new();notes.add_theme_constant_override("separation",5)
	notes.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	notes.size_flags_vertical=Control.SIZE_SHRINK_CENTER if not compact else Control.SIZE_SHRINK_BEGIN
	spread.add_child(notes)
	row_label=_label("",20 if compact else 22,INK);row_label.add_theme_font_override("font",HEADING);notes.add_child(row_label)
	readable=_label("",17,INK);notes.add_child(readable);readable.hide()
	buttons=VBoxContainer.new();buttons.add_theme_constant_override("separation",1);notes.add_child(buttons)
	show();_step()

func _restore_workspace_stage()->void:
	var workspace:Dictionary=deduction_state.get("workspace",{})
	var workspace_used:bool=str(workspace.get("phase",WORKSPACE.PHASE_DESK))!=WORKSPACE.PHASE_DESK or not workspace.get("lens",{}).is_empty() or int(workspace.get("revision",0))>0 or not workspace.get("comparisons",[]).is_empty()
	if not workspace_used and str(deduction_state.get("verdict",""))!=DEDUCTION.PROOF:return
	# A serialized workspace resumes after the physical token/fold ritual instead
	# of making the player repeat evidence handling they already performed.
	token.position=TOKEN_TRAY
	hinge.rotation.x=-2.84
	if str(deduction_state.get("verdict",""))==DEDUCTION.PROOF:
		# A verified but unfiled legacy checkpoint must never become a dead end in
		# the new pin workspace. It resumes at the explicit post-confirmation
		# feedback beat, with filing still separated behind Continue.
		stage=3
		phase=PHASE_FEEDBACK
		document_id=""
		zoom=1.;pan=Vector2.ZERO
		paper_feedback=str(DEDUCTION.view(deduction_state,locale).get("testimony",""))
		feedback_status="verified"
		feedback_quality=str(deduction_state.get("quality",""))
		_arrange(true)
		return
	if str(workspace.get("phase",""))==WORKSPACE.PHASE_COMPARE and deduction_state.compared:
		stage=3
		phase=PHASE_COMPARE if str(deduction_state.selection).is_empty() else PHASE_CONFIRM
		document_id=""
		zoom=1.;pan=Vector2.ZERO
		_arrange(true)
		return
	stage=2
	var active_document:=str(workspace.get("active_document",""))
	if str(workspace.get("phase",""))==WORKSPACE.PHASE_INSPECT and DEDUCTION.DOC_IDS.has(active_document):
		document_id=active_document
		_load_lens_state()
		phase=PHASE_PIN
		_isolate_reading_sheet(document_id)
	else:
		document_id=""
		zoom=1.;pan=Vector2.ZERO
		phase=PHASE_INSPECT
		_isolate_reading_sheet()

func _reframe_book()->void:
	if not active or not is_instance_valid(lens) or not is_instance_valid(body):return
	var aspect:=body.size.x/maxf(1.,body.size.y)
	var p:Vector3=PAGE_CENTRES.get(document_id,Vector3(0.,.1,0.))
	# An orthographic move keeps words legible while exposing actual folded paper depth.
	var overview:=maxf(3.05,2.08*aspect) if stage>=3 and compact else (maxf(4.25,1.84*aspect) if stage>=3 else maxf(3.92,2.06*aspect))
	if stage>=3 and compact:p=Vector3(.04,.18,.03)
	elif stage>=3:p=Vector3(-.07,.18,.11)
	elif not document_id.is_empty():p+=Vector3(pan.x,0.,pan.y)
	var framed:=maxf(PAPER_SIZES[document_id].x*1.30,PAPER_SIZES[document_id].y*.97*aspect) if not document_id.is_empty() else overview
	var final_position:=p+BOARD_EYE
	var final_size:=framed/zoom
	if is_instance_valid(lens_motion):lens_motion.kill()
	if reduced or not is_visible():
		lens.position=final_position
		lens.size=final_size
	else:
		lens_motion=lens.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		lens_motion.tween_property(lens,"position",final_position,.22)
		lens_motion.tween_property(lens,"size",final_size,.22)

func _paper(parent:Node3D,at:Vector3,size:Vector3,col:Color,damp:float)->MeshInstance3D:
	var form:=BoxMesh.new();form.size=size
	var mat:=ShaderMaterial.new();mat.shader=PAPER_GRAIN
	mat.set_shader_parameter("stock",col)
	mat.set_shader_parameter("damp",damp)
	return _part(parent,form,at,mat)

func _mat(color:Color,metal:=0.,rough:=.8)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color;mat.roughness=rough;mat.metallic=metal
	return mat

func _part(parent:Node3D,form:Mesh,at:Vector3,mat:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new();node.mesh=form;node.material_override=mat
	parent.add_child(node);node.position=at
	return node

func _box(parent:Node3D,at:Vector3,size:Vector3,color:Color)->MeshInstance3D:
	var mesh:=BoxMesh.new();mesh.size=size
	return _part(parent,mesh,at,_mat(color))

func _disc(parent:Node3D,at:Vector3,r:float,t:float,col:Color,metal:=0.)->MeshInstance3D:
	var mesh:=CylinderMesh.new();mesh.height=t;mesh.top_radius=r;mesh.bottom_radius=r;mesh.radial_segments=28
	return _part(parent,mesh,at,_mat(col,metal,.37))

func _typeset(parent:Node3D,at:Vector3,en:String,th:String,py:=.0034,col:=INK)->void:
	var line:=tx(en,th)
	if line.is_empty():return
	var dimensions:Vector2=PAPER_SIZES[String(parent.name)]
	# Localized single-print lines keep at least 9 cm of paper around the ink.
	# The aid below the table still transcribes the full evidence at UI size.
	var width:=glyph_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1.,55).x
	var inner:=dimensions.x-.18-absf(at.x)*2.
	_print(parent,at,line,minf(py,inner/maxf(1.,width)),col)

func _print(parent:Node3D,at:Vector3,line:String,py:=.0042,col:=INK)->void:
	var tag:=Label3D.new()
	tag.text=line;tag.pixel_size=py;tag.font_size=55;tag.font=glyph_font
	tag.outline_size=0;tag.modulate=col;tag.rotation_degrees.x=-90.
	tag.alpha_cut=Label3D.ALPHA_CUT_DISABLED;tag.render_priority=4
	parent.add_child(tag);tag.position=at

# Letterpress artwork is laid on the actual page mesh, so it follows the player's
# zoom, turn, paper clip and lamp. SVG is rasterized once per design per game.
var plate_cache:Dictionary={}
func _surface(parent:Node3D,at:Vector3,span:Vector2,key:String,markup:String)->void:
	if not plate_cache.has(key):
		var image:=Image.new()
		if image.load_svg_from_string(markup)!=OK:return
		image.generate_mipmaps()
		var mat:=StandardMaterial3D.new();mat.albedo_texture=ImageTexture.create_from_image(image)
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority=-3 if key=="table" else (-2 if key=="leaf" else (-1 if key!="thumb" else 1))
		plate_cache[key]=mat
	var mesh:=PlaneMesh.new();mesh.size=span
	_part(parent,mesh,at,plate_cache[key])

func _page_plate(parent:Node3D,id:String,pixels:Vector2i,stock:String,ink:String,art:String)->void:
	var dims:Vector2=PAPER_SIZES[id]
	var marks:PackedStringArray=[]
	# Short, broken fibers; a worn lower edge, rather than a uniform noise filter.
	for j in 154:
		var x:=posmod(j*127+j*j*5,pixels.x)
		var y:=posmod(j*71+j*j*13,pixels.y)
		marks.append('<path d="M%d %dl%d -1" opacity=".09"/>'%[x,y,2+j%7])
	var markup:='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><rect width="100%%" height="100%%" fill="%s"/><g fill="none" stroke="%s" stroke-width="1.2">%s</g>%s</svg>'%[pixels.x,pixels.y,stock,ink,"".join(marks),art]
	_surface(parent,Vector3(0,.012,0),dims,id,markup)

func _timber()->void:
	var lines:PackedStringArray=[]
	for j in 100:
		var y:=j*6+posmod(j*17,7)
		var bend:=posmod(j*31,17)-8
		lines.append('<path d="M-10 %dQ170 %d 310 %dT660 %d 1020 %d" stroke="%s" stroke-width="%d" opacity=".45"/>'%[y,y+bend,y-2,y-bend,y+2,["#4f3d32","#79614c","#403430","#90775a"][j%4],1+j%3])
	var wood:='<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="600"><rect width="1000" height="600" fill="#5d4c40"/><g fill="none">%s<path d="M0 206Q540 200 1000 205M0 410Q500 419 1000 409" stroke="#342e29" stroke-width="5"/><path d="M92 157q54 -17 77 0q-31 11 -77 0m16 -2q25 -6 40 0m601 199q55 -15 93 0q-41 12 -93 0" stroke="#453a31" stroke-width="3"/></g></svg>'%"".join(lines)
	_surface(scene,Vector3(0,-.007,0),Vector2(10,8),"table",wood)

func _book()->void:
	var env:=WorldEnvironment.new();var lighting:=Environment.new()
	lighting.background_mode=Environment.BG_COLOR;lighting.background_color=Color("#302a22")
	lighting.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;lighting.ambient_light_color=Color("#e2cda9")
	lighting.ambient_light_energy=.37;env.environment=lighting;scene.add_child(env)
	var lamp:=DirectionalLight3D.new();lamp.light_color=Color("#fff1d8");lamp.light_energy=.67
	lamp.rotation_degrees=Vector3(-56,-27,-5);lamp.shadow_enabled=true;scene.add_child(lamp)
	lens=Camera3D.new();lens.projection=Camera3D.PROJECTION_ORTHOGONAL;lens.keep_aspect=Camera3D.KEEP_WIDTH;lens.size=4.5;lens.position=Vector3(0,4.9,3.4)
	scene.add_child(lens);lens.look_at(Vector3(0,.1,0),Vector3.UP);lens.current=true
	_timber()
	_box(scene,Vector3(-.05,.009,0),Vector3(3.57,.07,2.48),Color("#403630"))
	for j in 3:
		_box(scene,Vector3(-.05,.05+j*.009,0),Vector3(3.5-j*.018,.012,2.4-j*.012),Color("#b9ae96").lightened(j*.033))
	var leaf:='<svg xmlns="http://www.w3.org/2000/svg" width="950" height="610"><rect width="950" height="610" fill="#c7bda6"/><path d="M450 0v610m4 -610v610" stroke="#95866c" fill="none" stroke-width="3"/><path d="M45 29h389m47 0h423M42 63h394m47 0h421M44 98h388m53 0h420M44 139h387m55 0h418M44 181h389m51 0h420M44 224h389m51 0h420M44 267h389m51 0h420M44 310h389m51 0h420M44 353h389m51 0h420M44 396h389m51 0h420M44 439h389m51 0h420M44 482h389m51 0h420M44 525h389m51 0h420M44 568h389m51 0h420" fill="none" stroke="#aaa58f" stroke-width="2"/><path d="M85 21v560m-5 -560v560m464 -560v560m-5 -560v560" stroke="#b69480" fill="none" stroke-width="2"/></svg>'
	_surface(scene,Vector3(-.05,.082,0),Vector2(3.43,2.34),"leaf",leaf)
	var bus:=_document("bus_strip")
	var bus_size:Vector2=PAPER_SIZES.bus_strip
	_paper(bus,Vector3.ZERO,Vector3(bus_size.x,.014,bus_size.y),Color("#c5b095"),.38)
	var stub:='<path d="M7 8h346v48H7z" fill="#956d4c"/><g fill="#f1e0c0"><path d="M23 26h52l7 18H19z"/><circle cx="32" cy="44" r="5"/><circle cx="69" cy="44" r="5"/></g><path d="M29 31h10m5 0h10m6 0h10" stroke="#956d4c" stroke-width="5"/><path d="M12 194h336" stroke="#745942" stroke-width="2" stroke-dasharray="4 5"/><path d="M22 213h42m12 0h20m9 0h62" stroke="#977d62" stroke-width="4"/>'
	_page_plate(bus,"bus_strip",Vector2i(360,265),"#ddccaa","#695340",stub)
	_typeset(bus,Vector3(.12,.023,-.26),"No  0047","เลขที่  ๐๐๔๗",.00165,Color("#f9efdb"))
	_typeset(bus,Vector3(0,.023,-.059),"LAST BUS","รถเที่ยวสุดท้าย",.00227)
	_typeset(bus,Vector3(0,.023,.118),"DEPARTED","ออกแล้ว",.00214)
	var dispatch:=_document("ferry_notice")
	var dispatch_size:Vector2=PAPER_SIZES.ferry_notice
	_paper(dispatch,Vector3.ZERO,Vector3(dispatch_size.x,.018,dispatch_size.y),Color("#c1c6b8"),.26)
	var ferry:='<g fill="none" stroke="#546b67"><path d="M23 20h345m-345 7h345" stroke-width="3"/><path d="M56 183h277l-28 21H90z" fill="#526963"/><path d="M87 175l13-27h156l14 27zM115 148v28m30-28v28m30-28v28m30-28v28m30-28v28m33 4h39l-9-16h-23m-122-17v-14m-11 0h53" stroke-width="4"/><path d="M42 214q21-6 43 0t43 0 43 0 43 0 43 0 43 0 43 0" stroke-width="2"/></g><g transform="rotate(-6 197 304)" fill="none" stroke="#9e453a"><rect x="32" y="270" width="330" height="84" rx="5" stroke-width="7"/><rect x="42" y="280" width="310" height="64" rx="2" stroke-width="1.5"/></g><path d="M38 374h96m13 0h35m90 0h78" stroke="#79908a" stroke-width="2"/>'
	_page_plate(dispatch,"ferry_notice",Vector2i(390,410),"#d4d8c9","#53706c",ferry)
	_typeset(dispatch,Vector3(0,.024,-.48),"UPPER PIER","ท่าบน",.00285)
	_typeset(dispatch,Vector3(0,.024,.093),"PASSENGER FERRY","เรือโดยสาร",.0022)
	_typeset(dispatch,Vector3(0,.024,.356),"CANCELED","งดเที่ยว",.00362,Color("#923d32"))
	(dispatch.get_child(-1) as Label3D).rotation.y=.105
	var receipt:=_document("ice_receipt")
	var receipt_size:Vector2=PAPER_SIZES.ice_receipt
	_paper(receipt,Vector3.ZERO,Vector3(receipt_size.x,.015,receipt_size.y),Color("#e5dcc5"),.68)
	var ice:='<path d="M24 26h349v8H24z" fill="#45615b"/><path d="M26 113h345m-345 6h345M26 344h345m-345 7h345" stroke="#8e9785" fill="none" stroke-width="2"/><g fill="#a1b5a9" stroke="#4a625d" stroke-width="3"><path d="M132 181l13-25 28 7 10 24m-9 0l17-39 28 6 12 34m-3 0l13-23 19 12 3 12"/><path d="M120 185q78-13 150 1l-15 50q-56 12-119-1z" fill="#cab58b"/><path d="M126 199q62 10 140 0m-136 13q54 10 131 0m-104-22l6 45m20-46 2 47m25-47-3 48m27-47-6 46" fill="none"/></g><path d="M32 401h192m-191 49h140m-140 31h105M32 493h137" stroke="#aaa58f" stroke-width="2"/>'
	_page_plate(receipt,"ice_receipt",Vector2i(400,548),"#e9e2ce","#7d725d",ice)
	_typeset(receipt,Vector3(0,.024,-.66),"RICE RECEIPT","ใบรับข้าว",.00335,Color("#36574f"))
	_typeset(receipt,Vector3(0,.024,-.49),"AFTER THE BUS","หลังรถออก",.00218)
	_typeset(receipt,Vector3(0,.024,.086),"3 BASKETS","๓ เข่ง",.00335)
	_typeset(receipt,Vector3(0,.024,.377),"LOWER PIER","ท่าล่าง",.00326)
	stamp=Node3D.new();receipt.add_child(stamp);stamp.position=Vector3(.34,.014,.64)
	var ridges:PackedStringArray=[]
	for i in 12:
		var r:=6+i*3
		ridges.append('<path d="M%d 79c%d -6 %d -38 0 -52c%d -16 %d 0 %d 22q1 18 -9 31" />'%[52-r/2,r/3,r/2,r,-r/2,-r/3])
	var fingerprint:='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100"><g transform="rotate(23 50 50)" fill="none" stroke="#874735" stroke-width="1.8" opacity=".85">%s</g></svg>'%"".join(ridges)
	_surface(stamp,Vector3(0,.007,0),Vector2(.46,.49),"thumb",fingerprint)
	hinge=Node3D.new();scene.add_child(hinge);hinge.position=Vector3(0,.147,-.747)
	_paper(hinge,Vector3(.55,.004,.782),Vector3(1.20,.023,1.59),Color("#c7ac7b"),.82)
	_box(hinge,Vector3(.55,.021,.98),Vector3(1.20,.013,.05),PAPER.darkened(.22))
	_print(hinge,Vector3(.56,.023,.39),tx("DELIVERY RECEIPT","ใบรับของ"),.0034)
	token=Node3D.new();scene.add_child(token);token.position=TOKEN_AT+Vector3.UP*.038
	_disc(token,Vector3.ZERO,.198,.043,BRASS,.64)
	_disc(token,Vector3.UP*.023,.156,.006,BRASS.lightened(.21),.48)
	_disc(token,Vector3.UP*.029,.058,.008,INK)
	_print(token,Vector3(0,.037,.108),"04",.0026)
	_disc(scene,TOKEN_TRAY-Vector3.UP*.04,.25,.024,Color("#554638"),.14)

func _document(id:String)->Node3D:
	var doc:=Node3D.new()
	doc.name=id
	scene.add_child(doc)
	doc.position=PAGE_CENTRES[id]
	document_nodes[id]=doc
	return doc

func _tiny_name(id:String)->String:
	match id:
		"bus_strip":return tx("Bus strip","ตั๋วรถ")
		"ferry_notice":return tx("Ferry notice","ใบแจ้งงดเรือ")
	return tx("Rice receipt","ใบรับข้าว")

func _pan_from_lens_center(id:String,center:Vector2)->Vector2:
	var size:Vector2=PAPER_SIZES[id]
	return Vector2((center.x-.5)*size.x,(center.y-.5)*size.y)

func _load_lens_state()->void:
	if document_id.is_empty() or not PAPER_SIZES.has(document_id):return
	zoom=WORKSPACE.lens_zoom(deduction_state,document_id,DEDUCTION.DOC_IDS)
	pan=_pan_from_lens_center(document_id,WORKSPACE.lens_center(deduction_state,document_id,DEDUCTION.DOC_IDS))

func _lens_uv()->Vector2:
	if document_id.is_empty():return Vector2(.5,.5)
	return WORKSPACE.lens_center(deduction_state,document_id,DEDUCTION.DOC_IDS)

func _pin_count_for_document(id:String)->int:
	var count:=0
	for row:Dictionary in deduction_state.get("pins",[]):
		if str(row.get("document",""))==id:count+=1
	return count

func _footer(label:String,id:String)->Button:
	var button:=_button(label,id)
	if id in ["overview","turn","zoom_in","zoom_out","mark","remove_pin","compare_pins"] or id.begins_with("pin:"):
		if not is_instance_valid(shortcuts) or shortcuts.get_parent()!=buttons:
			shortcuts=HFlowContainer.new();shortcuts.add_theme_constant_override("h_separation",4);buttons.add_child(shortcuts)
		shortcuts.add_child(button)
	else:
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT;button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		buttons.add_child(button)
	return button

func _reading_aid(page:Dictionary)->String:
	var controls:=tx("Drag to pan. Tap paper to pin that spot; tap a pin to remove it.","ลากเพื่อเลื่อนดู แตะกระดาษเพื่อปักหมุดจุดนั้น และแตะหมุดเดิมเพื่อถอนออก")
	if zoom<WORKSPACE.READ_ZOOM:
		return tx("Zoom in to read the print. ","ขยายเข้าไปเพื่ออ่านตัวพิมพ์ ")+controls
	return "  ·  ".join(page.lines)+"\n"+controls

func _refresh_reading_aid()->void:
	if not is_instance_valid(readable) or stage!=2 or document_id.is_empty():return
	readable.text=_reading_aid(DEDUCTION.document(document_id,locale))
	readable.show()

func _quality_label(quality:String)->String:
	match quality:
		"strong":return tx("Evidence quality: strong — the pinned details are precise and coherent.","คุณภาพหลักฐาน: แข็งแกร่ง — รายละเอียดที่ปักหมุดตรงจุดและสอดคล้องกัน")
		"adequate":return tx("Evidence quality: adequate — usable, but some evidence is broad or unfocused.","คุณภาพหลักฐาน: พอใช้ — ใช้ประกอบได้ แต่บางส่วนยังกว้างหรือไม่ตรงจุด")
	return tx("Evidence quality: incomplete — the pins do not yet support a conclusion.","คุณภาพหลักฐาน: ยังไม่ครบ — จุดที่ปักหมุดยังไม่รองรับข้อสรุป")

func _step()->void:
	for item:Node in buttons.get_children():buttons.remove_child(item);item.queue_free()
	readable.hide()
	var pin_count:int=deduction_state.pins.size()
	doc_count.visible=stage in [2,3]
	doc_count.text=tx("%d pinned","ปักหมุด %d จุด")%[pin_count]
	doc_count.accessibility_name=doc_count.text
	match stage:
		0:
			row_label.text=tx("A brass token weighs down the receipt.","เหรียญทองเหลืองทับใบรับของอยู่")
			_footer(tx("Slide the token","เลื่อนเหรียญ"),"shift")
		1:
			row_label.text=tx("Lift the fold without tearing the paper.","ยกรอยพับโดยไม่ให้กระดาษขาด")
			_footer(tx("Lift the fold","ยกรอยพับ"),"fold")
		2:
			row_label.text=tx("Open a paper. Pin details you consider suspicious.","เปิดเอกสาร แล้วปักหมุดรายละเอียดที่สงสัย")
			if document_id.is_empty():
				for id:String in DEDUCTION.DOC_IDS:
					_footer(_tiny_name(id)+("  ✓" if id in deduction_state.seen else ""),"inspect:"+id)
			else:
				var page:=DEDUCTION.document(document_id,locale)
				row_label.text=page.title
				readable.text=_reading_aid(page)
				readable.show()
				_footer(tx("Desk","โต๊ะ"),"overview")
				_footer(tx("Turn ↻","พลิก ↻"),"turn")
				_footer("−","zoom_out").accessibility_name=tx("Zoom out","ย่อ")
				_footer("+","zoom_in").accessibility_name=tx("Zoom in","ขยาย")
				_footer(tx("Pin detail","ปักหมุดรายละเอียด"),"mark")
				if _pin_count_for_document(document_id)>0:
					_footer(tx("Remove nearest pin","ถอนหมุดที่ใกล้สุด"),"remove_pin")
			if DEDUCTION.view(deduction_state,locale).can_compare:
				_footer(tx("Compare pinned evidence","เทียบหลักฐานที่ปักหมุด"),"compare")
		3:
			var view:=DEDUCTION.view(deduction_state,locale)
			if paper_feedback.is_empty():
				if view.comparison_satisfied:
					row_label.text=tx("Select a conclusion, then confirm it.","เลือกข้อสรุป แล้วกดยืนยัน")
				else:
					row_label.text=tx("Choose two pinned details to compare.","เลือกหมุดสองจุดเพื่อเทียบกัน")
					readable.text=tx("Pins are your own marks. Compare a pair from different papers; the ledger will not grade a pin while you place it.","หมุดคือสิ่งที่คุณเลือกเอง ลองเทียบหมุดสองจุดจากเอกสารคนละฉบับ สมุดจะไม่ตัดสินว่าหมุดถูกหรือผิดระหว่างปัก")
					if not view.comparisons.is_empty():
						readable.text+="\n"+tx("That pairing did not form a useful cross-record link. Try another pair or revise the pins.","การจับคู่นั้นยังไม่เป็นเส้นเชื่อมข้ามเอกสารที่ใช้ได้ ลองอีกคู่หรือแก้ตำแหน่งหมุด")
					readable.show()
			else:
				match feedback_status:
					"verified":row_label.text=tx("Conclusion supported","ข้อสรุปได้รับการรองรับ")
					"unsupported":row_label.text=tx("Conclusion not supported","หลักฐานไม่รองรับข้อสรุปนี้")
					_:row_label.text=tx("Evidence incomplete","หลักฐานยังไม่ครบ")
				readable.text=paper_feedback+"\n"+_quality_label(feedback_quality)
				readable.show()
			if not view.proof and not view.comparison_satisfied:
				for pin_row:Dictionary in view.pins:
					var pin_marker:="●" if pin_row.selected else ("◆" if pin_row.compared else "○")
					var pin_text:=pin_marker+"  "+tx("Pin","หมุด")+" "+str(pin_row.ordinal)+" · "+str(pin_row.title)
					var chip:=_footer(pin_text,"pin:"+str(pin_row.id))
					chip.accessibility_name=pin_text
					chip.tooltip_text=pin_text
				if view.selected_pins.size()==2:
					_footer(tx("Compare selected pins","เทียบหมุดที่เลือก"),"compare_pins")
			var selected:=str(view.selection)
			for option:Dictionary in view.conclusions:
				var claim:String=option.title
				var choice_no:int=DEDUCTION.CONCLUSIONS.keys().find(option.id)
				var marker:="●" if selected==option.id else "○"
				var decision:=_footer(marker+"  "+(["ก","ข","ค"] if locale=="th" else ["A","B","C"])[choice_no]+"    "+claim,"choose:"+option.id)
				decision.accessibility_name=option.title
				decision.tooltip_text=option.title
				decision.disabled=view.proof
			if not view.conclusions.is_empty():
				var confirm:=_footer(tx("Confirm conclusion","ยืนยันข้อสรุป"),"confirm")
				confirm.disabled=selected.is_empty() or view.proof
			if view.proof:
				_footer(tx("Continue","ไปต่อ"),"continue")
			else:
				var review:=_footer(tx("↶  Revise evidence or pins","↶  แก้หลักฐานหรือตำแหน่งหมุด"),"review")
				review.add_theme_font_size_override("font_size",15);review.add_theme_stylebox_override("normal",_ink_style(Color.TRANSPARENT,RULE))
		4:
			row_label.text=tx("What will you keep in your field notes?","ขิมจะเก็บอะไรไว้ในบันทึกภาคสนาม")
			readable.text=DEDUCTION.view(deduction_state,locale).testimony;readable.show()
			for policy:Dictionary in DEDUCTION.view(deduction_state,locale).policies:
				_footer(policy.title,"file:"+policy.id)
	var preferred:=""
	if stage==2 and not document_id.is_empty():
		preferred="compare" if DEDUCTION.view(deduction_state,locale).can_compare else ("turn" if document_id in deduction_state.seen else "mark")
	elif stage==3:
		var view:=DEDUCTION.view(deduction_state,locale)
		if not str(deduction_state.selection).is_empty() and deduction_state.verdict.is_empty():preferred="confirm"
		elif not view.comparison_satisfied:
			if view.selected_pins.size()==2:preferred="compare_pins"
			else:
				for pin_row:Dictionary in view.pins:
					if not pin_row.selected:
						preferred="pin:"+str(pin_row.id)
						break
		elif not view.conclusions.is_empty():preferred="choose:"+str(view.conclusions[0].id)
	for control:Button in buttons.find_children("*","Button",true,false):
		if not control.disabled and (preferred.is_empty() or control.get_meta("playtest_arg","")==preferred):
			control.grab_focus()
			break

func _arrange(compare:bool)->void:
	if is_instance_valid(sheet_motion):sheet_motion.kill()
	document_points=((POCKET_CENTRES if compact else COMPARE_CENTRES) if compare else PAGE_CENTRES).duplicate()
	_isolate_reading_sheet()
	hinge.visible=not compare
	token.visible=not compare
	if not reduced:sheet_motion=scene.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for id:String in DEDUCTION.DOC_IDS:
		var page:Node3D=document_nodes[id]
		var pinned:bool=deduction_state.seen.has(id)
		var goal:Vector3=document_points[id] if not compare or pinned else PAGE_CENTRES[id]
		page.visible=not compare or pinned
		if reduced:
			page.position=goal
			page.rotation=Vector3(0,_paper_angle(id) if compare else 0.,0)
		else:
			sheet_motion.tween_property(page,"position",goal,.32)
			sheet_motion.tween_property(page,"rotation",Vector3(0,_paper_angle(id) if compare else 0.,0),.21)

func _paper_angle(id:String)->float:
	return -.046 if id=="bus_strip" else (.018 if id=="ferry_notice" else -.023)

func _isolate_reading_sheet(id:String="")->void:
	# A cancellation stamped on a neighbouring slip must never be mistaken for
	# a cancellation of the document being read. Overview restores all originals.
	for paper_id:String in document_nodes:
		document_nodes[paper_id].visible=id.is_empty() or paper_id==id
	hinge.visible=id.is_empty() and stage<3
	token.visible=id.is_empty() and stage<3

func _focus_page(id:String,turn_sheet:=false)->void:
	if not DEDUCTION.DOC_IDS.has(id):return
	document_id=id
	deduction_state=DEDUCTION.inspect_document(deduction_state,id)
	_isolate_reading_sheet(id)
	_load_lens_state()
	phase=PHASE_PIN
	if turn_sheet and not reduced:
		var paper:Node3D=document_nodes[id]
		if is_instance_valid(sheet_motion):sheet_motion.kill()
		for page_id:String in DEDUCTION.DOC_IDS:
			var other:Node3D=document_nodes[page_id]
			other.rotation=Vector3.ZERO;other.position=PAGE_CENTRES[page_id]
		var rest:Vector3=PAGE_CENTRES[id]
		paper.position=rest+Vector3.UP*.12
		paper.rotation=Vector3(-.32,0,.11)
		sheet_motion=paper.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sheet_motion.tween_property(paper,"position",rest,.29)
		sheet_motion.tween_property(paper,"rotation",Vector3.ZERO,.29)
	_reframe_book()
	handling.emit()
	_step()

func _clear_pin_visuals()->void:
	for pin:Node in pin_visuals:
		if is_instance_valid(pin):pin.queue_free()
	pin_visuals.clear()
	document_marks.clear()
	pin_nodes.clear()

func _build_mark(id:String,uv:=Vector2.INF,pin_id:="")->void:
	if not document_nodes.has(id):return
	var doc:Node3D=document_nodes[id]
	var size:Vector2=PAPER_SIZES[id]
	var mark:Node3D
	if uv.is_finite():
		# Player-placed pin: position is evidence markup only, never a correctness cue.
		var pin:=Node3D.new()
		doc.add_child(pin)
		pin.position=Vector3((uv.x-.5)*size.x,.034,(uv.y-.5)*size.y)
		_disc(pin,Vector3.ZERO,.032,.012,RUST,.72)
		_disc(pin,Vector3.UP*.014,.012,.018,BRASS.lightened(.16),.64)
		if not pin_id.is_empty():
			pin.name=pin_id
			pin.set_meta("pin_id",pin_id)
			pin_nodes[pin_id]=pin
			var selected:Array=deduction_state.workspace.get("selected_pins",[])
			var compared:=WORKSPACE.compared_pin_ids(deduction_state)
			if selected.has(pin_id):_disc(pin,Vector3.UP*.004,.047,.005,BRASS.lightened(.24),.7)
			elif compared.has(pin_id):_disc(pin,Vector3.UP*.004,.042,.004,Color("#5f716a"),.48)
		mark=pin
	else:
		# Legacy saves only recorded a whole-document brass clip in the corner.
		var clip:=_box(doc,Vector3(-size.x*.5+.07,.025,-size.y*.5+.055),Vector3(.092,.018,.057),BRASS)
		clip.rotation.y=-.21
		mark=clip
	pin_visuals.append(mark)
	if not document_marks.has(id):document_marks[id]=mark

func _rebuild_pin_visuals()->void:
	_clear_pin_visuals()
	if not is_instance_valid(scene):return
	for legacy:String in deduction_state.get("broad",[]):
		_build_mark(legacy)
	for row:Dictionary in deduction_state.get("pins",[]):
		var id:=str(row.get("document",""))
		var atv:Variant=row.get("at",[])
		if not document_nodes.has(id) or not atv is Array or atv.size()<2:continue
		_build_mark(id,Vector2(float(atv[0]),float(atv[1])),str(row.get("id","")))

func _pin_document(id:String,uv:Vector2)->bool:
	var before:int=deduction_state.pins.size()
	if str(deduction_state.workspace.get("active_document",""))!=id:return false
	deduction_state=DEDUCTION.pin_active_workspace(deduction_state,uv)
	if deduction_state.pins.size()==before:return false
	_rebuild_pin_visuals()
	handling.emit()
	_step()
	return true

func _pin_at_screen(at:Vector2)->bool:
	if document_id.is_empty() or not document_nodes.has(document_id) or not is_instance_valid(lens):return false
	var origin:=lens.project_ray_origin(at)
	var normal:=lens.project_ray_normal(at)
	if absf(normal.y)<.0001:return false
	var doc:Node3D=document_nodes[document_id]
	var plane_y:=doc.global_position.y+.045
	var travel:=(plane_y-origin.y)/normal.y
	if travel<0.:return false
	var local:=doc.to_local(origin+normal*travel)
	var size:Vector2=PAPER_SIZES[document_id]
	var normalized:=Vector2(local.x/size.x+.5,local.z/size.y+.5)
	if normalized.x<0. or normalized.x>1. or normalized.y<0. or normalized.y>1.:return false
	for row:Dictionary in deduction_state.get("pins",[]):
		if str(row.get("document",""))!=document_id:continue
		var atv:Variant=row.get("at",[])
		if atv is Array and atv.size()>=2 and Vector2(float(atv[0]),float(atv[1])).distance_to(normalized)<WORKSPACE.PIN_MERGE:
			deduction_state=DEDUCTION.remove_pin(deduction_state,str(row.get("id","")))
			_rebuild_pin_visuals()
			handling.emit()
			_step()
			return true
	return _pin_document(document_id,normalized)

func pan_page(delta:Vector2)->void:
	if not active or stage!=2 or document_id.is_empty():return
	var size:Vector2=PAPER_SIZES[document_id]
	deduction_state=DEDUCTION.pan_workspace(deduction_state,Vector2(delta.x/maxf(.1,size.x),delta.y/maxf(.1,size.y)))
	_load_lens_state()
	_reframe_book()

func _pan_sheet(delta:Vector2)->void:
	if document_id.is_empty() or not is_instance_valid(body) or not is_instance_valid(lens):return
	var scale:=lens.size/maxf(1.,body.size.y)
	pan_page(Vector2(-delta.x,delta.y)*scale)

func _mark_page()->void:
	if document_id.is_empty():return
	_pin_document(document_id,_lens_uv())

func _remove_nearest_pin()->void:
	if document_id.is_empty():return
	var before:int=deduction_state.pins.size()
	deduction_state=DEDUCTION.remove_nearest_pin(deduction_state,_lens_uv())
	if deduction_state.pins.size()==before:return
	_rebuild_pin_visuals()
	handling.emit()
	_step()

func flow_state()->String:return phase

func adjust_zoom(multiplier:float)->void:
	if not active or stage!=2 or document_id.is_empty():return
	deduction_state=DEDUCTION.adjust_workspace_zoom(deduction_state,multiplier)
	_load_lens_state()
	_reframe_book()
	_refresh_reading_aid()

func _input(event:InputEvent)->void:
	if not active or stage!=2 or document_id.is_empty():return
	var move:=Vector2.ZERO
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT:move=Vector2(-.065,0.)
			KEY_RIGHT:move=Vector2(.065,0.)
			KEY_UP:move=Vector2(0.,-.065)
			KEY_DOWN:move=Vector2(0.,.065)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:move=Vector2(-.065,0.)
			JOY_BUTTON_DPAD_RIGHT:move=Vector2(.065,0.)
			JOY_BUTTON_DPAD_UP:move=Vector2(0.,-.065)
			JOY_BUTTON_DPAD_DOWN:move=Vector2(0.,.065)
	elif event is InputEventJoypadMotion and absf(event.axis_value)>.42:
		var direction:=1. if event.axis_value>0. else -1.
		if event.axis==JOY_AXIS_LEFT_X:move=Vector2(direction*.045,0.)
		elif event.axis==JOY_AXIS_LEFT_Y:move=Vector2(0.,direction*.045)
	if not move.is_zero_approx():
		pan_page(move)
		get_viewport().set_input_as_handled()

func deduction_snapshot()->Dictionary:
	return DEDUCTION.restore(deduction_state)

func turn(command:String)->void:
	if not active:return
	if command=="close":
		dismiss();closed.emit();return
	if stage==2:
		if command.begins_with("inspect:"):
			_focus_page(command.trim_prefix("inspect:"))
		elif command=="overview":
			deduction_state=DEDUCTION.close_inspection(deduction_state)
			document_id="";zoom=1.;pan=Vector2.ZERO;phase=PHASE_INSPECT;_isolate_reading_sheet();_reframe_book();_step()
		elif command in ["turn","back_page"]:
			var index:=DEDUCTION.DOC_IDS.find(document_id)
			if index<0:_focus_page(DEDUCTION.DOC_IDS[0]);return
			_focus_page(DEDUCTION.DOC_IDS[posmod(index+(1 if command=="turn" else -1),DEDUCTION.DOC_IDS.size())],true)
		elif command=="mark":
			_mark_page()
		elif command=="remove_pin":
			_remove_nearest_pin()
		elif command=="compare" and DEDUCTION.view(deduction_state,locale).can_compare:
			deduction_state=DEDUCTION.begin_compare(deduction_state)
			stage=3;phase=PHASE_COMPARE;document_id="";zoom=1.;pan=Vector2.ZERO;paper_feedback="";feedback_status="";feedback_quality=""
			_arrange(true);_reframe_book();_step()
		elif command=="zoom_in":adjust_zoom(1.25)
		elif command=="zoom_out":adjust_zoom(.8)
		return
	if stage==3:
		if command=="review":
			if deduction_state.verdict.is_empty():
				deduction_state=DEDUCTION.revise(deduction_state)
				stage=2;phase=PHASE_INSPECT;paper_feedback="";feedback_status="";feedback_quality="";_arrange(false);_step()
		elif command.begins_with("pin:"):
			deduction_state=DEDUCTION.toggle_compare_pin(deduction_state,command.trim_prefix("pin:"))
			_rebuild_pin_visuals()
			handling.emit()
			_step()
		elif command=="compare_pins":
			var before:int=deduction_state.workspace.get("comparisons",[]).size()
			deduction_state=DEDUCTION.compare_selected_pins(deduction_state)
			if deduction_state.workspace.get("comparisons",[]).size()!=before:handling.emit()
			_rebuild_pin_visuals()
			_step()
		elif command.begins_with("choose:"):
			deduction_state=DEDUCTION.select(deduction_state,command.trim_prefix("choose:"))
			if not deduction_state.selection.is_empty():phase=PHASE_CONFIRM
			paper_feedback="";feedback_status="";feedback_quality=""
			_step()
		elif command=="confirm":
			var verdict:=DEDUCTION.confirm(deduction_state,locale)
			deduction_state=verdict.state
			paper_feedback=verdict.feedback
			feedback_status=verdict.status
			feedback_quality=verdict.quality
			if not paper_feedback.is_empty():phase=PHASE_FEEDBACK
			if verdict.status=="verified":handling.emit()
			_step()
		elif command=="continue" and deduction_state.verdict==DEDUCTION.PROOF:
			stage=4;phase=PHASE_FILE;handling.emit();_step()
		return
	if stage==4:
		if command.begins_with("file:"):
			var filing:=DEDUCTION.file(deduction_state,command.trim_prefix("file:"),locale)
			if filing.status=="filed":
				deduction_state=filing.state
				dismiss();completed.emit()
		return
	if (command!="shift" or stage!=0) and (command!="fold" or stage!=1):return
	if stage==0:
		if reduced:token.position=TOKEN_TRAY
		else:
			token_motion=token.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			token_motion.tween_property(token,"position",TOKEN_TRAY,.24)
	else:
		if reduced:hinge.rotation.x=-2.84
		else:
			fold_motion=hinge.create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
			fold_motion.tween_property(hinge,"rotation:x",-2.84,.30)
	stage+=1
	handling.emit()
	_step()

func _desk_input(event:InputEvent)->void:
	if not active:return
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index]=event.position
			if touch_owner<0:touch_owner=event.index;_desk_down(event.position)
			if fingers.size()==2 and stage==2 and not document_id.is_empty():
				pinching=true
				var active_two:=fingers.values()
				pinch_span=maxf(1.,Vector2(active_two[0]).distance_to(active_two[1]))
				pinch_zoom=zoom
				press_kind=""
		else:
			fingers.erase(event.index)
			if not pinching and event.index==touch_owner:_desk_up(event.position)
			if event.index==touch_owner:touch_owner=-1
			if fingers.is_empty():pinching=false
		body.accept_event()
	elif event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index]=event.position
		if pinching and fingers.size()==2:
			var active_two:=fingers.values()
			var target_zoom:=clampf(pinch_zoom*Vector2(active_two[0]).distance_to(active_two[1])/pinch_span,WORKSPACE.MIN_ZOOM,WORKSPACE.MAX_ZOOM)
			deduction_state=DEDUCTION.set_workspace_zoom(deduction_state,target_zoom)
			_load_lens_state()
			_reframe_book()
			_refresh_reading_aid()
		elif event.index==touch_owner and press_kind=="page" and zoom>1.08:
			_pan_sheet(event.relative)
		body.accept_event()
	elif event is InputEventMouseMotion and press_kind=="page" and zoom>1.08:
		_pan_sheet(event.relative)
		body.accept_event()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:_desk_down(event.position)
			else:_desk_up(event.position)
			body.accept_event()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			adjust_zoom(1.22 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.22)
			body.accept_event()

func _desk_down(at:Vector2)->void:
	press_start=at
	press_kind=""
	if stage==0 and at.distance_to(lens.unproject_position(token.global_position))<75.:press_kind="shift"
	if stage==1 and at.distance_to(lens.unproject_position(Vector3(.59,.17,.45)))<116.:press_kind="fold"
	if stage==2 and document_id.is_empty():
		var radius:=clampf(float(viewport.size.x)*.155,32.,104.)
		for id:String in DEDUCTION.DOC_IDS:
			var gap:=at.distance_to(lens.unproject_position(document_points[id]))
			if gap<radius:
				radius=gap
				press_kind="inspect:"+id
	elif stage==2:press_kind="page"
	elif stage==3 and not DEDUCTION.view(deduction_state,locale).comparison_satisfied:
		var radius:=42.
		for key:Variant in pin_nodes.keys():
			var pin:Node3D=pin_nodes[key]
			if not is_instance_valid(pin) or not pin.is_visible_in_tree():continue
			var gap:=at.distance_to(lens.unproject_position(pin.global_position))
			if gap<radius:
				radius=gap
				press_kind="pin:"+str(key)

func _desk_up(at:Vector2)->void:
	var start:=press_start;var command:=press_kind
	press_kind=""
	if not start.is_finite():return
	if command=="shift" and (at-start).length()>20.:turn(command)
	elif command=="fold" and at.y<start.y-16.:turn(command)
	elif command.begins_with("inspect:") and start.distance_to(at)<32.:turn(command)
	elif command.begins_with("pin:") and start.distance_to(at)<32.:turn(command)
	elif stage==2 and not document_id.is_empty():
		if start.distance_to(at)<14.:_pin_at_screen(at)
		elif zoom<=1.08 and absf(at.x-start.x)>58. and absf(at.y-start.y)<34.:
			turn("back_page" if at.x>start.x else "turn")
		elif zoom<=1.08:_pan_sheet(at-start)
