extends Node3D
## Compact evidence sets on the established story route. Visuals never add a
## collision body or change mission state; the caller owns all interactions.

const POSITIONS := {
	"ack": Vector3(-91.6,0,74.6),
	"far_shore": Vector3(-76.4,0,-94.8),
	"childhood": Vector3(78.6,0,-100.6),
	"kla": Vector3(-92.3,0,-76.6),
	"father": Vector3(-105.1,0,72.3),
	"fon": Vector3(90.4,0,102.1),
	"recordings": Vector3(6.25,0,-159.4)
}
const YAW := {"ack":-.40,"far_shore":-.57,"childhood":.19,"kla":.54,"father":.28,"fon":-.33,"recordings":.17}
const INK := Color("#26383c")
const TIMBER := Color("#5b463b")
const TEAK := Color("#926a4e")
const LACQUER := Color("#315c58")
const PATINA := Color("#66847b")
const GREEN := Color("#8bceac")
const BRASS := Color("#c29857")
const IVORY := Color("#e6cc9e")
const PAPER := Color("#d6b78d")
const RUST := Color("#aa5948")
const WET := Color("#57645f")
const TITLE_TH := {"ack":"ใบบันทึกตอบรับ","far_shore":"บัญชีเรือฝั่งโน้น","childhood":"ภาพหมู่ฉบับเต็ม","kla":"ตะขอเรือของกล้า","father":"กล่องเครื่องมือพ่อ","fon":"เทปของฝน","recordings":"ชั้นบันทึกเสียง"}
const TITLE_EN := {"ack":"Relay reply","far_shore":"Far-bank ledger","childhood":"Full class print","kla":"Kla’s boat hook","father":"Father’s toolbox","fon":"Fon’s tapes","recordings":"Listening archive"}
const STOCK := preload("res://assets/world/valley_surfaces.gdshader")
const GRAIN := preload("res://assets/world/valley_surfaces.jpg")
const THAI_FONT := preload("res://assets/NotoSansThai-Regular.ttf")

var _states: Dictionary = {}
var _hosts: Dictionary = {}
var _observed: Dictionary = {}
var _tool: SurfaceTool
var _skin: int = 0
var _mat: ShaderMaterial
var _locale := "th"

func build() -> void:
	if not _states.is_empty(): return
	_mat = ShaderMaterial.new()
	_mat.shader = STOCK
	_mat.set_shader_parameter("painted_atlas",GRAIN)
	for id: String in POSITIONS:
		var prop := Node3D.new()
		prop.name = "Evidence_"+id
		prop.position = POSITIONS[id]
		prop.rotation.y = float(YAW[id])
		add_child(prop)
		_hosts[id] = prop
		_tool = SurfaceTool.new()
		_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_base(id)
		prop.add_child(_mesh("Fitting"))
		var before := _variant(id,false)
		prop.add_child(before)
		var after := _variant(id,true)
		prop.add_child(after)
		if id=="childhood":
			var sequence := Label3D.new()
			sequence.font_size=32
			sequence.outline_size=0
			sequence.pixel_size=.0036
			sequence.text="2   1   3"
			sequence.modulate=INK
			sequence.position=Vector3(.335,.963,.209)
			sequence.rotation_degrees.x=-90.0
			after.add_child(sequence)
		_states[id] = [before,after]
		var title := Label3D.new()
		title.name = "Plaque"
		title.font = THAI_FONT
		title.font_size = 26
		title.outline_size = 0
		title.pixel_size = .0042
		title.modulate = IVORY
		title.position = Vector3(0,.793,.471)
		title.visibility_range_end = 14.0
		prop.add_child(title)
		set_observed(id,bool(_observed.get(id,false)))
	set_language(_locale)

func set_language(language: String) -> void:
	_locale = language
	for id: String in _hosts:
		var plaque := _hosts[id].get_node("Plaque") as Label3D
		plaque.text = String(TITLE_TH[id] if _locale=="th" else TITLE_EN[id])

func set_observed(id: String, observed: bool=true) -> void:
	if not POSITIONS.has(id): return
	_observed[id] = observed
	if not _states.has(id): return
	var item: Array = _states[id]
	item[0].visible = not observed
	item[1].visible = observed

func _variant(id: String,opened: bool) -> MeshInstance3D:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match id:
		"ack": _relay_reply(opened)
		"far_shore": _ledger(opened)
		"childhood": _photo(opened)
		"kla": _boat_hook(opened)
		"father": _toolbox(opened)
		"fon": _private_tapes(opened)
		"recordings": _archives(opened)
	return _mesh("Reviewed" if opened else "Unread")

func _mesh(title: String) -> MeshInstance3D:
	_tool.set_material(_mat)
	_tool.index()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = _tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 40.0
	return node

func _tri(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var normal := (b-a).cross(c-a)
	if normal.length_squared()<0.0000001: return
	normal=normal.normalized()
	for p: Vector3 in [a,c,b]:
		var y_top := absf(normal.y) > maxf(absf(normal.x),absf(normal.z))
		var uv := Vector2(p.x,p.z) if y_top else Vector2(p.z if absf(normal.x)>absf(normal.z) else p.x,-p.y)
		_tool.set_normal(normal)
		_tool.set_uv(uv*1.70)
		_tool.set_uv2(Vector2(_skin%4,1 if _skin>=4 else 0))
		_tool.set_color(color)
		_tool.add_vertex(p)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _box(p: Vector3,size: Vector3,col: Color,yaw: float=0.0) -> void:
	var h := size*.5
	var v: Array[Vector3] = []
	for q: Vector3 in [Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(-h.x,h.y,-h.z),Vector3(-h.x,-h.y,h.z),Vector3(h.x,-h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z)]:
		v.append(p+q.rotated(Vector3.UP,yaw))
	for f: Array in [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]]:
		_quad(v[f[0]],v[f[1]],v[f[2]],v[f[3]],col)

func _rod(a: Vector3,b: Vector3,r: float,rr:float,col: Color,n: int=8) -> void:
	var axis := (b-a).normalized()
	var ref := Vector3.FORWARD if absf(axis.y)>.85 else Vector3.UP
	var u := ref.cross(axis).normalized()
	var v := axis.cross(u)
	for i in n:
		var th := TAU*i/n
		var ii := TAU*(i+1)/n
		var first := u*cos(th)+v*sin(th)
		var last := u*cos(ii)+v*sin(ii)
		_quad(a+first*r,a+last*r,b+last*rr,b+first*rr,col)
		_tri(b,b+first*rr,b+last*rr,col)
		_tri(a,a+last*r,a+first*r,col)

func _base(id: String) -> void:
	# Open-backed carpenter's stand, slab plinth, mortised feet and enamel.
	var metal := id in ["ack","fon","recordings"]
	_skin = 0
	_box(Vector3(0,.048,0),Vector3(1.47,.096,.89),WET.darkened(.22))
	_box(Vector3(0,.101,0),Vector3(1.33,.049,.81),WET)
	_skin = 7 if metal else 1
	var frame_color := LACQUER.darkened(.31) if metal else TIMBER
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var f := Vector3(sx*.61,.16,sz*.35)
			_box(f+Vector3.UP*.32,Vector3(.093,.67,.094),frame_color)
			_box(f+Vector3.UP*.02,Vector3(.124,.085,.123),BRASS.darkened(.37))
			_rod(f+Vector3.UP*.41,f+Vector3(-sx*.23,.68,0),.024,.023,TEAK,5)
	_box(Vector3(0,.52,.29),Vector3(1.24,.072,.07),frame_color)
	_box(Vector3(0,.84,0),Vector3(1.49,.113,.89),TEAK if not metal else LACQUER)
	_box(Vector3(0,.891,0),Vector3(1.34,.032,.76),TIMBER.darkened(.13))
	_box(Vector3(0,.796,.447),Vector3(.94,.16,.037),INK)
	_box(Vector3(0,.721,.467),Vector3(.94,.021,.015),BRASS.darkened(.17))
	_skin = 7
	for x:float in [-.432,.432]:
		_rod(Vector3(x,.793,.469),Vector3(x,.793,.479),.016,.014,BRASS,6)

func _sheet(c: Vector3,w:float,d:float,yaw:float,color: Color,count: int) -> void:
	_skin=0
	_box(c,Vector3(w,.022,d),color,yaw)
	for i in count:
		var tx:= (-.5 + float(i+1)/(count+1))*d
		var v:=Vector3(.061*sin(i*2.4),.015,tx).rotated(Vector3.UP,yaw)
		_box(c+v,Vector3(w*(.62+.18*sin(i*3.4)),.008,.008),TIMBER.darkened(.25),yaw)

func _cassette(c: Vector3,co: Color,yaw: float) -> void:
	_skin=7
	_box(c,Vector3(.60,.072,.40),INK,yaw)
	_box(c+Vector3.UP*.045,Vector3(.523,.022,.307),co,yaw)
	var v:=Vector3(0,.056,.108).rotated(Vector3.UP,yaw)
	_box(c+v,Vector3(.30,.014,.059),IVORY,yaw)
	for sx:float in [-1.0,1.0]:
		var d:=c+Vector3(sx*.119,.056,-.037).rotated(Vector3.UP,yaw)
		_rod(d,d+Vector3.UP*.013,.064,.062,BRASS,10)
		_rod(d+Vector3.UP*.014,d+Vector3.UP*.017,.039,.037,INK,9)
		_rod(d+Vector3.UP*.017,d+Vector3.UP*.020,.016,.015,IVORY,7)
	for dz:float in [-1,1]:
		var q:=c+Vector3(0,.028,dz*.201).rotated(Vector3.UP,yaw)
		_box(q,Vector3(.48,.012,.012),PATINA.darkened(.2),yaw)

func _dial(p:Vector3,r:float,color:Color) -> void:
	_skin=7
	_rod(p,p+Vector3.BACK*.039,r,r*.95,BRASS,14)
	_rod(p+Vector3.BACK*.040,p+Vector3.BACK*.043,r*.78,r*.77,INK,13)
	for i in 9:
		var a:=lerpf(.12,PI-.12,i/8.)
		var v:=Vector3(cos(a),sin(a),0)*r*.62
		var u:=Vector3(-v.y,v.x,0)*.035
		var q:=p+v+Vector3.BACK*.046
		_quad(q-u,q+u,q+u-v*.25,q-u-v*.25,IVORY)
	_tri(p+Vector3(-.018,0,.047),p+Vector3(.018,0,.047),p+Vector3(r*.31,r*.55,.047),color)

func _relay_reply(opened: bool) -> void:
	_skin=7
	_box(Vector3(-.13,1.11,-.162),Vector3(.90,.43,.47),LACQUER)
	_box(Vector3(-.13,1.13,.083),Vector3(.84,.356,.042),TEAK)
	_box(Vector3(-.13,1.13,.111),Vector3(.76,.294,.025),INK)
	_dial(Vector3(-.31,1.17,.129),.126,IVORY)
	_dial(Vector3(.022,1.17,.129),.126,GREEN if opened else RUST)
	for i in 4:
		_box(Vector3(-.42+i*.16,1.335,-.13),Vector3(.079,.020,.048),WET)
	var slip := Vector3(.29,.929,.225) if opened else Vector3(.34,.937,.115)
	_sheet(slip,.40,.32,.18,PAPER,3)
	if opened: _sheet(Vector3(.33,.956,-.261),.36,.29,-.18,GREEN.darkened(.18),4)
	else: _box(Vector3(.34,.972,.110),Vector3(.18,.027,.021),RUST,.18)

func _ledger(opened: bool) -> void:
	_skin=1
	_box(Vector3(-.13,1.00,.021),Vector3(.94,.185,.58),RUST.darkened(.34),-.12)
	_box(Vector3(-.13,1.10,.021),Vector3(.89,.022,.52),INK,-.12)
	var columns := 2 if opened else 1
	for i in columns:
		_sheet(Vector3(-.29+i*.41,1.124,.059+i*.011),.37,.49,-.12 if opened else -.02,IVORY.lightened(.05),6)
	_skin=7
	var coin := Vector3(.43,.934,.075)
	_rod(coin,coin+Vector3.UP*.046,.115,.114,BRASS,14)
	_rod(coin+Vector3.UP*.047,coin+Vector3.UP*.051,.078,.078,TEAK.darkened(.31),12)
	_skin=0
	_box(Vector3(.421,1.002,.068),Vector3(.11,.015,.053),IVORY)
	_box(Vector3(-.50,1.123,.289),Vector3(.041,.032,.115),LACQUER,-.12)

func _house_print(p:Vector3,scale:float,color:Color) -> void:
	var dx:=scale*.076
	var y:=scale*.079
	var sz:=Vector3(dx*2.,y,.013)
	_box(p,sz,color)
	_tri(p+Vector3(-dx*1.23,y*.45,.007),p+Vector3(dx*1.23,y*.45,.007),p+Vector3(0,y*1.27,.007),INK)
	for i in [-1,1]:
		_box(p+Vector3(dx*i*.55,-y*.82,.007),Vector3(.012,y,.012),INK)

func _photo(opened: bool) -> void:
	_skin=1
	_box(Vector3(0,1.26,-.17),Vector3(1.11,.70,.11),TIMBER)
	_box(Vector3(0,1.26,-.106),Vector3(1.02,.611,.025),IVORY)
	_box(Vector3(0,1.255,-.089),Vector3(.91,.50,.017),Color("#8c9387"))
	_skin=0
	_box(Vector3(0,1.139,-.074),Vector3(.909,.194,.017),Color("#576e70"))
	var runs := [-.31,-.089,.124,.296] if opened else [-.089,.124]
	for x:float in runs:
		_house_print(Vector3(x,1.29,-.058),.79,Color("#d6aa73").darkened(.15 if x<-.19 else .02))
	if not opened:
		for x: float in [-.39,.37]: _box(Vector3(x,1.252,-.04),Vector3(.13,.49,.017),INK)
	_skin=1
	for x: float in [-.41,.41]:
		_rod(Vector3(x,.927,.205),Vector3(x,1.25,-.23),.033,.038,TIMBER,5)
	_sheet(Vector3(-.17,.936,.131),.508,.32,.17,PAPER,3)
	if opened:
		_skin=0
		_box(Vector3(.335,.948,.211),Vector3(.398,.022,.197),IVORY)
	_skin=7
	_rod(Vector3(.06,.966,.316),Vector3(.49,.966,.17),.011,.011,RUST,6)
	_rod(Vector3(.49,.966,.17),Vector3(.53,.965,.157),.011,.0005,INK,6)

func _boat_hook(opened: bool) -> void:
	_skin=1
	for x:float in [-.59,.59]:
		_box(Vector3(x,.985,.045),Vector3(.08,.19,.39),TIMBER)
		_box(Vector3(x,1.061,.206),Vector3(.087,.071,.066),BRASS.darkened(.35))
	var a:=Vector3(-.58,1.07,.20 if opened else .02)
	var b:=Vector3(.51,1.15,-.23 if opened else -.14)
	_rod(a,b,.036,.024,TEAK,8)
	for i in 7:
		var start:=a.lerp(b,.075+i*.019)
		var stop:=a.lerp(b,.085+i*.019)
		_rod(start,stop,.04,.04,RUST,6)
	_skin=7
	var back:=b
	for j in 7:
		var tip:=b+Vector3(.135*sin((j+1)*.31),.14*(1.-cos((j+1)*.31)),.044*(j+1)/7.)
		_rod(back,tip,.028-.002*j,.028-.002*(j+1),BRASS.darkened(.28),7)
		back=tip
	_skin=0
	var float_mid:=Vector3(-.22,.937,-.14)
	_rod(float_mid-Vector3.RIGHT*.095,float_mid+Vector3.RIGHT*.096,.07,.057,RUST,10)
	_rod(float_mid-Vector3.RIGHT*.018,float_mid+Vector3.RIGHT*.026,.071,.064,IVORY,10)
	if opened: _sheet(Vector3(.28,.946,.215),.39,.26,.26,PAPER,4)

func _toolbox(opened: bool) -> void:
	_skin=1
	var p:=Vector3(-.105,1.052,.015)
	_box(p,Vector3(1.06,.267,.62),RUST.darkened(.36))
	_box(p+Vector3(0,.126,.005),Vector3(1.02,.036,.58),TIMBER)
	_skin=7
	for x:float in [-.421,.416]:
		_box(p+Vector3(x,.004,.322),Vector3(.107,.225,.031),BRASS.darkened(.26))
		_box(p+Vector3(x,.115,.343),Vector3(.046,.079,.032),INK)
		_rod(p+Vector3(x,-.054,.344),p+Vector3(x,-.054,.355),.017,.014,IVORY,7)
	if opened:
		_box(p+Vector3(0,.32,-.293),Vector3(1.07,.40,.059),TEAK.darkened(.22))
		_box(p+Vector3(0,.32,-.255),Vector3(.954,.30,.022),LACQUER.darkened(.4))
		_sheet(p+Vector3(-.35,.161,.073),.27,.34,.20,IVORY,5)
		_skin=7
		for i in 4:
			var x:float=-.025+i*.123
			var a:=p+Vector3(x,.166,.19)
			var b:=p+Vector3(x-.10,.168,-.13+i*.05)
			_rod(a,b,.027,.018,TEAK if i%2==0 else BRASS,7)
			_rod(b,b+Vector3(-.023,0,-.041),.019,.010,BRASS,7)
	else:
		_box(p+Vector3(0,.164,0),Vector3(1.07,.083,.649),TEAK)
		_box(p+Vector3(0,.226,-.013),Vector3(.329,.051,.098),INK)
		for x:float in [-.161,.161]:
			_box(p+Vector3(x,.208,-.013),Vector3(.032,.061,.104),BRASS)
		_box(p+Vector3(.32,.211,.163),Vector3(.204,.011,.102),LACQUER,.13)

func _private_tapes(opened: bool) -> void:
	_skin=7
	_box(Vector3(-.17,1.045,-.103),Vector3(.83,.234,.62),LACQUER.darkened(.27))
	_box(Vector3(-.17,1.045,.224),Vector3(.777,.186,.037),TEAK)
	for i in 5:
		_box(Vector3(-.438+i*.125,1.045,.246),Vector3(.074,.069,.011),INK)
	_dial(Vector3(.092,1.052,.254),.063,GREEN)
	_cassette(Vector3(-.194,1.199,-.079),GREEN.darkened(.29),-.21)
	_cassette(Vector3(.365,1.225 if not opened else 1.006,-.094 if not opened else .198),RUST.lightened(.17),.23)
	_skin=7
	var foot:=Vector3(.484,.92,-.24)
	_rod(foot,foot+Vector3.UP*.096,.085,.074,INK,12)
	_rod(foot+Vector3.UP*.079,foot+Vector3(-.102,.49,-.04),.022,.019,BRASS,8)
	_rod(foot+Vector3(-.108,.47,-.043),foot+Vector3(-.156,.57,.02),.074,.076,PATINA,10)
	for i in 5:
		var a:=foot+Vector3(-.116-.007*i,.483+.015*i,-.04+.01*i)
		_rod(a,a+Vector3(-.004,.008,.005),.076,.076,INK,10)

func _archives(opened: bool) -> void:
	_skin=1
	_box(Vector3(0,1.19,-.206),Vector3(1.24,.59,.42),TIMBER)
	for x:float in [-.59,.59]:
		_box(Vector3(x,1.20,-.087),Vector3(.106,.61,.60),TEAK)
	_box(Vector3(0,1.486,-.084),Vector3(1.28,.067,.62),LACQUER)
	_box(Vector3(0,1.176,.012),Vector3(1.166,.061,.426),TEAK)
	for i in 4:
		var x:= -.34+i*.16
		_box(Vector3(x,1.297,-.006),Vector3(.098,.22+.018*(i%3),.281),LACQUER if i%2==0 else RUST)
		_box(Vector3(x,1.299,.139),Vector3(.086,.067,.014),IVORY)
	_cassette(Vector3(.22,.952,.21),GREEN.darkened(.16),.13)
	if opened:
		_cassette(Vector3(-.285,1.527,-.09),RUST,.045)
		_sheet(Vector3(-.412,.941,.22),.43,.26,-.14,IVORY,4)
	else:
		_cassette(Vector3(-.324,.952,.135),RUST.darkened(.1),-.05)
