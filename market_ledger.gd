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
const PAPER_GRAIN:=preload("res://market_ledger_paper.gdshader")
const BUS_TOUCH:=Vector3(-.88,.112,.30)
const RECEIPT_TOUCH:=Vector3(.57,.139,.37)
var stage:=0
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
var buttons:HBoxContainer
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

func _button(text:String,id:String)->Button:
	var b:=Button.new();b.text=text;b.accessibility_name=text;b.custom_minimum_size.y=44
	b.set_meta("playtest_action","ledger");b.set_meta("playtest_arg",id)
	b.add_theme_font_override("font",glyph_font);b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",_style(Color("#243632"),BRASS))
	b.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,Color("#f5d58b")))
	b.pressed.connect(turn.bind(id))
	return b

func dismiss()->void:
	active=false
	touch_owner=-1
	hide()
	if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func open_book(new_locale:String,reduce:bool)->void:
	if is_instance_valid(panel):
		remove_child(panel);panel.queue_free()
	stage=0;locale=new_locale;reduced=reduce;active=true;touch_owner=-1
	press_kind="";press_start=Vector2.INF
	var compact:=get_viewport().get_visible_rect().size.x<640.
	panel=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_style(Color("#152328f5"),Color("#826a42"),8 if compact else 22))
	add_child(panel)
	panel.anchor_left=.03 if compact else .15
	panel.anchor_right=.97 if compact else .85
	panel.anchor_top=.07 if compact else .06
	panel.anchor_bottom=.93 if compact else .94
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	panel.add_child(content)
	var cap:=HBoxContainer.new();content.add_child(cap)
	var title:=_label(tx("Mali’s ice ledger","บัญชีน้ำแข็งของป้ามะลิ"),25,PAPER)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;cap.add_child(title)
	cap.add_child(_button(tx("Leave","วางคืน"),"close"))
	body=SubViewportContainer.new();body.stretch=true
	body.custom_minimum_size=Vector2(230 if compact else 280,180);body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.gui_input.connect(_desk_input)
	body.resized.connect(_reframe_book)
	content.add_child(body)
	viewport=SubViewport.new();viewport.own_world_3d=true;viewport.msaa_3d=Viewport.MSAA_DISABLED
	body.add_child(viewport)
	scene=Node3D.new();viewport.add_child(scene)
	_book()
	_reframe_book.call_deferred()
	row_label=_label("",17,PAPER);content.add_child(row_label)
	buttons=HBoxContainer.new();content.add_child(buttons)
	buttons.add_theme_constant_override("separation",8)
	show();_step()

func _reframe_book()->void:
	if not active or not is_instance_valid(lens) or not is_instance_valid(body):return
	var aspect:=body.size.x/maxf(1.,body.size.y)
	lens.size=maxf(4.32,2.66*aspect)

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

func _print(parent:Node3D,at:Vector3,line:String,py:=.0042,col:=INK)->void:
	var tag:=Label3D.new()
	tag.text=line;tag.pixel_size=py;tag.font_size=55;tag.font=glyph_font
	tag.outline_size=0;tag.modulate=col;tag.rotation_degrees.x=-90.
	tag.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	parent.add_child(tag);tag.position=at

func _book()->void:
	var env:=WorldEnvironment.new();var lighting:=Environment.new()
	lighting.background_mode=Environment.BG_COLOR;lighting.background_color=Color("#302a22")
	lighting.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;lighting.ambient_light_color=Color("#e2cda9")
	lighting.ambient_light_energy=.37;env.environment=lighting;scene.add_child(env)
	var lamp:=DirectionalLight3D.new();lamp.light_color=Color("#ffdc99");lamp.light_energy=.84
	lamp.rotation_degrees=Vector3(-56,-27,-5);lamp.shadow_enabled=true;scene.add_child(lamp)
	lens=Camera3D.new();lens.projection=Camera3D.PROJECTION_ORTHOGONAL;lens.keep_aspect=Camera3D.KEEP_WIDTH;lens.size=4.5;lens.position=Vector3(0,4.9,3.4)
	scene.add_child(lens);lens.look_at(Vector3(0,.1,0),Vector3.UP);lens.current=true
	for i in 10:
		var x:=float(i-5)*.53
		_box(scene,Vector3(x,-.1,0),Vector3(.508,.18,4.),TEAK.lightened((i%4)*.026))
		for j in range(6):
			var ox:=float(posmod(i*7+j*3,13)-6)*.029
			var ov:=float(posmod(i*11+j*13,67)-33)*.046
			_box(scene,Vector3(x+ox,-.009,ov),Vector3(.006,.002,.39+float(j%4)*.105),TEAK.lightened(.055))
	_box(scene,Vector3(-.15,.008,0),Vector3(3.25,.075,2.29),Color("#394b45"))
	for quarter:Vector2 in [Vector2(-1.71,-1.09),Vector2(1.42,-1.09),Vector2(-1.71,1.08),Vector2(1.42,1.08)]:
		_box(scene,Vector3(quarter.x,.049,quarter.y),Vector3(.104,.018,.091),BRASS.darkened(.22))
		_disc(scene,Vector3(quarter.x,.061,quarter.y),.022,.008,BRASS)
	for j in 4:
		_box(scene,Vector3(-.14,.050+.006*j,0),Vector3(3.12-.013*j,.007,2.17-.011*j),Color("#d4ba8a").lightened(float(j)*.015))
	_box(scene,Vector3(-.14,.072,0),Vector3(3.067,.018,2.12),PAPER.darkened(.14))
	_paper(scene,Vector3(-.14,.085,0),Vector3(2.99,.012,2.09),Color("#c4aa78"),.56)
	_box(scene,Vector3(-.20,.099,0),Vector3(.045,.018,2.06),Color("#6c4d37"))
	for i in 14:
		_box(scene,Vector3(-.195,.114,-.9+float(i)*.137),Vector3(.09,.007,.023),BRASS.darkened(.22))
	_paper(scene,Vector3(-.92,.104,-.04),Vector3(1.13,.009,1.67),Color("#c8bea2"),.24).rotation.y=-.025
	_print(scene,Vector3(-.89,.112,-.74),tx("BUS STRIP","ตั๋วรถ"),.0041)
	_print(scene,Vector3(-.89,.112,-.46),tx("LAST BUS","รถเที่ยวสุดท้าย"),.0033)
	_print(scene,Vector3(-.96,.112,.48),tx("No receipt stamp","ไม่มีตรารับของ"),.0027,RUST)
	for j in 7:
		_box(scene,Vector3(-.92,.095,-.25+j*.09),Vector3(.89,.005,.008),Color("#ab9c78"))
	_paper(scene,Vector3(.55,.119,.04),Vector3(1.22,.019,1.53),Color("#e5cca0"),.75).rotation.y=.02
	_print(scene,Vector3(.55,.137,-.48),tx("AFTER THE BUS","หลังรถออก"),.00355)
	_print(scene,Vector3(.55,.137,-.08),tx("3  ICE BASKETS","น้ำแข็ง ๓ เข่ง"),.0036)
	_print(scene,Vector3(.60,.138,.37),tx("LOWER LANDING","ท่าล่าง"),.00325,RUST)
	stamp=Node3D.new();scene.add_child(stamp);stamp.position=Vector3(.97,.135,.64)
	for i in 5:
		var ring:=TorusMesh.new();ring.inner_radius=.025+i*.026;ring.outer_radius=.033+i*.026
		ring.rings=20;ring.ring_segments=5
		var part:=_part(stamp,ring,Vector3.ZERO,_mat(RUST.darkened(.1*i)))
		part.scale=Vector3(1.,.14,.72);part.rotation.y=float(i)*.13
	stamp.rotation.y=.4
	hinge=Node3D.new();scene.add_child(hinge);hinge.position=Vector3(0,.147,-.747)
	_paper(hinge,Vector3(.55,.004,.782),Vector3(1.20,.023,1.59),Color("#c7ac7b"),.82)
	_box(hinge,Vector3(.55,.021,.98),Vector3(1.20,.013,.05),PAPER.darkened(.22))
	_print(hinge,Vector3(.56,.023,.39),tx("FERRY RECEIPT","ใบรับของเรือ"),.0034)
	token=Node3D.new();scene.add_child(token);token.position=TOKEN_AT+Vector3.UP*.038
	_disc(token,Vector3.ZERO,.198,.043,BRASS,.64)
	_disc(token,Vector3.UP*.023,.156,.006,BRASS.lightened(.21),.48)
	_disc(token,Vector3.UP*.029,.058,.008,INK)
	_print(token,Vector3(0,.037,.108),"04",.0026)
	_disc(scene,TOKEN_TRAY-Vector3.UP*.04,.25,.024,Color("#554638"),.14)

func _step()->void:
	for item:Node in buttons.get_children():buttons.remove_child(item);item.queue_free()
	match stage:
		0:
			row_label.text=tx("The brass token holds something down.","เหรียญทองเหลืองทับกระดาษอยู่")
			buttons.add_child(_button(tx("Slide the token","เลื่อนเหรียญ"),"shift"))
		1:
			row_label.text=tx("Lift the damp fold. Keep the stamp intact.","ยกรอยพับที่เปียก ระวังตราประทับ")
			buttons.add_child(_button(tx("Lift the fold","ยกรอยพับ"),"fold"))
		2:
			row_label.text=tx("Which slip proves the boat crossed after the bus?","ใบไหนยืนยันว่าเรือข้ามฟากหลังรถออก")
			buttons.add_child(_button(tx("Bus strip","ตั๋วรถ"),"bus"))
			buttons.add_child(_button(tx("Stamped ferry receipt","ใบรับของเรือที่มีตรา"),"copy"))
	if buttons.get_child_count()>0:buttons.get_child(0).grab_focus()

func turn(command:String)->void:
	if not active:return
	if command=="close":
		active=false;hide();closed.emit();return
	if command=="bus" and stage==2:
		row_label.text=tx("No stamp on the bus slip. The dry print is on the other sheet.","ตั๋วรถไม่มีตรา รอยนิ้วมือแห้งอยู่บนกระดาษอีกใบ")
		return
	if command=="copy" and stage==2:
		active=false;hide();completed.emit();return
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
		if event.pressed and touch_owner<0:
			touch_owner=event.index;_desk_down(event.position);body.accept_event()
		elif not event.pressed and touch_owner==event.index:
			touch_owner=-1;_desk_up(event.position);body.accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:_desk_down(event.position)
		else:_desk_up(event.position)
		body.accept_event()

func _desk_down(at:Vector2)->void:
	press_start=at
	press_kind=""
	if stage==0 and at.distance_to(lens.unproject_position(token.global_position))<75.:press_kind="shift"
	if stage==1 and at.distance_to(lens.unproject_position(Vector3(.59,.17,.45)))<116.:press_kind="fold"
	if stage==2:
		var to_receipt:=at.distance_to(lens.unproject_position(RECEIPT_TOUCH))
		var to_bus:=at.distance_to(lens.unproject_position(BUS_TOUCH))
		var margin:=clampf(float(viewport.size.x)*.15,36.,97.)
		if minf(to_receipt,to_bus)<margin:
			press_kind="copy" if to_receipt<to_bus else "bus"

func _desk_up(at:Vector2)->void:
	var start:=press_start;var command:=press_kind
	press_kind=""
	if not start.is_finite():return
	if command=="shift" and (at-start).length()>20.:turn(command)
	elif command=="fold" and at.y<start.y-16.:turn(command)
	elif command in ["copy","bus"] and start.distance_to(at)<32.:turn(command)
