extends Node3D
## One indexed, painted backdrop per district. The full-size rescue boat has
## three hull colliders outside the route; lanterns share one imported asset.
const HURRICANE_LAMP := preload("res://assets/world/props/kerosene_lamp.glb")
const STOCK := preload("res://assets/world/valley_surfaces.gdshader")
const GRAIN := preload("res://assets/world/valley_surfaces.jpg")
const THAI := preload("res://assets/NotoSansThai-Regular.ttf")
const TEAK := Color("#8a5841")
const WOOD := Color("#5e4137")
const SAP := Color("#b29367")
const TIN := Color("#839084")
const BLACK := Color("#273636")
const JADE := Color("#4e806f")
const CERAMIC := Color("#adc1b5")
const BRASS := Color("#b99560")
const RUST := Color("#9b4938")
const RED := Color("#b46550")
const IVORY := Color("#d9cfaa")
const CHALK := Color("#cad7c3")
const INK := Color("#334b45")
const PLASTER := 0
const TIMBER := 1
const TILE := 2
const PAVING := 3
const METAL := 7
const DISTRICTS := [
	["FishMarket", Vector3(-93.7,0,-98.1), -.14],
	["SchoolGallery", Vector3(94.0,0,-110.3), 0.0],
	["PumpYard", Vector3(-105.3,0,90.3), .88],
	["SignalYard", Vector3(104.8,0,107.0), -1.64],
	["LandingBooth", Vector3(9.35,0,-164.9), -.25],
	["RelayReliefPier", Vector3(-8.05,0,-151.2), -.16],
]
var surface: SurfaceTool
var material: ShaderMaterial
var setup_done := false
var part: Node3D

func build() -> void:
	if setup_done: return
	setup_done = true
	name = "DistrictTableaux"
	material = ShaderMaterial.new()
	material.shader = STOCK
	material.set_shader_parameter("painted_atlas", GRAIN)
	var relief := "res://assets/world/ultra-world-surface.webp"
	if ResourceLoader.exists(relief):
		material.set_shader_parameter("surface_channels", load(relief))
		material.set_shader_parameter("use_surface_channels", true)
	set_meta("surface_detail",true)
	for i in DISTRICTS.size():
		var spec: Array = DISTRICTS[i]
		part = Node3D.new()
		part.name = spec[0]
		part.position = spec[1]
		part.rotation.y = spec[2]
		add_child(part)
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		match i:
			0: _fish_market()
			1: _school_gallery()
			2: _pump_yard()
			3: _signal_yard()
			4: _landing_booth()
			5: _relief_pier()
		surface.set_material(material)
		surface.index()
		var backdrop := MeshInstance3D.new()
		backdrop.mesh = surface.commit()
		backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(backdrop)

func set_detail_density(value:float) -> void:
	set_meta("surface_detail",value>=.55)
	if is_instance_valid(material): material.set_shader_parameter("use_surface_channels",value>=.55)

func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, skin: int) -> void:
	var n := (b-a).cross(c-a).normalized()
	if n.length_squared() < .5: return
	for p: Vector3 in [a,c,b]:
		var normal_x := absf(n.x)
		var normal_y := absf(n.y)
		var normal_z := absf(n.z)
		var ink_uv := Vector2(p.x,p.z)
		if normal_y < maxf(normal_x, normal_z):
			ink_uv = Vector2(p.z if normal_x > normal_z else p.x,-p.y)
		surface.set_uv(ink_uv*.67)
		surface.set_uv2(Vector2(skin%4, 1 if skin>=4 else 0))
		surface.set_normal(n)
		surface.set_color(col)
		surface.add_vertex(p)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, skin: int) -> void:
	_tri(a,b,c,col,skin)
	_tri(a,c,d,col,skin)

func _box(p: Vector3, size: Vector3, col: Color, skin: int = TIMBER, turn: float = 0) -> void:
	var h := size*.5
	var vertices: Array[Vector3] = []
	for v: Vector3 in [Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(-h.x,h.y,-h.z),Vector3(-h.x,-h.y,h.z),Vector3(h.x,-h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z)]:
		vertices.append(p+v.rotated(Vector3.UP,turn))
	var i := 0
	for f: Array in [[0,3,2,1], [4,5,6,7], [0,4,7,3], [1,2,6,5], [3,7,6,2], [0,1,5,4]]:
		_quad(vertices[f[0]],vertices[f[1]],vertices[f[2]],vertices[f[3]],col.darkened([0.,.04,.08,.13,0.,.20][i]),skin)
		i += 1

func _cylinder(a: Vector3,b: Vector3,ra: float,rb: float,col: Color,skin: int = METAL, sides: int = 8, cap: bool = true) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<.87 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	for i in sides:
		var t := TAU*i/sides
		var x := TAU*(i+1)/sides
		var p := cos(t)*u+sin(t)*v
		var q := cos(x)*u+sin(x)*v
		_quad(a+p*ra, a+q*ra, b+q*rb, b+p*rb,col,skin)
		if cap:
			_tri(a,a+q*ra,a+p*ra,col.darkened(.08),skin)
			_tri(b,b+p*rb,b+q*rb,col,skin)

func _rod(a: Vector3,b: Vector3,r: float,col: Color,skin: int = METAL) -> void:
	_cylinder(a,b,r,r,col,skin,5,false)

func _rim(p: Vector3,r: float,thick: float,col: Color,skin: int = METAL,turn: float = 0) -> void:
	for i in 18:
		var a := TAU*i/18.
		var b := TAU*(i+1)/18.
		var aa := Vector3(cos(a),sin(a),0).rotated(Vector3.UP,turn)
		var bb := Vector3(cos(b),sin(b),0).rotated(Vector3.UP,turn)
		_rod(p+aa*r,p+bb*r,thick,col,skin)

func _sheet(p: Vector3,w: float,d: float,col: Color,yaw: float) -> void:
	var a := p+Vector3(-w*.5,0,-d*.5).rotated(Vector3.UP,yaw)
	var b := p+Vector3(-w*.5,.008,d*.5).rotated(Vector3.UP,yaw)
	var c := p+Vector3(w*.5,.003,d*.5).rotated(Vector3.UP,yaw)
	var e := p+Vector3(w*.5,.041,-d*.5).rotated(Vector3.UP,yaw)
	_quad(a,b,c,e,col,PLASTER)

func _sign(p: Vector3, caption: String, text_size: float, tint: Color) -> void:
	var text := Label3D.new()
	text.font = THAI
	text.font_size = 38
	text.pixel_size = text_size/38.0
	text.outline_size = 0
	text.modulate = tint
	text.position = p
	text.shaded = true
	text.visibility_range_end = 24.0
	part.add_child(text)
	text.text = caption

func _bench(p: Vector3, w: float, h: float, d: float) -> void:
	for x: float in [-w*.42,w*.42]:
		for z: float in [-d*.36,d*.36]:
			_box(p+Vector3(x,h*.47,z),Vector3(.13,h*.94,.13),WOOD)
		_box(p+Vector3(x,h*.25,0),Vector3(.10,.10,d*.9),TEAK)
	for i in 5:
		_box(p+Vector3(0,h,-d*.4+d*.2*i),Vector3(w,.085,d*.194),TEAK.lightened(.048*(i%3)))

func _lath_tray(p: Vector3, w: float, d: float) -> void:
	_box(p+Vector3.UP*.022,Vector3(w,.047,d),WOOD)
	for side: float in [-1.,1.]:
		_box(p+Vector3(0,.105,d*.5*side),Vector3(w,.205,.08),SAP)
		_box(p+Vector3(w*.5*side,.10,0),Vector3(.085,.195,d),TEAK)
		for sx: float in [-1.,1.]:
			_cylinder(p+Vector3(w*.44*sx,.19,d*.5*side),p+Vector3(w*.44*sx,.19,d*.547*side),.015,.015,TIN,METAL,6)

func _fish(p: Vector3,length: float, color: Color, turn: float) -> void:
	# Fish silhouettes subtly differ across the trays rather than sharing a stamp.
	var t := Vector3.RIGHT.rotated(Vector3.UP,turn)
	var r := Vector3.BACK.rotated(Vector3.UP,turn)
	var nose := p+t*length*.52
	var gill := p+t*length*.19
	var tail := p-t*length*.41
	for side: float in [-1.,1.]:
		_quad(nose,gill+r*length*.16*side,tail,p+Vector3.UP*length*.10,col_variant(color,side),METAL)
		_tri(tail,tail-t*length*.24+r*length*.14*side,tail-t*length*.16,col_variant(color,side),METAL)
	_cylinder(gill+t*length*.12+Vector3.UP*.032,gill+t*length*.12+Vector3.UP*.039,length*.03,length*.03,BLACK,METAL,6)

func col_variant(col: Color, selector: float) -> Color:
	return col.lightened(.12) if selector>0 else col.darkened(.23)

func _fish_market() -> void:
	var slab := Vector3(0,.075,0)
	_box(slab,Vector3(4.7,.13,2.69),Color("#6b6355"),PAVING)
	_bench(Vector3(-.28,.15,.18),2.72,.88,1.12)
	for i in 3:
		var p := Vector3(-1.17+i*.86,1.07,.20)
		_lath_tray(p,.70,.76)
		for j in 4:
			_fish(p+Vector3(.015,.104,-.25+j*.168),.52+.017*(i+j),Color("#a2b5a0") if i!=1 else Color("#788f86"),.06+.16*(j%2)-.10*i)
	# A tied dip net and two drying gaffs finish a single working stall.
	for x: float in [-1.97,1.88]:
		_box(Vector3(x,1.32,-.93),Vector3(.17,2.6,.18),WOOD)
	_rod(Vector3(-2.01,2.48,-.92),Vector3(1.92,2.48,-.92),.062,TEAK,TIMBER)
	for i in 15:
		var x := -1.87+i*.235
		var sag := sin(PI*i/14.)*.24
		_rod(Vector3(x,2.46,-.92),Vector3(x+.14,1.29-sag,-.74),.013,SAP,TIMBER)
	for i in 7:
		var p := Vector3(-1.87+.02*i,2.40-i*.168,-.91+i*.024)
		var middle := p+Vector3(1.64,-.039*i,.008*i)
		_rod(p,middle,.013,SAP,TIMBER)
		_rod(middle,p+Vector3(3.30,0,0),.013,SAP,TIMBER)
	for i in 2:
		var p := Vector3(1.48+i*.23,1.75+i*.24,-.56)
		_rod(p+Vector3(0,-1.58,.44),p,.043,WOOD,TIMBER)
		_rim(p,.27+i*.025,.022,BRASS)
		for k in 4:
			var d := -.16+k*.104
			_rod(p+Vector3(d,-.19,0),p+Vector3(d,.19,0),.008,IVORY,TIMBER)
	_box(Vector3(-1.23,2.68,-.935),Vector3(1.43,.39,.105),INK,METAL)
	_sign(Vector3(-1.23,2.68,-.877),"ปลาแม่น้ำ",.177,IVORY)

	# Indigo canvas: alternating warp, a low rain lip, visible hand-sewn repairs.
	_awning(Vector3(0,2.74,-.99),4.5,2.18,Color("#426d78"),Color("#a29e7d"))
	# White enamel scales suspended above the end of the fish counter.
	_rod(Vector3(1.42,2.40,.55),Vector3(1.42,2.16,.55),.014,BLACK)
	var dial := Vector3(1.42,2.01,.56)
	_cylinder(dial-Vector3.BACK*.06,dial+Vector3.BACK*.04,.18,.174,RED,METAL,18)
	_cylinder(dial+Vector3.BACK*.039,dial+Vector3.BACK*.05,.149,.149,IVORY,PLASTER,20)
	for tick in 11:
		var angle:=(-.82+tick*.164)*PI
		var dir:=Vector3(sin(angle),cos(angle),0)
		_rod(dial+dir*.112+Vector3.BACK*.053,dial+dir*.135+Vector3.BACK*.054,.004,INK)
	_rod(dial+Vector3.BACK*.06,dial+Vector3(-.057,.103,.061),.008,RED)
	var pan:=Vector3(1.42,1.38,.55)
	for i in 3:
		var a:=TAU*i/3.
		_rod(dial-Vector3.UP*.17,pan+Vector3(cos(a)*.25,.052,sin(a)*.25),.009,TIN)
	_cylinder(pan,pan+Vector3.UP*.055,.146,.27,CERAMIC,METAL,16)

	# Bolt the power-cut lamp to the existing market canopy's forward rail.
	_lamp_on_hook(Vector3(-1.88,2.36,.98),.52)

func _lamp_on_hook(top:Vector3,height:float)->void:
	var lamp:Node3D=HURRICANE_LAMP.instantiate()
	lamp.name="PowerCutLantern"
	lamp.position=top-Vector3.UP*height*.50
	lamp.scale=Vector3.ONE*(height/1.91)
	lamp.rotation.y=-.34
	part.add_child(lamp)
	for mesh:MeshInstance3D in lamp.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=27.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod(top+Vector3(-.03,.072,.007),top+Vector3(-.025,-.026,.003),.009,BLACK)

func _cloth_at(p:Vector3,w:float,d:float,u:float,v:float)->Vector3:
	return p+Vector3(w*(u-.5),-.31*v-.14*sin(PI*u)-.09*sin(PI*v)+.027*cos(TAU*6.*u)*v,d*v)

func _awning(p:Vector3,w:float,d:float,a:Color,b:Color)->void:
	for u in 18:
		var l:=u/18.
		var r:=(u+1.)/18.
		var col:=a if u%3!=2 else b
		for j in 4:
			var f:=j/4.
			var t:=(j+1.)/4.
			_quad(_cloth_at(p,w,d,l,f),_cloth_at(p,w,d,l,t),_cloth_at(p,w,d,r,t),_cloth_at(p,w,d,r,f),col,PLASTER)
		var left:=_cloth_at(p,w,d,l,1.)
		var right:=_cloth_at(p,w,d,r,1.)
		var drop:=Vector3.DOWN*.16
		_quad(left,right,right+drop,left+drop,col.darkened(.13),PLASTER)
		_tri(left+drop,right+drop,left.lerp(right,.5)+Vector3.DOWN*.21,col.darkened(.19),PLASTER)
	var patch_col:=a.lightened(.16)
	_quad(_cloth_at(p,w,d,.553,.50)+Vector3.UP*.016,_cloth_at(p,w,d,.561,.76)+Vector3.UP*.016,
		_cloth_at(p,w,d,.652,.74)+Vector3.UP*.016,_cloth_at(p,w,d,.640,.51)+Vector3.UP*.016,patch_col,PLASTER)
	for u:float in [.018,.982]:
		var tip:=_cloth_at(p,w,d,u,.97)-Vector3.UP*.035
		var back:=_cloth_at(p,w,d,u,.02)
		_rod(Vector3(tip.x,.11,tip.z),tip,.046,TEAK,TIMBER)
		_rod(back,tip,.033,SAP,TIMBER)
		_rod(tip-Vector3.UP*.44,tip.lerp(back,.19),.026,WOOD,TIMBER)
		for k in 3:
			_cylinder(tip+Vector3.UP*(-.115+k*.036),tip+Vector3.UP*(-.09+k*.036),.052,.052,BRASS,TIMBER,7,false)
	_rod(_cloth_at(p,w,d,.01,.98)-Vector3.UP*.056,_cloth_at(p,w,d,.99,.98)-Vector3.UP*.056,.043,TEAK,TIMBER)

func _relief_pier()->void:
	# Reused ferry shelter. A rescue long-tail is hauled out for repairs, not
	# another big roof: a high bow, striped gunwales, four open frames, slung
	# engine, propeller shaft, and damp tarpaulin identify it in silhouette.
	# Entire hull sits off the encounter apron and out of the road.
	for z:float in [-1.5,1.5]:
		_box(Vector3(0,.16,z),Vector3(1.65,.32,.25),WOOD)
		for x:float in [-.57,.57]:
			_rod(Vector3(x*.44,.20,z),Vector3(x,.46,z),.07,TEAK,TIMBER)
	var outer:=[Color("#734939"),Color("#9d5940"),Color("#bb9262")]
	for side:float in [-1.,1.]:
		for i in 16:
			var u:=i/16.
			var v:=(i+1.)/16.
			for j in 3:
				var f:=j/3.; var g:=(j+1.)/3.
				_quad(_keel(u,f,side),_keel(v,f,side),_keel(v,g,side),_keel(u,g,side),outer[j],TIMBER)
			_rod(_keel(u,1.,side),_keel(v,1.,side),.048,JADE,TIMBER)
			_rod(_keel(u,.74,side),_keel(v,.74,side),.018,IVORY,TIMBER)
		for j in 5:
			var t:=.17+j*.14
			_rod(_keel(t,.11,side),_keel(t,.96,side),.034,SAP,TIMBER)
	for t:float in [.23,.52,.75]:
		var w:=absf(_keel(t,.87,1.).x)*2.
		_box(Vector3(0,_keel(t,.83,1.).y,_keel(t,.83,1.).z),Vector3(w,.068,.22),TEAK)
	var bow:=_keel(1.,1.,1.)
	_rod(bow,bow+Vector3(.015,.67,.23),.074,TEAK,TIMBER)
	# The prow's three knotted strips are folded triangles, not sprites.
	for i in 3:
		var top:=bow+Vector3(0,.46-i*.036,.17)
		var mid:=top+Vector3(-.12+i*.105,-.14,.07)
		var tail:=top+Vector3(-.16+i*.16,-.38+i*.074,.12)
		var c:Color=[RUST,IVORY,BRASS][i]
		_quad(top,top+Vector3.RIGHT*.069,mid+Vector3.RIGHT*.049,mid,c,PLASTER)
		_tri(mid,mid+Vector3.RIGHT*.049,tail,c.darkened(.12),PLASTER)
	var eng:=Vector3(0,1.0,-1.82)
	_box(eng,Vector3(.50,.37,.48),BLACK,METAL)
	for i in 5:
		_box(eng+Vector3(0,-.13+.06*i,-.03),Vector3(.54,.024,.41),TIN,METAL)
	_cylinder(eng+Vector3(-.24,.04,.11),eng+Vector3(-.32,.04,.11),.12,.12,RED,METAL,12)
	_rod(eng+Vector3(0,.055,-.13),eng+Vector3(0,-.53,-2.20),.033,TIN)
	# Flood staff and rescue ring fixed to a slatted rack beside the boat.
	for x:float in [1.12,2.25]:
		_box(Vector3(x,.92,-.92),Vector3(.11,1.84,.13),TEAK)
	for y:float in [.88,1.43,1.77]:
		_box(Vector3(1.68,y,-.92),Vector3(1.36,.11,.10),WOOD)
	_box(Vector3(2.25,.96,-.82),Vector3(.158,1.85,.034),IVORY,PLASTER)
	for i in 17:
		_box(Vector3(2.255,.16+i*.095,-.797),Vector3(.134 if i%5==0 else .064,.019,.011),RUST,METAL)
	# Battered kerosene lamp kept with the emergency rings.
	_rod(Vector3(1.14,1.77,-.89),Vector3(1.12,1.77,-.60),.018,BLACK)
	_lamp_on_hook(Vector3(1.12,1.76,-.60),.46)
	# Deliberately three short hull sections; not a huge invisible courtyard box.
	var hull:=StaticBody3D.new()
	hull.name="BoatHull"
	part.add_child(hull)
	for station:Array in [[-1.88,.62,1.56],[0.,1.08,2.2],[1.93,.57,1.55]]:
		var sweep:=CollisionShape3D.new()
		var plank:=BoxShape3D.new()
		plank.size=Vector3(station[1],.60,station[2]);sweep.shape=plank
		sweep.position=Vector3(0,.52,station[0]);hull.add_child(sweep)
	var ring:=Vector3(1.62,1.20,-.80)
	for i in 24:
		var a:=TAU*i/24.; var b:=TAU*(i+1)/24.
		var c:=IVORY if i%6<2 else Color("#d37640")
		_rod(ring+Vector3(cos(a),sin(a),0)*.34,ring+Vector3(cos(b),sin(b),0)*.34,.075,c,PLASTER)
	_rim(ring-Vector3.BACK*.032,.448,.012,SAP,TIMBER)
	_rod(ring+Vector3.UP*.32,ring+Vector3(.08,.56,-.065),.016,WOOD,TIMBER)

func _keel(t:float,h:float,side:float)->Vector3:
	var taper:=pow(maxf(0.,sin(PI*t)),.55)
	var height:=.29+.56*h+.28*pow(1.-t,5.)+.73*pow(t,5.)
	return Vector3(side*(.021+taper*(.16+.46*h)),height,-2.77+5.63*t+.12*h*(2.*t-1.))

func _school_gallery() -> void:
	var base := Vector3(0,1.78,-.26)
	_box(base,Vector3(3.44,1.92,.16),TEAK)
	_box(base+Vector3.BACK*.094,Vector3(3.25,1.72,.018),INK)
	_box(base+Vector3(0,-.88,.23),Vector3(3.44,.09,.35),SAP)
	for x: float in [-1.58,1.58]:
		_box(Vector3(x,.92,-.51),Vector3(.16,1.84,.18),WOOD)
		_rod(Vector3(x,.13,.25),Vector3(x,.89,-.48),.041,WOOD,TIMBER)
	_sign(Vector3(0,2.42,-.143),"ระดับน้ำหน้าฝน",.189,CHALK)
	# Chalk axis, handwritten tide line, two flood-warning dates, and chalk.
	var p := Vector3(-1.26,1.19,-.14)
	_rod(p,p+Vector3(2.51,0,0),.013,CHALK,PLASTER)
	_rod(p,p+Vector3(0,.90,0),.013,CHALK,PLASTER)
	var points := [0.18,0.22,0.19,0.26,0.39,0.43,0.41,0.64,0.73,0.69,0.85]
	for i in points.size()-1:
		_rod(p+Vector3(.215*i,float(points[i]),.009),p+Vector3(.215*(i+1),float(points[i+1]),.01),.013,Color("#b7b66a"),PLASTER)
	for i in 6:
		_rod(p+Vector3(.36*i,.061,0),p+Vector3(.36*i,-.061,0),.009,CHALK,PLASTER)
	_cylinder(Vector3(-1.04,.94,-.015),Vector3(-.93,.94,.022),.022,.022,IVORY,PLASTER,6)
	# A wet satchel, schoolbook and a folded paper model await the absent pupil.
	_bench(Vector3(1.93,.04,1.18),1.69,.52,.67)
	_box(Vector3(2.28,.73,1.19),Vector3(.56,.28,.30),Color("#596850"),TIMBER,-.15)
	_box(Vector3(2.28,.74,1.353),Vector3(.56,.20,.054),JADE,TIMBER,-.15)
	_rod(Vector3(2.11,.85,1.18),Vector3(2.43,.85,1.18),.025,WOOD,TIMBER)
	_box(Vector3(1.58,.613,1.31),Vector3(.34,.061,.41),RED,TIMBER,.18)
	_sheet(Vector3(1.67,.65,1.17),.29,.32,IVORY,-.09)
	_tri(Vector3(1.62,.67,1.10),Vector3(1.30,.665,1.21),Vector3(1.65,.741,1.32),IVORY,PLASTER)

func _pump_yard() -> void:
	# Mechanic's retired pressure rig: rounded pump housing on concrete plinth,
	# joined to a handwheel and gauge instead of decorative disconnected pipes.
	_box(Vector3(0,.15,0),Vector3(4.02,.30,1.99),Color("#7d8072"),PLASTER)
	_box(Vector3(-.22,.37,0),Vector3(2.11,.19,1.38),BLACK,METAL)
	var ax := Vector3(-.48,1.10,0)
	_cylinder(ax-Vector3.BACK*.44,ax+Vector3.BACK*.37,.66,.58,JADE,METAL,14)
	for z: float in [-.38,.33]:
		_cylinder(ax+Vector3(0,0,z),ax+Vector3(0,0,z+.11),.68,.68,TIN,METAL,16)
		for i in 9:
			var a := TAU*i/9.
			var v := ax+Vector3(cos(a)*.61,sin(a)*.61,z+.11)
			_cylinder(v,v+Vector3.BACK*.07,.045,.045,BRASS,METAL,6)
	var neck := Vector3(.02,1.20,0)
	_cylinder(neck,neck+Vector3.RIGHT*.80,.29,.32,JADE,METAL,12)
	_cylinder(neck+Vector3.RIGHT*.73,neck+Vector3.RIGHT*.93,.43,.43,TIN,METAL,14)
	_cylinder(neck+Vector3.RIGHT*.90,neck+Vector3(1.29,-.58,0),.32,.26,JADE,METAL,12)
	_cylinder(neck+Vector3(1.29,-.58,0),neck+Vector3(1.29,-.74,0),.34,.34,TIN,METAL,12)
	var rail := Vector3(-.52,1.10,.55)
	_cylinder(rail,rail+Vector3.BACK*.18,.20,.18,BRASS)
	_rim(rail+Vector3.BACK*.32,.38,.044,RUST)
	for i in 5:
		var a := TAU*i/5.
		var p := rail+Vector3.BACK*.32
		_rod(p,p+Vector3(cos(a),sin(a),0)*.375,.024,RUST)
	_rod(ax+Vector3(.21,.49,0),ax+Vector3(.46,1.00,.05),.072,BRASS)
	var gauge := ax+Vector3(.46,1.01,.13)
	_cylinder(gauge-Vector3.BACK*.12,gauge,.207,.207,BLACK,METAL,14)
	_cylinder(gauge,gauge+Vector3.BACK*.005,.167,.167,CERAMIC,METAL,14)
	_rod(gauge+Vector3.BACK*.013,gauge+Vector3(.106,.117,.014),.012,RUST)
	# Salt scaling and a handmade maintenance mark at ankle height.
	for i in 5:
		_box(Vector3(-1.65+i*.30,.235,1.003),Vector3(.23,.044,.015),IVORY,PLASTER)
	_box(Vector3(1.55,.24,1.007),Vector3(.19,.122,.025),RED,PLASTER)

func _signal_yard() -> void:
	# Rolled grounding braid and a retired relay patch panel beside the mast.
	for x: float in [-1.21,1.21]:
		_box(Vector3(x,.165,0),Vector3(.33,.33,1.55),Color("#979083"),PLASTER)
		_box(Vector3(x,1.28,-.24),Vector3(.17,2.27,.19),TIN,METAL)
	_box(Vector3(0,1.43,-.21),Vector3(2.60,1.52,.33),JADE,METAL)
	_box(Vector3(0,1.42,-.016),Vector3(2.42,1.29,.07),BLACK,METAL)
	for x: float in [-.84,0.,.84]:
		var p := Vector3(x,1.96,.08)
		for j in 4:
			_cylinder(p+Vector3.UP*.063*j,p+Vector3.UP*(.063*j+.051),.116,.068,CERAMIC,METAL,11)
		_rod(p+Vector3(0,.26,0),p+Vector3(0,.42,0),.036,BRASS)
		for y: float in [.91,1.15,1.39]:
			_cylinder(Vector3(x,y,.019),Vector3(x,y,.064),.086,.077,TIN,METAL,10)
			_cylinder(Vector3(x,y,.064),Vector3(x,y,.087),.034,.034,BLACK,METAL,8)
	for i in 5:
		_box(Vector3(.59-.28*i,1.64,.041),Vector3(.11,.077,.022),IVORY,METAL)
	for i in 3:
		var a := Vector3(-.61+i*.60,.38,.95+float(i%2)*.18)
		_rim(a,.32+.033*i,.032,TEAK,TIMBER,PI*.5)
		_rim(a+Vector3.DOWN*.035,.26+.039*i,.022,BLACK,METAL,PI*.5)
	_rod(Vector3(-.85,2.32,.08),Vector3(-1.40,2.84,-.55),.038,BLACK)
	_rod(Vector3(-1.40,2.84,-.55),Vector3(-1.48,2.93,-1.60),.038,BLACK)

func _landing_booth() -> void:
	# Flood-stained ferry-ticket cabinet and little bench outside the bell hall.
	_box(Vector3(0,.23,0),Vector3(2.76,.46,2.05),Color("#6e6e62"),PLASTER)
	for x: float in [-1.05,1.05]:
		for z: float in [-.75,.69]:
			_box(Vector3(x,1.50,z),Vector3(.18,2.61,.18),TEAK)
	for i in 9:
		_box(Vector3(0,.55+.122*i,.68),Vector3(2.08,.108,.14),TEAK.darkened(.035*(i%3)))
		_box(Vector3(0,.55+.218*i,-.75),Vector3(2.08,.206,.12),TEAK.lightened(.016*(i%3)))
	_box(Vector3(0,1.71,.80),Vector3(2.27,.16,.65),SAP)
	for x: float in [-1.04,1.04]:
		_box(Vector3(x,1.93,-.04),Vector3(.12,1.99,1.57),TEAK)
		for i in 6:
			_rod(Vector3(x+signf(x)*.071,1.18+.22*i,-.82),Vector3(x+signf(x)*.071,1.18+.22*i,.73),.012,WOOD,TIMBER)
	var h := Vector3(0,3.33,-.17)
	for i in 16:
		var x := -1.51+.188*i
		var c := RUST.darkened(.050*(i%3))
		_quad(h+Vector3(x,0,0),h+Vector3(x+.184,0,0),h+Vector3(x+.184,-.53,1.28),h+Vector3(x,-.53,1.28),c,TILE)
		_quad(h+Vector3(x+.184,0,0),h+Vector3(x,0,0),h+Vector3(x,-.43,-1.04),h+Vector3(x+.184,-.43,-1.04),c,TILE)
		_rod(h+Vector3(x,.027,0),h+Vector3(x,-.503,1.28),.033,TEAK,TILE)
	_box(Vector3(0,2.50,.81),Vector3(2.22,.42,.16),INK,METAL)
	_sign(Vector3(0,2.49,.897),"ตั๋วเรือท่าล่าง",.202,IVORY)
	for x: float in [-.87,.87]:
		for y: float in [.77,1.38]:
			_cylinder(Vector3(x,y,.761),Vector3(x,y,.787),.035,.035,BRASS,METAL,6)
	_bench(Vector3(1.90,0,1.05),1.20,.48,.60)
	for i in 5:
		_sheet(Vector3(.44+.05*i,1.799+.003*i,.81-.035*i),.24,.19,IVORY,.24-.06*i)
	_cylinder(Vector3(-.65,1.80,.89),Vector3(-.65,1.851,.89),.088,.088,BRASS,METAL,14)
	_cylinder(Vector3(-.65,1.852,.89),Vector3(-.65,1.955,.89),.025,.054,WOOD,TIMBER,10)
