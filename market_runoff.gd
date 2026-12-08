extends Node3D
## Two tiny flush surfaces share one opaque mesh/material (not a water
## simulator); the cue is driven only by the real restored market signal.
const WATER:=preload("res://assets/world/market-runoff.gdshader")
const CHANNEL_FROM:=Vector2(-91.19,-98.68)
const CHANNEL_TO:=Vector2(-77.90,-98.85)
const MARKET_WIDTH:=.63
const WATER_LINE:=Color("#5d6e57")
const BASALT:=Color("#6b7062")
const SLATE:=Color("#415452")
const RUST:=Color("#a5724c")
const BROWN:=Color("#8d6a4b")
const SKIN:=Color("#b08e60")
const SORTING_LAMP:=Vector3(-84.74,2.31,-99.91)

var restored:=false
var reduced:=false
var flow:=0.0
var surface:MeshInstance3D
var mat:ShaderMaterial
var mesh_data:=SurfaceTool.new()

func build(w) -> void:
	name="MarketRunoff"
	mesh_data.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Existing wet garden: inset far enough behind the bamboo curb that
	# the opaque ripple mesh does not paint over plants/stone rims.
	var inlet:=PackedVector2Array([Vector2(6.26,11.81),Vector2(6.32,10.47),Vector2(6.64,6.56),
		Vector2(7.01,3.52),Vector2(8.48,2.30),Vector2(14.10,1.82),
		Vector2(17.50,2.96),Vector2(17.34,11.19),Vector2(15.67,12.99),Vector2(10.46,13.43)])
	_pool(inlet,.092,.62)
	var side:=(CHANNEL_TO-CHANNEL_FROM).normalized().orthogonal()
	_pool(PackedVector2Array([CHANNEL_FROM+side*.25,CHANNEL_TO+side*.25,CHANNEL_TO-side*.24,CHANNEL_FROM-side*.24]),.088,.82)
	mat=ShaderMaterial.new()
	mat.shader=WATER
	mesh_data.set_material(mat)
	mesh_data.index()
	surface=MeshInstance3D.new()
	surface.name="RunoffSheets"
	surface.mesh=mesh_data.commit()
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_finish_edges(w,side)
	_landing_catchment(w)
	_market_wet_marks(w,side)
	_market_arcade(w)
	set_process(false)

func _pool(points:PackedVector2Array,y:float,light_gain:float) -> void:
	var faces:=Geometry2D.triangulate_polygon(points)
	for i in range(0,faces.size(),3):
		for j:int in [0,2,1]:
			var p:=points[faces[i+j]]
			mesh_data.set_normal(Vector3.UP)
			mesh_data.set_uv(Vector2(p.x,p.y))
			mesh_data.set_color(Color(light_gain,1.,1.))
			mesh_data.add_vertex(Vector3(p.x,y,p.y))

func set_restored(value:bool, motion_off:bool=false) -> void:
	if restored==value and reduced==motion_off: return
	restored=value
	reduced=motion_off
	mat.set_shader_parameter("active_motion",0.0 if reduced else 1.0)
	if reduced or not restored:
		flow=float(restored)
		mat.set_shader_parameter("flow",flow)
	set_process(not reduced and not is_equal_approx(flow,float(restored)))

func _process(dt:float)->void:
	flow=move_toward(flow,float(restored),dt*.64)
	mat.set_shader_parameter("flow",flow)
	if is_equal_approx(flow,float(restored)):set_process(false)

func _finish_edges(w,n:Vector2) -> void:
	w.skin=w.SurfaceSkin.PLASTER
	w._path(CHANNEL_FROM,CHANNEL_TO,MARKET_WIDTH+.30,Color("#6b6756"),.080)
	w._path(CHANNEL_FROM,CHANNEL_TO,MARKET_WIDTH,SLATE,.083)
	var tangent:=(CHANNEL_TO-CHANNEL_FROM).normalized()
	for i in 29:
		var s:=(i+.43)/29.
		var p:=CHANNEL_FROM.lerp(CHANNEL_TO,s)
		for side:float in [-1.,1.]:
			var o:=n*side*(.34+.014*sin(i*2.7))
			var light:=BASALT.lightened(.045*sin(i*4.35)+.024*side)
			var run:=Vector2(tangent.x,tangent.y)*.196
			w._path(p-run+o,p+run+o,.108,light,.094)
			w._path(p-run*.72+o-n*side*.051,p+run*.75+o-n*side*.051,.018,WATER_LINE,.096)
	for tc:float in [.145,.525,.869]:
		_grating(w,CHANNEL_FROM.lerp(CHANNEL_TO,tc),tangent,n)

func _grating(w,p:Vector2,dir:Vector2,n:Vector2) -> void:
	# Flush cast-iron crosses keep top of gutter navigable. Physical ground
	# stays at the quest's original grade; no hidden lip.
	w.skin=w.SurfaceSkin.TIN
	for side:float in [-1.,1.]:
		var a:=p+side*n*.259
		w._path(a-dir*.305,a+dir*.305,.046,Color("#655948"),.107)
	for j in 8:
		var a:=p+dir*((j-3.5)*.078)
		w._path(a-n*.261,a+n*.261,.048,SLATE.lightened(.062*(j%3)),.109)
	for k:float in [-.239,.237]:
		for h:float in [-.211,.211]:
			var m:=p+dir*k+n*h
			w._frustum(Vector3(m.x,.112,m.y),Vector3(m.x,.116,m.y),.014,.011,RUST,5)

func _landing_catchment(w) -> void:
	# Market terrace ballast and old enamel runoff bricks, placed behind
	# existing stops. None crosses the bench approach or Mali's sightline.
	var at:=Vector3(7.22,0,10.57)
	w.skin=w.SurfaceSkin.PLASTER
	w._box(at+Vector3.UP*.139,Vector3(1.21,.274,.53),BASALT,.14)
	w._box(at+Vector3.UP*.283,Vector3(1.29,.079,.56),BASALT.lightened(.13),.14)
	for j in 5:
		var x:=float(j)*.21-.42
		w._box(at+Vector3(x,.257,.278).rotated(Vector3.UP,.14),Vector3(.164,.055,.016),WATER_LINE,.14)
		var m:=at+Vector3(x,.213,.272).rotated(Vector3.UP,.14)
		w._box(m,Vector3(.117,.029,.014),WATER_LINE.darkened(.21),.14)
	w.skin=w.SurfaceSkin.TIN
	var lip:=at+Vector3(.02,.361,.128)
	w._frustum(lip,lip+Vector3(.017,-.097,.225),.112,.093,SLATE,10)
	w._frustum(lip+Vector3(.017,-.097,.224),lip+Vector3(.018,-.135,.300),.10,.100,SLATE.lightened(.12),10)
	w._frustum(lip+Vector3(.018,-.137,.302),lip+Vector3(.018,-.143,.311),.071,.070,Color("#2d413a"),10)
	# Cast hooks retain a removable timber debris screen above the inlet.
	for x:float in [-.43,.29]:
		var hi:=at+Vector3(x,.376,.032)
		w._beam(hi,hi+Vector3(0,.127,-.025),.027,RUST)
		w._beam(hi+Vector3(0,.127,-.025),hi+Vector3(.062,.178,-.015),.022,RUST)
	w._reed_fan(at+Vector3(.54,0,.47),.63)

func _market_wet_marks(w,n:Vector2) -> void:
	var body:=StaticBody3D.new()
	body.name="MarketDryingTable"
	w.add_child(body)
	# A woven fish tray drying under the fixed overhang, never in the
	# receiver ring or beside the Far Shore clue (-76.4,-94.8).
	var p:=Vector3(-84.67,0,-100.13)
	w.skin=w.SurfaceSkin.TEAK
	for x:float in [-.69,.69]:
		for z:float in [-.24,.27]:
			w._box(p+Vector3(x,.454,z),Vector3(.115,.89,.122),BROWN.darkened(.15))
		for j in 2:
			var b:=p+Vector3(x,.199+j*.08,.298)
			w._box(b,Vector3(.126,.083,.064),Color("#546154").darkened(j*.11))
		w._beam(p+Vector3(x,.48,-.28),p+Vector3(x,.81,.28),.046,SKIN.darkened(.16))
	for j in 5:
		var z:float=-.246+j*.132
		w._box(p+Vector3(0,.914,z),Vector3(1.61,.087,.120),BROWN.lightened(.057*sin(j*4.3)))
	for a:Vector2 in [Vector2(-.41,.03),Vector2(.38,-.092)]:
		var tray:=p+Vector3(a.x,.966,a.y)
		w._frustum(tray,tray+Vector3.UP*.044,.237,.293,BROWN,12)
		w._frustum(tray+Vector3.UP*.042,tray+Vector3.UP*.063,.296,.292,SKIN,14)
		w._frustum(tray+Vector3.UP*.061,tray+Vector3.UP*.065,.240,.262,SKIN.darkened(.35),12)
		for j in 11:
			var off: float=(j-5)*.043
			var len:=sqrt(maxf(.003,.244*.244-off*off))
			w._beam(tray+Vector3(-len,.070,off),tray+Vector3(len,.071,off+.004*sin(j*3.1)),.006,SKIN.lightened(.054*(j%3)))
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(1.54,.952,.652);shape.shape=box
	body.add_child(shape);shape.position=p+Vector3.UP*.478
	w.skin=w.SurfaceSkin.PLASTER
	# Slate splash zones feather from the walls into the dry apron,
	# irregular around exposed bolt holes rather than a uniform color line.
	for i in 14:
		var step:=(i+.5)/14.
		var at:=CHANNEL_FROM.lerp(CHANNEL_TO,step)+n*.50
		var xx:=.25+.15*absf(sin(i*2.48))
		w._flat(at.x,at.y,xx,.10+.045*absf(cos(i*1.7)),BASALT.darkened(.12),.071)

func _market_arcade(w) -> void:
	# A small working threshold attached to the old trade hall: eaves protect
	# the ledger/drying boards and a clear plank passage meets the drain.
	# Plan relationship inspired by UNESCO's Sam Chuk documented street;
	# no reference photos/logos/models are reused.
	w.skin=w.SurfaceSkin.TEAK
	var a:=Vector3(-90.22,3.25,-101.32)
	var b:=a+Vector3.RIGHT*14.43
	var e:=Vector3(0,-.495,2.33)
	w._beam(a+e,b+e,.097,BROWN.darkened(.24))
	w._beam(a+Vector3(0,-.078,0),b+Vector3(0,-.078,0),.083,BROWN.darkened(.18))
	for x:float in [-90.02,-86.05,-80.88,-76.27]:
		var under:=Vector3(x,2.75,-99.08)
		w._beam(under,Vector3(x,3.255,-101.37),.066,BROWN)
		w._beam(under+Vector3(0,-.22,-.05),under+Vector3(.44,.07,.0),.041,SKIN)
	for x:float in [-89.58,-76.58]:
		var post:=Vector3(x,0,-99.17)
		w._box(post+Vector3.UP*1.37,Vector3(.179,2.73,.191),BROWN)
		for j in 5:
			var y:=.23+j*.066
			w._box(post+Vector3(.085,y,.031*sin(j*2.1)),Vector3(.031,.048+.013*sin(j),.111),WATER_LINE.darkened(.045*j))
		for y:float in [.57,2.32]:
			w._box(post+Vector3.UP*y,Vector3(.217,.089,.215),SKIN.darkened(.18))
		w._beam(post+Vector3.UP*2.14,post+Vector3(.48,2.72,0),.056,SKIN)
		w._beam(post+Vector3.UP*2.08,post+Vector3(0,2.83,-.62),.047,BROWN)
	w.skin=w.SurfaceSkin.TIN
	for i in 51:
		var x:=float(i)*.283
		var p:=a+Vector3.RIGHT*x
		var col:=Color("#637672").darkened(.034*(i%3)+.035*sin(i*2.72))
		var u:=Vector3(.13,.036,0)
		var v:=Vector3(.287,0,0)
		w._quad(p,p+e,p+e+u,p+u,col.lightened(.11))
		w._quad(p+u,p+e+u,p+e+v,p+v,col)
	var drain:=b+e+Vector3(-.19,-.03,.023)
	w._beam(a+e+Vector3(0,-.049,.026),b+e+Vector3(0,-.049,.026),.075,Color("#455a54"))
	w._beam(drain,drain+Vector3(.004,-.43,-.18),.054,SLATE)
	w._beam(drain+Vector3(.004,-.43,-.18),drain+Vector3(.004,-2.31,-.18),.050,SLATE)
	w._beam(drain+Vector3(.004,-2.31,-.18),drain+Vector3(-.365,-2.31,-.09),.050,RUST.darkened(.16))
	for y:float in [-1.38,-1.85]:
		w._frustum(drain+Vector3(.004,y,-.18),drain+Vector3(.004,y+.071,-.18),.062,.061,RUST,9)
	# Chalked waterline and alternating smooth repair strips on the wet bay
	# sill; no modern decals or environmental billboard text.
	w.skin=w.SurfaceSkin.PLASTER
	for i in 11:
		var p:=Vector3(-89.88+float(i)*1.25,.18,-100.55)
		w._box(p,Vector3(1.18,.25,.49),BASALT.darkened(.045*sin(i*1.93)))
		for j in 4:
			var x:=.23*(j-1.5)
			var v:=p+Vector3(x,.057+.014*sin(j*2.65+i),.247)
			w._box(v,Vector3(.171+.013*cos(j*2.3),.016,.009),WATER_LINE.lightened(.08*(j%2)))
	w._hanging_paper(Vector3(-88.94,2.21,-99.42),Color("#ffcc86"),.73)
	w._hanging_paper(Vector3(-77.44,2.20,-99.40),Color("#f7bd81"),.81)
	_sorting_lamp(w)
	for x:float in [-89.58,-76.58]:
		_support(w,Vector3(x,0,-99.17))

func _sorting_lamp(w)->void:
	# A shaded utility lamp directly above the sorting table. The visible
	# fitting and Weather's selected practical share this exact anchor.
	w.skin=w.SurfaceSkin.TIN
	var lamp:=SORTING_LAMP
	var bracket:=Vector3(lamp.x,2.962,-101.265)
	for x:float in [-.076,.076]:
		w._frustum(bracket+Vector3(x,0,-.031),bracket+Vector3(x,0,.027),.023,.020,RUST,6)
	w._box(bracket,Vector3(.208,.129,.062),SLATE)
	var elbow:=Vector3(lamp.x,2.869,lamp.z)
	w._beam(bracket,elbow,.030,SLATE)
	w._beam(bracket-Vector3.UP*.104,elbow-Vector3.UP*.054,.023,RUST)
	w._beam(elbow,lamp+Vector3.UP*.258,.032,SLATE)
	w._frustum(lamp+Vector3.UP*.138,lamp+Vector3.UP*.241,.239,.094,Color("#59685d"),16)
	w._frustum(lamp+Vector3.UP*.117,lamp+Vector3.UP*.143,.251,.239,Color("#b19c70"),16)
	w._frustum(lamp+Vector3.UP*.027,lamp+Vector3.UP*.118,.052,.085,Color("#ffdba2"),12,true)
	w._frustum(lamp-Vector3.UP*.022,lamp+Vector3.UP*.028,.016,.052,Color("#ffca85"),12,true)
	for i in 4:
		var a:=TAU*i/4.
		var n:=Vector3(cos(a),0,sin(a))
		w._beam(lamp+n*.149+Vector3.UP*.118,lamp+n*.083-Vector3.UP*.052,.012,SLATE)
		w._beam(lamp+n*.083-Vector3.UP*.052,lamp+n.rotated(Vector3.UP,PI*.5)*.082-Vector3.UP*.052,.011,RUST.darkened(.24))

func sorting_lamp_world_position()->Vector3:
	return to_global(SORTING_LAMP)

func _support(w,at:Vector3)->void:
	var body:=StaticBody3D.new()
	body.name="ArcadeSupport"
	w.add_child(body)
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(.20,2.72,.205);c.shape=box
	body.add_child(c);c.position=at+Vector3.UP*1.36
