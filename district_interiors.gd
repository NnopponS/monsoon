extends Node3D
## Two authored district places, with continuous world collision and no loading
## screen. Static paint, geometry and labels are baked once, not spawned per use.

const PRINT = preload("res://assets/world/interior-print.svg")
const PAINT_SHADER = preload("res://assets/world/valley_surfaces.gdshader")
const PAINT_ATLAS = preload("res://assets/world/valley_surfaces.jpg")
const THAI_FONT = preload("res://assets/NotoSansThai-Regular.ttf")
const INK := Color("#344142")
const TEAK := Color("#694737")
const RUSSET := Color("#985743")
const BRASS := Color("#caa06a")
const PAPER := Color("#dbba89")
const DUST := Color("#8b806a")
const MINT := Color("#748c79")
const GOLD := Color("#ffab62")
const JADE := Color("#54786f")
const ROOM_DATA := {
	"ticket": {"at":Vector3(-13,0,6), "yaw":PI/2.0, "width":6.65, "depth":6.1, "title":"Ferry Ticket Office", "title_th":"ห้องขายตั๋วเรือ"},
	"annex": {"at":Vector3(98.5,0,-104.8), "yaw":0.0, "width":7.4, "depth":6.55, "title":"Old School Records Annex", "title_th":"ห้องเอกสารโรงเรียนเก่า"}
}
const HEIGHT := 3.26
const DOOR_WIDTH := 1.82
const DOOR_HEIGHT := 2.24
var rooms: Dictionary = {}
var props: Dictionary = {}
var collected: Array[String] = []
var st: SurfaceTool
var ink: SurfaceTool
var built := false
var materials: Dictionary = {}
var sign_font: FontVariation

func build() -> void:
	if built:return
	built=true
	name="DistrictInteriors"
	sign_font=FontVariation.new();sign_font.base_font=ThemeDB.fallback_font;sign_font.fallbacks=[THAI_FONT]
	for id: String in ROOM_DATA:
		var data: Dictionary=ROOM_DATA[id]
		var frame:=Node3D.new();frame.name=id.capitalize()
		add_child(frame);frame.position=data.at;frame.rotation.y=data.yaw
		var body:=StaticBody3D.new();body.name="WallsAndFurniture";frame.add_child(body)
		st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		ink=SurfaceTool.new();ink.begin(Mesh.PRIMITIVE_TRIANGLES)
		var room:= {"root":frame,"body":body,"w":data.width,"d":data.depth,"lamp_on":true,"door_open":false}
		rooms[id]=room
		_shell(id,room)
		if id=="ticket": _ferry(room)
		else: _archive(room)
		_finish(frame,st,false)
		_finish(frame,ink,true)

func _finish(p:Node3D,tool:SurfaceTool,printed:bool) -> void:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.94
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if printed:
		m.albedo_texture=PRINT
		m.emission_enabled=true;m.emission=Color.WHITE;m.emission_texture=PRINT;m.emission_energy_multiplier=.11
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if printed:
		tool.set_material(m)
	else:
		var shellac:=ShaderMaterial.new();shellac.shader=PAINT_SHADER
		shellac.set_shader_parameter("painted_atlas",PAINT_ATLAS)
		tool.set_material(shellac)
	tool.index()
	var n:=MeshInstance3D.new();n.mesh=tool.commit()
	n.name="IllustratedSigns" if printed else "PaintedJoinery"
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(n)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,cell:=1) -> void:
	var n:=(b-a).cross(c-a).normalized()
	if n.length_squared()<.5:return
	var am:=n.abs()
	for v:Vector3 in [a,c,b]:
		var uv:=Vector2(v.x,v.z)
		if am.y<maxf(am.x,am.z):uv=Vector2(v.z if am.x>am.z else v.x,-v.y)
		if cell==2:uv=Vector2(v.x, -v.z if n.z>0.0 else v.z)
		st.set_uv(uv*(.46 if cell==1 else .68));st.set_uv2(Vector2(float(cell),0.0))
		st.set_normal(n);st.set_color(col);st.add_vertex(v)
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,cell:=1) -> void:
	_tri(a,b,c,col,cell);_tri(a,c,d,col,cell)
func _box(p:Vector3,sz:Vector3,c:Color,cell:=1) -> void:
	var m:=p-sz*.5;var n:=p+sz*.5
	var a:=m;var b:=Vector3(n.x,m.y,m.z);var e:=Vector3(m.x,n.y,m.z);var f:=Vector3(n.x,n.y,m.z)
	var u:=Vector3(m.x,m.y,n.z);var v:=Vector3(n.x,m.y,n.z);var x:=Vector3(m.x,n.y,n.z);var y:=n
	_quad(u,v,y,x,c,cell);_quad(b,a,e,f,c.darkened(.15),cell);_quad(v,b,f,y,c.darkened(.09),cell)
	_quad(a,u,x,e,c.darkened(.13),cell);_quad(x,y,f,e,c.lightened(.085),cell);_quad(a,b,v,u,c.darkened(.23),cell)
func _rod(a:Vector3,b:Vector3,r:float,col:Color,outer:float=-1.0) -> void:
	var l:=(b-a).normalized();var u:=l.cross(Vector3.FORWARD if absf(l.z)<.90 else Vector3.UP).normalized()
	var v:=l.cross(u)
	for i in 9:
		var t:=TAU*i/9.;var q:=TAU*(i+1)/9.
		var va:=u*cos(t)+v*sin(t);var vb:=u*cos(q)+v*sin(q)
		var r1:=outer if outer>=0. else r
		_quad(a+r*va,a+r*vb,b+r1*vb,b+r1*va,col.darkened(.11 if i%3==0 else .0))
		_tri(b,b+r1*va,b+r1*vb,col)
func _print(p:Vector3,w:float,h:float,index:int,right:Vector3=Vector3.RIGHT,up:Vector3=Vector3.UP) -> void:
	var r:=right*w*.5;var u:=up*h*.5
	var ps:=[p-r+u,p+r+u,p-r-u,p+r-u]
	var base:=Vector2(.5*(index%2),.5*floorf(index/2.))+Vector2(.002,.002)
	var uv:=[base,base+Vector2(.496,0),base+Vector2(0,.496),base+Vector2(.496,.496)]
	for j:int in [0,2,1,1,2,3]:
		ink.set_normal(right.cross(up));ink.set_uv(uv[j]);ink.set_color(Color.WHITE);ink.add_vertex(ps[j])
func _collision(body:StaticBody3D,at:Vector3,sz:Vector3) -> CollisionShape3D:
	var shape:=CollisionShape3D.new();var block:=BoxShape3D.new();block.size=sz;shape.shape=block
	body.add_child(shape);shape.position=at
	return shape
func _wall(body:StaticBody3D,at:Vector3,sz:Vector3,col:Color) -> void:
	_box(at,sz,col,0 if col.g>col.r else 1);_collision(body,at,sz)
func _unit(o:Node3D,col:Color,at:Vector3,sz:Vector3,emits:=false) -> MeshInstance3D:
	var v:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=sz;v.mesh=box
	v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key:="%s:%s"%[col.to_html(),str(emits)]
	if not materials.has(key):
		var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=.89
		if emits:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key]=m
	v.material_override=materials[key];o.add_child(v);v.position=at
	return v
func _label(room:Dictionary,text:String,at:Vector3,width:float) -> void:
	var l:=Label3D.new();l.font=sign_font;l.font_size=64;l.outline_size=5
	l.pixel_size=minf(.004,width/maxf(1.,sign_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.font_size).x))
	l.text=text;l.modulate=Color("#eee1b9");l.outline_modulate=Color("#382e29")
	l.no_depth_test=false;l.double_sided=false;l.shaded=false;l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	room.root.add_child(l);l.position=at
func _slot(id:String,room:String,at:Vector3,en:String,th:String,dist:=1.48) -> void:
	props[id]={"room":room,"at":at,"en":en,"th":th,"range":dist}
func _latch(id:String,room:Dictionary) -> void:
	var at:=Vector3(-DOOR_WIDTH*.5,.066,float(room.d)*.5-.043)
	var pivot:=Node3D.new();pivot.name="AuthenticHingedDoor";room.root.add_child(pivot);pivot.position=at
	var door:=StaticBody3D.new();door.name="LatchBlocker";pivot.add_child(door)
	var slab:=Vector3(DOOR_WIDTH*.5,DOOR_HEIGHT*.5,0)
	var board:=TEAK.lightened(.07) if id=="ticket" else JADE.darkened(.23)
	_unit(pivot,board,slab,Vector3(DOOR_WIDTH-.075,DOOR_HEIGHT-.038,.13))
	for i in 6:
		var shade:=board.darkened(.07*float(i%3))
		_unit(pivot,shade,Vector3(.16+i*.30,1.13,.075),Vector3(.278,DOOR_HEIGHT-.15,.028))
	for y:float in [.26,1.81]:
		_unit(pivot,TEAK.darkened(.21),Vector3(DOOR_WIDTH*.5,y,.098),Vector3(DOOR_WIDTH-.06,.10,.055))
	for y:float in [.40,1.74]:
		_unit(pivot,INK,Vector3(.08,y,.134),Vector3(.31,.073,.044))
	_unit(pivot,BRASS,Vector3(DOOR_WIDTH-.27,1.02,.139),Vector3(.11,.19,.085))
	_unit(pivot,PAPER,Vector3(DOOR_WIDTH-.21,1.05,.205),Vector3(.15,.055,.075))
	room["door"]=pivot
	room["stop"]=_collision(door,slab,Vector3(DOOR_WIDTH-.035,DOOR_HEIGHT,.14))
	_slot(id+":door",id,Vector3(0,0,float(room.d)*.5),"Open door","เปิดประตู",1.61)

func _shell(id:String,room:Dictionary) -> void:
	var w:float=room.w;var d:float=room.d;var roof_c:=RUSSET.darkened(.10) if id=="ticket" else Color("#506266")
	var wall_c:=RUSSET.darkened(.24) if id=="ticket" else JADE.lightened(.15)
	var body:StaticBody3D=room.body
	# Walking surfaces are flush with the district ground. Do not create an
	# invisible raised sill: the same CharacterBody walks straight across.
	_box(Vector3(0,.014,0),Vector3(w,.045,d),TEAK.darkened(.26))
	for j in range(int(w/.22)):
		var xp:=-w*.5+.15+j*.22
		var shade:=TEAK.lightened(.17+.042*float(j%5)) if id=="ticket" else DUST.lightened(.085*float(j%3))
		_box(Vector3(xp,.042,0),Vector3(.21,.028,d-.18),shade)
	_box(Vector3(0,.038,d*.5+.70),Vector3(w+.35,.047,1.45),DUST.darkened(.15))
	for j in range(int(w/.35)):
		_box(Vector3(-w*.5+.16+j*.35,.065,d*.5+.68),Vector3(.32,.021,1.34),DUST.lightened(.06*float(j%4)))
	_wall(body,Vector3(0,HEIGHT*.5,-d*.5),Vector3(w,HEIGHT,.20),wall_c.darkened(.1))
	_wall(body,Vector3(-w*.5,HEIGHT*.5,0),Vector3(.21,HEIGHT,d),wall_c)
	# The east wall has a real recessed window rather than a decal on a solid cube.
	var e:=w*.5
	for z:float in [-1.,1.]:
		_wall(body,Vector3(e,HEIGHT*.5,z*(d*.5+.52)*.5),Vector3(.20,HEIGHT,d*.5-.51),wall_c)
	for y:float in [.52,2.75]:
		_wall(body,Vector3(e,y,0),Vector3(.21,1.06,1.03),wall_c)
	_collision(body,Vector3(e,1.65,0),Vector3(.18,1.28,1.05))
	for z:float in [-.49,0.,.49]: _box(Vector3(e-.04,1.64,z),Vector3(.17,1.28,.058),TEAK)
	for y:float in [1.09,1.63,2.14]: _box(Vector3(e-.045,y,0),Vector3(.24,.077,1.15),TEAK)
	_box(Vector3(e-.142,1.63,0),Vector3(.055,1.05,1.06),PAPER.darkened(.31))
	var wing:=(w-DOOR_WIDTH)*.5
	for x:float in [-1.,1.]:
		var wx:=x*(w+DOOR_WIDTH)*.25
		_wall(body,Vector3(wx,HEIGHT*.5,d*.5),Vector3(wing,HEIGHT,.21),wall_c)
		_box(Vector3(x*(DOOR_WIDTH*.5+.04),1.59,d*.5+.095),Vector3(.14,3.18,.26),TEAK.darkened(.16))
		_box(Vector3(wx,1.67,d*.5+.12),Vector3(wing*.68,1.07,.14),TEAK)
		_box(Vector3(wx,1.68,d*.5+.195),Vector3(wing*.52,.89,.05),PAPER.darkened(.34))
		for h in 3:
			_box(Vector3(wx,1.39+.28*h,d*.5+.24),Vector3(wing*.55,.040,.064),TEAK)
		for j in 5:
			var px:=wx+(j-2.)*wing*.096
			_box(Vector3(px,1.68,d*.5+.256),Vector3(.028,.93,.025),TEAK.darkened(.13))
		_box(Vector3(wx,1.14,d*.5+.21),Vector3(wing*.74,.11,.26),BRASS.darkened(.25))
	_wall(body,Vector3(0,2.78,d*.5),Vector3(DOOR_WIDTH,1.,.21),wall_c)
	_box(Vector3(0,DOOR_HEIGHT+.04,d*.5+.111),Vector3(DOOR_WIDTH+.22,.13,.26),TEAK.darkened(.13))
	_box(Vector3(0,3.14,d*.5+.13),Vector3(w+.29,.16,.28),TEAK.darkened(.17))
	for j in range(int(w/.39)):
		var px:=-w*.5+.17+j*.39
		_box(Vector3(px,.44,d*.5+.116),Vector3(.014,.79,.014),wall_c.darkened(.24))
		_box(Vector3(px,2.40,d*.5+.119),Vector3(.014,.18,.014),wall_c.darkened(.22))
	# Two different roof treatments, with framed rafters hanging above 2.5 m.
	for i in range(17):
		var x:=-w*.5-.56+i*(w+1.12)/17.
		var x2:=x+(w+1.12)/17.-.005
		var eave:=HEIGHT+.02;var ridge:=HEIGHT+(1.36 if id=="ticket" else .91)
		var color:=roof_c.lightened(.06*float(i%4))
		_quad(Vector3(x,eave,-d*.5-.50),Vector3(x,ridge,0),Vector3(x2,ridge,0),Vector3(x2,eave,-d*.5-.50),color,2)
		_quad(Vector3(x,ridge,0),Vector3(x,eave,d*.5+.92),Vector3(x2,eave,d*.5+.92),Vector3(x2,ridge,0),color,2)
		_rod(Vector3(x,ridge,0),Vector3(x,eave,d*.5+.94),.045,color.darkened(.16))
	for x:float in [-1.,1.]:
		_tri(Vector3(x*w*.5,HEIGHT,-d*.5),Vector3(x*w*.5,HEIGHT,d*.5),Vector3(x*w*.5,HEIGHT+(1.36 if id=="ticket" else .91),0),wall_c.darkened(.23))
		_box(Vector3(x*(w*.5-.12),1.62,d*.5+.56),Vector3(.13,3.23,.15),TEAK)
	_box(Vector3(0,3.1,d*.5+.82),Vector3(w+.45,.19,.15),TEAK.darkened(.22))
	for j in 5:
		_box(Vector3(0,3.08,(j-2)*d*.18),Vector3(w-.16,.15,.13),TEAK.darkened(.27))
	_box(Vector3(0,2.80,d*.5+.240),Vector3(2.62,.62,.090),TEAK.darkened(.20))
	_print(Vector3(-.94,2.80,d*.5+.289),.58,.47,0 if id=="ticket" else 1)
	for y:float in [2.51,3.09]:
		_box(Vector3(0,y,d*.5+.298),Vector3(2.51,.034,.025),BRASS.darkened(.10))
	_box(Vector3(-.60,2.80,d*.5+.296),Vector3(.023,.46,.024),BRASS.darkened(.13))
	_label(room,"ห้องขายตั๋วเรือ" if id=="ticket" else "ห้องเอกสารโรงเรียน",Vector3(.345,2.89,d*.5+.318),1.73)
	_label(room,"FERRY OFFICE" if id=="ticket" else "SCHOOL RECORDS",Vector3(.345,2.69,d*.5+.318),1.66)
	_latch(id,room)
	_entry_lamps(id,room)

func _entry_lamps(id:String,room:Dictionary) -> void:
	var d:float=room.d*.5
	for x:float in [-1.34,1.34]:
		var lamp:=Vector3(x,2.52,d+.41)
		_rod(lamp+Vector3(0,.14,-.25),lamp+Vector3(0,.24,.02),.029,INK)
		_rod(lamp+Vector3.UP*.18,lamp+Vector3.UP*.07,.036,BRASS.darkened(.28))
		_rod(lamp+Vector3.UP*.078,lamp+Vector3.DOWN*.016,.08,TEAK,.133)
		_rod(lamp+Vector3.DOWN*.230,lamp+Vector3.DOWN*.276,.111,BRASS,.066)
		_unit(room.root,Color("#f6be75"),lamp+Vector3.DOWN*.127,Vector3(.158,.190,.161),true)
		for u:float in [-.091,.091]:
			for z:float in [-.086,.086]:
				_rod(lamp+Vector3(u,-.012,z),lamp+Vector3(u*.84,-.235,z*.84),.011,BRASS.darkened(.22))
	var wash:=OmniLight3D.new();wash.light_color=Color("#ffc78c") if id=="ticket" else Color("#ffe2a6")
	wash.light_energy=.75;wash.omni_range=4.3;wash.omni_attenuation=1.42
	wash.distance_fade_enabled=true;wash.distance_fade_begin=16.;wash.distance_fade_length=11.
	wash.shadow_enabled=false;room.root.add_child(wash);wash.position=Vector3(.15,2.48,d+1.19)

func _practical(id:String,room:Dictionary,at:Vector3) -> void:
	_rod(at+Vector3.UP*.3,at+Vector3.DOWN*.27,.025,INK)
	_rod(at+Vector3.DOWN*.20,at+Vector3.DOWN*.39,.13,TEAK,.35)
	_rod(at+Vector3.DOWN*.39,at+Vector3.DOWN*.44,.35,BRASS)
	var hot:=_unit(room.root,GOLD,at+Vector3.DOWN*.455,Vector3(.21,.10,.23),true)
	var cold:=_unit(room.root,Color("#6d6551"),at+Vector3.DOWN*.455,Vector3(.21,.10,.23))
	cold.hide()
	var bulb:=OmniLight3D.new();bulb.light_color=Color("#ffd4a6") if id=="ticket" else Color("#f3ddbc")
	bulb.light_energy=1.69 if id=="ticket" else 1.46
	bulb.shadow_enabled=false;bulb.omni_range=5.4;bulb.omni_attenuation=1.7
	bulb.distance_fade_enabled=true;bulb.distance_fade_begin=17.;bulb.distance_fade_length=7.
	room.root.add_child(bulb);bulb.position=at+Vector3.DOWN*.64
	var base:=Vector3(1.39,1.19,float(room.d)*.5-.168)
	_box(base,Vector3(.258,.43,.13),TEAK.darkened(.20))
	_box(base+Vector3(0,0,-.080),Vector3(.18,.34,.048),PAPER.darkened(.17))
	var roller:=Node3D.new();room.root.add_child(roller);roller.position=base+Vector3(0,-.06,-.111)
	_unit(roller,Color("#6a5e4c"),Vector3(0,.045,-.038),Vector3(.051,.134,.066))
	roller.rotation.x=-.35
	room["hot"]=hot;room["cold"]=cold;room["bulb"]=bulb;room["roller"]=roller
	_slot(id+":lamp",id,Vector3(1.35,0,float(room.d)*.5-.32),"Switch lamp off","ปิดโคมไฟ",1.24)

func _desk(body:StaticBody3D,p:Vector3,w:float,d:float,col:Color) -> void:
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			_box(p+Vector3(x*(w*.5-.11),.44,z*(d*.5-.10)),Vector3(.125,.88,.13),TEAK.darkened(.18))
		_box(p+Vector3(x*(w*.5-.12),.64,0),Vector3(.10,.093,d-.10),TEAK)
	_box(p+Vector3.UP*.738,Vector3(w-.075,.17,d-.063),TEAK)
	_box(p+Vector3.UP*.875,Vector3(w,.108,d),col)
	for i in range(int(w/.21)):
		_box(p+Vector3(-w*.5+.14+i*.20,.92,0),Vector3(.010,.007,d-.045),TEAK.darkened(.19))
	_collision(body,p+Vector3.UP*.45,Vector3(w,.90,d))

func _bench(body:StaticBody3D,p:Vector3,w:float,fore:float=.48) -> void:
	for x:float in [-1.,1.]:
		_box(p+Vector3(x*(w*.5-.10),.22,0),Vector3(.14,.44,fore*.85),TEAK.darkened(.23))
		_box(p+Vector3(x*(w*.5-.09),.62,-fore*.42),Vector3(.10,.44,.085),TEAK)
	_box(p+Vector3.UP*.446,Vector3(w,.095,fore),TEAK.lightened(.19))
	_box(p+Vector3(0,.82,-fore*.42),Vector3(w,.19,.096),TEAK.lightened(.13))
	_collision(body,p+Vector3.UP*.24,Vector3(w,.48,fore))

func _rack(body:StaticBody3D,p:Vector3,w:float,d:float,h:float,boxes:bool=false) -> void:
	_box(p+Vector3(0,h*.5,-d*.44),Vector3(w,h,.10),TEAK.darkened(.16))
	for x:float in [-1.,1.]:_box(p+Vector3(x*(w*.5-.036),h*.5,0),Vector3(.105,h,d),TEAK)
	for j in 4:
		var y:=.13+j*h/3.11
		_box(p+Vector3.UP*y,Vector3(w,.078,d),TEAK.lightened(.10))
		if j==3:continue
		for i in range(5 if boxes else 8):
			var count:=5. if boxes else 8.
			var height:=.23+.10*float((i+2*j)%3)
			var tone:Color=[MINT.darkened(.23),RUSSET.darkened(.13),PAPER.darkened(.15),INK,DUST][(i+j*2)%5]
			var at:=p+Vector3(-w*.5+.13+i*(w-.24)/count+(w-.24)/count*.5,y+height*.5+.042,.057)
			_box(at,Vector3((w-.43)/count,height,d*.68),tone)
			var spine:=at+Vector3(0,0,d*.343)
			_box(spine+Vector3(0,.03,0),Vector3((w-.65)/count,.052,.010),PAPER.darkened(.12))
			_box(spine+Vector3(0,-.079,0),Vector3((w-.67)/count,.014,.012),BRASS)
	_collision(body,p+Vector3.UP*h*.5,Vector3(w,h,d))

func _ferry(room:Dictionary) -> void:
	var body:StaticBody3D=room.body
	var desk:=Vector3(-1.82,0,-.72)
	_desk(body,desk,1.9,1.04,TEAK.lightened(.26))
	_bench(body,Vector3(1.88,0,-2.16),2.18)
	_rack(body,Vector3(-1.82,0,-2.65),2.04,.50,1.89,true)
	_rack(body,Vector3(2.16,0,2.30),1.44,.53,1.18,true)
	_print(Vector3(.93,1.78,-2.907),2.22,1.14,2)
	_box(Vector3(.93,1.78,-2.963),Vector3(2.31,1.23,.065),TEAK)
	# Numbered ticket press, foot pedal and inconspicuous ledger bookmark.
	var press:=desk+Vector3(-.62,.94,-.10)
	_box(press+Vector3.UP*.041,Vector3(.45,.082,.36),INK)
	_rod(press+Vector3(-.11,.04,-.14),press+Vector3(-.11,.43,-.14),.06,Color("#495954"))
	_rod(press+Vector3(-.11,.43,-.14),press+Vector3(-.11,.39,.18),.047,INK)
	_rod(press+Vector3(-.11,.39,.18),press+Vector3(.02,.29,.264),.032,BRASS)
	_box(press+Vector3(.004,.11,.07),Vector3(.24,.03,.19),PAPER)
	_rod(press+Vector3(.08,.026,.02),press+Vector3(.08,.028,.204),.012,RUSSET)
	var ledger:=Node3D.new();ledger.name="LedgerArticulatedCover";room.root.add_child(ledger);ledger.position=desk+Vector3(.17,.962,.02)
	_unit(ledger,Color("#703d2f"),Vector3(.24,0,0),Vector3(.48,.058,.39))
	_unit(ledger,BRASS,Vector3(.389,.032,.135),Vector3(.102,.010,.042))
	_unit(ledger,PAPER,Vector3(.24,-.017,0),Vector3(.443,.020,.35))
	for i in 6:
		_box(desk+Vector3(.21+.060*i,.929,.002),Vector3(.014,.004,.270),Color("#a27f54"))
	_box(desk+Vector3(.674,.942,.14),Vector3(.032,.031,.188),RUSSET)
	_box(desk+Vector3(.386,.93,.14),Vector3(.49,.044,.38),PAPER.darkened(.19))
	room["ledger"]=ledger
	_slot("ticket:ledger","ticket",Vector3(-1.52,0,-.27),"Read ferry ledger","อ่านสมุดเที่ยวเรือ")
	_practical("ticket",room,Vector3(.1,2.84,.12))

func _archive(room:Dictionary) -> void:
	var body:StaticBody3D=room.body
	_rack(body,Vector3(-2.09,0,-2.78),2.45,.71,2.19)
	_rack(body,Vector3(1.63,0,-2.81),2.54,.62,1.48,true)
	_bench(body,Vector3(-2.06,0,1.64),2.02)
	_desk(body,Vector3(1.93,0,-.69),2.17,1.04,TEAK.lightened(.31))
	_box(Vector3(-3.553,1.85,-.46),Vector3(.085,1.27,2.49),TEAK.darkened(.13))
	_print(Vector3(-3.506,1.85,-.46),2.36,1.18,3,Vector3.FORWARD)
	var drawer:=Node3D.new();drawer.name="MapCabinetSlidingDrawer";room.root.add_child(drawer)
	drawer.position=Vector3(1.93,.684,-.283)
	_unit(drawer,TEAK.lightened(.08),Vector3(0,-.065,-.325),Vector3(1.32,.10,.646))
	_unit(drawer,TEAK.darkened(.16),Vector3(0,0,.03),Vector3(1.37,.205,.109))
	for x:float in [-.57,.57]:
		_unit(drawer,TEAK,Vector3(x,.028,-.31),Vector3(.075,.082,.641))
		_unit(drawer,BRASS,Vector3(x,.016,.098),Vector3(.085,.053,.053))
	_unit(drawer,BRASS,Vector3(0,.003,.099),Vector3(.28,.047,.064))
	var chart_z:=-.29
	_unit(drawer,Color("#c8b78e"),Vector3(-.096,.032,chart_z),Vector3(.62,.022,.43))
	_unit(drawer,Color("#a7ae7e"),Vector3(-.21,.045,chart_z-.06),Vector3(.27,.057,.09))
	_unit(drawer,Color("#8d795e"),Vector3(.33,.043,chart_z+.125),Vector3(.221,.032,.051))
	for i in 5:
		_unit(drawer,Color("#65775d"),Vector3(-.190+.036*i,.046,chart_z+.042+.022*i),Vector3(.026,.005,.132))
	room["drawer"]=drawer
	_slot("annex:drawer","annex",Vector3(1.70,0,-.10),"Pull map drawer","เปิดลิ้นชักแผนที่")
	# A chalkboard, a half-dry pot of ink and the children's measuring rail.
	_box(Vector3(.78,1.98,-3.145),Vector3(2.39,1.19,.090),TEAK.darkened(.16))
	_print(Vector3(.78,1.98,-3.091),2.29,1.08,3)
	_box(Vector3(.78,1.405,-3.012),Vector3(2.40,.080,.203),TEAK.lightened(.23))
	for i in 3: _box(Vector3(.22+i*.11,1.461,-2.967),Vector3(.075,.019,.028),PAPER.lightened(.33))
	var jar:=Vector3(2.41,.935,-.86)
	_rod(jar,jar+Vector3.UP*.05,.13,JADE,.15)
	_rod(jar+Vector3.UP*.05,jar+Vector3.UP*.28,.15,JADE.lightened(.14),.103)
	_rod(jar+Vector3(.025,.143,.01),jar+Vector3(.11,.57,.023),.015,TEAK)
	_practical("annex",room,Vector3(.04,2.84,-.24))

func room_at(at:Vector3) -> String:
	for id:String in rooms:
		var room:Dictionary=rooms[id]
		var local:Vector3=room.root.to_local(at)
		if absf(local.x)<float(room.w)*.5-.1 and absf(local.z)<float(room.d)*.5-.1 and local.y>-0.15 and local.y<HEIGHT:return id
	return ""

# A route ends where the door can actually be opened. A centre-of-building
# marker asks the pathfinder to cross the closed slab from the wrong side.
static func entrance_stand(id:String) -> Vector3:
	var room:Dictionary=ROOM_DATA[id]
	return Vector3(room.at)+Vector3(0,0,float(room.depth)*.5+1.20).rotated(Vector3.UP,float(room.yaw))

func map_entries(lang:String) -> Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	for id:String in ROOM_DATA:
		var data:Dictionary=ROOM_DATA[id]
		var filed:=collected.has("ticket:ledger" if id=="ticket" else "annex:drawer")
		rows.append({"id":"interior-"+id,"title":data.title_th if lang=="th" else data.title,"position":entrance_stand(id),"minor":true,"done":filed,"clue":filed})
	return rows

func hint_at(at:Vector3,lang:String,requested_id:String="") -> Dictionary:
	var options:=focus_options(at,lang,false)
	for row:Dictionary in options:
		if requested_id.is_empty() or row.id==requested_id:return row
	return {}

func focus_options(at:Vector3,lang:String,actionable:bool=true)->Array[Dictionary]:
	var here:=room_at(at)
	var result:Array[Dictionary]=[]
	for id:String in props:
		var p:Dictionary=props[id]
		var room:Dictionary=rooms[p.room]
		var local:Vector3=room.root.to_local(at)
		if absf(local.y)>.77:continue
		var door:=id.ends_with(":door")
		if not door and here!=String(p.room):continue
		var distance:=Vector2(local.x,local.z).distance_to(Vector2(p.at.x,p.at.z))
		if distance>=float(p.range):continue
		var name:=String(p.th if lang=="th" else p.en)
		var verb:=""
		var aim:Vector3=p.at
		if door:
			if bool(room.door_open):
				if actionable and absf(local.x)<1.14 and absf(local.z-float(room.d)*.5)<.71:continue
				verb="ปิด" if lang=="th" else "Close"
				var door_mesh:Node3D=room.door
				# The solid door and its handle rotate away from the threshold.
				aim=room.root.to_local(door_mesh.to_global(Vector3(.92,1.02,.14)))
			else:
				verb="เปิด" if lang=="th" else "Open"
				aim+=Vector3(.53,1.0,.14)
			name="ประตู" if lang=="th" else "door"
		elif id.ends_with(":lamp"):
			aim.y=1.03
			verb=("ปิด" if lang=="th" else "Switch off") if bool(room.lamp_on) else ("เปิด" if lang=="th" else "Switch on")
			name="โคมไฟ" if lang=="th" else "lamp"
		elif id.ends_with(":ledger"):
			aim.y=.93
			verb="อ่าน" if lang=="th" else "Read"
			name="สมุดเที่ยวเรือ" if lang=="th" else "ferry ledger"
		elif id.ends_with(":drawer"):
			aim.y=.71
			verb=("ดู" if lang=="th" else "Inspect") if collected.has(id) else ("เปิด" if lang=="th" else "Open")
			name=("แผนที่" if lang=="th" else "map") if collected.has(id) else ("ลิ้นชักแผนที่" if lang=="th" else "map drawer")
		# Preserve the precise legacy note wording returned by use_at to the network.
		var line:=String(p.th if lang=="th" else p.en)
		if door and bool(room.door_open):line="ปิดประตู" if lang=="th" else "Close door"
		if id.ends_with(":lamp") and not bool(room.lamp_on):line="เปิดโคมไฟ" if lang=="th" else "Switch lamp on"
		if id.ends_with(":drawer") and collected.has(id):line="ดูแผนที่" if lang=="th" else "Inspect map"
		result.append({"id":id,"title":line,"name":name,"verb":verb,"aim":room.root.to_global(aim),"range":p.range,"distance":distance})
	result.sort_custom(func(left:Dictionary,right:Dictionary)->bool:return left.distance<right.distance)
	return result

func use_at(at:Vector3,lang:String,requested_id:String="") -> Dictionary:
	var h:=hint_at(at,lang,requested_id)
	if h.is_empty():return {}
	var id:String=h.id;var p:Dictionary=props[id];var room:Dictionary=rooms[p.room]
	var local:Vector3=room.root.to_local(at)
	var th:=lang=="th"
	if id.ends_with(":door"):
		if bool(room.door_open) and absf(local.x)<1.14 and absf(local.z-float(room.d)*.5)<.71:
			return {"id":id,"message":"ถอยจากวงประตูก่อน" if th else "Step clear of the door.","cue":""}
		_set_door(room,not bool(room.door_open))
		return {"id":id,"message":String(h.title),"cue":"open"}
	if id.ends_with(":lamp"):
		_set_lamp(room,not bool(room.lamp_on))
		return {"id":id,"message":String(h.title),"cue":"open"}
	var fresh:=not collected.has(id)
	if fresh:collected.append(id)
	if id=="ticket:ledger":
		if fresh:
			var motion:=create_tween();motion.tween_property(room.ledger,"rotation:z",1.68,.42)
			room["evidence_tween"]=motion
		return {"id":id,"message":"เที่ยวกลับ ๒๑.๑๘ น. «มีผู้โดยสารหนึ่งคน» แต่ช่องชื่อถูกขูดออก" if th else "21:18 return ferry. One passenger; the name has been scraped out.","cue":"clue" if fresh else "","evidence":id if fresh else ""}
	if id=="annex:drawer":
		var drawer:Node3D=room.drawer
		if fresh:
			var motion:=create_tween();motion.tween_property(drawer,"position:z",.145,.46)
			room["evidence_tween"]=motion
		return {"id":id,"message":"แผนที่ของฝน: เธอวงท่าน้ำล่างไว้ แล้วเขียนว่า «ไม่ใช่ท่าหลัก»" if th else "Fon circled the lower pier on this map: ‘Not the main landing.’","cue":"clue" if fresh else "","evidence":id if fresh else ""}
	return {}

func _set_door(room:Dictionary, opening:bool) -> void:
	if bool(room.door_open)==opening:return
	room.door_open=opening
	var prior:Tween=room.get("swing",null)
	if is_instance_valid(prior):prior.kill()
	var door:Node3D=room.door;var stop:CollisionShape3D=room.stop
	var tr:=create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	room["swing"]=tr
	if opening:stop.set_deferred("disabled",true)
	tr.tween_property(door,"rotation:y",PI*.545 if opening else 0.,.29)
	if not opening:tr.tween_callback(func():stop.set_deferred("disabled",bool(room.door_open)))

func _set_lamp(room:Dictionary, on:bool) -> void:
	if bool(room.lamp_on)==on:return
	room.lamp_on=on
	room.hot.visible=on;room.cold.visible=not on
	room.bulb.visible=on;room.roller.rotation.x=-.35 if on else .35

func party_snapshot() -> Dictionary:
	var out:Dictionary={"evidence":collected.duplicate()}
	for id:String in rooms:
		var r:Dictionary=rooms[id]
		out[id]=[bool(r.door_open),bool(r.lamp_on)]
	return out

func apply_party_snapshot(payload:Dictionary) -> void:
	for id:String in rooms:
		var bits:Variant=payload.get(id)
		if bits is Array and bits.size()==2 and bits[0] is bool and bits[1] is bool:
			_set_door(rooms[id],bits[0])
			_set_lamp(rooms[id],bits[1])
	var raw:Variant=payload.get("evidence")
	if not raw is Array or raw.size()>2:return
	var approved:Array[String]=[]
	for key:String in ["ticket:ledger","annex:drawer"]:
		if raw.has(key):approved.append(key)
	if approved.size()!=collected.size() or not approved.all(func(id):return collected.has(id)):
		restore_evidence(approved)

func restore_evidence(ids:Array) -> void:
	for id:String in ["ticket:ledger","annex:drawer"]:
		if not props.has(id):continue
		var found:=ids.has(id)
		var room:Dictionary=rooms[props[id].room]
		var motion:Tween=room.get("evidence_tween",null)
		if is_instance_valid(motion):motion.kill()
		if found and not collected.has(id):collected.append(id)
		if not found:collected.erase(id)
		if id=="ticket:ledger":room.ledger.rotation.z=1.68 if found else 0.
		else:room.drawer.position.z=.145 if found else -.283
