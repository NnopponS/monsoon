extends RefCounted
## Welcome-side services use actual fixtures, not sprites, labels or billboards.
## The baked pictograms are painted on physical objects. Their silhouettes are
## deliberately different: evenly balanced brass trays versus an open rain seat.
const MALI_AIM := Vector3(-3.30,1.57,5.92)
const SHELTER_AIM := Vector3(3.96,1.07,1.80)
const MARKET_SIGN := Vector3(-3.43,2.67,6.04)
const REST_SIGN := Vector3(4.25,1.99,2.74)
const SEAT := Vector3(4.55,0,1.53)
const INK := Color("#314644")
const BRASS := Color("#c99b59")
const GOLD := Color("#e6be70")
const WOOD := Color("#815e40")
const TEAK := Color("#a68157")
const CLOTH := Color("#56766c")
const IVORY := Color("#ead5a3")

static func build(w) -> void:
	_mali_counter(w)
	_rest_shelter(w)

static func _bracket(w,a:Vector3,b:Vector3) -> void:
	w.skin=w.SurfaceSkin.TIN
	w._beam(a,b,.024,INK)
	w._frustum(a+Vector3.BACK*.01,a+Vector3.BACK*.031,.036,.028,BRASS,7)

static func _plaque(w,c:Vector3,size:Vector2,bg:Color,trim:Color) -> void:
	w.skin=w.SurfaceSkin.TEAK
	# Rounded/chipped painted board, rather than a UI rectangle hovering
	# in the scene. Old teak is visible around the embedded plate.
	var u:=size.x*.5+.039
	var half_h:=size.y*.5+.038
	var corners:Array[Vector2]=[Vector2(-u,-half_h+.024),Vector2(-u+.023,-half_h),Vector2(u-.039,-half_h),
		Vector2(u,-half_h+.038),Vector2(u,half_h-.025),Vector2(u-.026,half_h),Vector2(-u+.035,half_h),Vector2(-u,half_h-.044)]
	for i in corners.size():
		var a:=corners[i];var b:=corners[(i+1)%corners.size()]
		var pa:=c+Vector3(a.x,a.y,.047);var pb:=c+Vector3(b.x,b.y,.047)
		w._quad(pa-Vector3.BACK*.094,pb-Vector3.BACK*.094,pb,pa,WOOD.darkened(.054*sin(i*2.1)))
		w._tri(c+Vector3.BACK*.047,pa,pb,WOOD)
	w.skin=w.SurfaceSkin.TIN
	w._box(c+Vector3.BACK*.050,Vector3(size.x,size.y,.018),bg)
	w._box(c+Vector3(0,-size.y*.50,.055),Vector3(size.x+.04,.032,.021),trim.darkened(.14))
	w._box(c+Vector3(0,size.y*.50,.055),Vector3(size.x+.04,.032,.021),trim)
	for s:float in [-1.,1.]:
		w._box(c+Vector3(s*size.x*.495,0,.055),Vector3(.023,size.y,.022),trim.darkened(.19))
		for v:float in [-1.,1.]:
			var d:=c+Vector3(s*size.x*.423,v*size.y*.405,.062)
			w._frustum(d,d+Vector3.BACK*.014,.022,.018,BRASS.darkened(.24),7)
			# A few chips show the older primer beneath the enamel.
			w._box(d+Vector3(s*.027,-v*.032,-.001),Vector3(.043+.013*(1.+v),.009,.007),trim.darkened(.27))

static func _stroke(w,c:Vector3,points:Array[Vector2],width:float,ink:Color) -> void:
	# Filled brush drag in the sign plane, separated from the enamel by 4 mm.
	for i in range(points.size()-1):
		var a:=points[i];var b:=points[i+1];var n:=(b-a).orthogonal().normalized()*width
		var x:=c+Vector3(a.x,a.y,0);var z:=c+Vector3(b.x,b.y,0)
		var v:=Vector3(n.x,n.y,0)
		w._quad(x-v,z-v,z+v,x+v,ink)

static func _mali_counter(w) -> void:
	var c:=MARKET_SIGN
	_plaque(w,c,Vector2(1.49,.45),Color("#345b51"),BRASS)
	for x:float in [-.58,.58]:
		# Two real brackets bolt into the existing kiosk awning rail.
		_bracket(w,c+Vector3(x,-.196,.028),Vector3(c.x+x,2.382,5.824))
	var p:=c+Vector3(0,0,.069)
	_stroke(w,p,[Vector2(0,-.136),Vector2(0,.148)],.016,IVORY)
	_stroke(w,p,[Vector2(-.37,.075),Vector2(-.18,.105),Vector2(0,.104),Vector2(.20,.10),Vector2(.37,.075)],.013,GOLD)
	_stroke(w,p,[Vector2(-.145,-.136),Vector2(.145,-.136)],.014,GOLD)
	for s:float in [-1.,1.]:
		_stroke(w,p,[Vector2(s*.33,.078),Vector2(s*.43,-.066),Vector2(s*.197,-.066),Vector2(s*.33,.078)],.008,IVORY)
		w._tri(p+Vector3(s*.43,-.072,0),p+Vector3(s*.198,-.072,0),p+Vector3(s*.314,-.13,0),GOLD)
		var bud:=p+Vector3(s*.559,-.008,0.0)
		for i in 5:
			var a:=TAU*i/5.
			var off:=Vector3(cos(a),sin(a),0)
			w._tri(bud,bud+off*.067+Vector3(-off.y,off.x,0)*.019,bud+off*.043-Vector3(-off.y,off.x,0)*.021,IVORY.darkened(.07*(i%2)))
		w._tri(bud+Vector3(.014,.013,.001),bud+Vector3(-.019,.006,.001),bud+Vector3(.002,-.016,.001),GOLD)
	# Counter hardware carries the pictogram into three dimensions, on the
	# far edge behind the ledger and well outside the face-height approach.
	var at:=Vector3(-2.54,.995,5.35)
	w.skin=w.SurfaceSkin.TIN
	w._frustum(at,at+Vector3.UP*.073,.158,.093,INK,12)
	w._frustum(at+Vector3.UP*.065,at+Vector3.UP*.51,.029,.021,BRASS,9)
	w._beam(at+Vector3(-.221,.43,0),at+Vector3(.211,.48,0),.019,BRASS)
	w._frustum(at+Vector3.UP*.475,at+Vector3.UP*.53,.047,.025,GOLD,8)
	for x:float in [-1.,1.]:
		var rim:=at+Vector3(x*.212,.21+.045*x,.013)
		w._frustum(rim-Vector3.UP*.028,rim,.14,.183,BRASS.darkened(.139),15)
		w._frustum(rim,rim+Vector3.UP*.014,.183,.176,GOLD,15)
		for i in 3:
			var a:=TAU*i/3.
			w._beam(rim+Vector3(cos(a)*.16,0,sin(a)*.16),at+Vector3(x*.21,.423+.024*x,0),.006,IVORY.darkened(.24))

static func _rest_shelter(w) -> void:
	var p:=SEAT
	var collisions:=StaticBody3D.new()
	collisions.name="LandingRestSeat"
	w.add_child(collisions)
	var shape:=CollisionShape3D.new()
	var stool:=BoxShape3D.new()
	stool.size=Vector3(.66,.58,1.78)
	shape.shape=stool
	collisions.add_child(shape);shape.position=p+Vector3(.14,.28,0)
	# A slim cantilever roof leaves the west (road) side open for access.
	w.skin=w.SurfaceSkin.PLASTER
	w._box(p+Vector3(.137,.071,.0),Vector3(1.40,.142,2.24),Color("#626759"))
	w._box(p+Vector3(.137,.148,0),Vector3(1.39,.050,2.17),Color("#8f8f73"))
	w.skin=w.SurfaceSkin.TEAK
	for z:float in [-1.05,1.05]:
		var post:=p+Vector3(.71,0,z)
		w._box(post+Vector3.UP*1.295,Vector3(.126,2.590,.139),WOOD.darkened(.22))
		w._box(post+Vector3.UP*.215,Vector3(.18,.23,.187),WOOD)
		# The shaded wet foot feathers into the drier planks.
		for j in 3:
			var height:=.145+.039*j
			w._box(post+Vector3(-.064,height,-.032+.033*j),Vector3(.006,.081+.014*sin(j),.024),Color("#4f584a"))
			w._box(post+Vector3(.036+.024*j,height,.0695),Vector3(.016+.009*j,.051+.021*cos(j),.006),Color("#625846"))
		w._beam(post+Vector3.UP*2.052,post+Vector3(-.79,2.378,0),.041,WOOD)
		w._beam(post+Vector3.UP*2.52,post+Vector3(-1.57,2.377,0),.054,TEAK.darkened(.09))
	var r:=p+Vector3(-.88,2.38,0)
	w._beam(r+Vector3.BACK*-1.29,r+Vector3.BACK*1.29,.071,WOOD)
	w._beam(r+Vector3(.84,.39,-1.29),r+Vector3(.84,.39,1.29),.058,TEAK)
	# Faded rain eave: standing seams and a cut drip edge, not an illuminated sign panel.
	w.skin=w.SurfaceSkin.TIN
	for i in 25:
		var z:float=-1.31+.105*i
		var t:=Color("#60726e").lightened(.12*sin(i*3.56))
		var a:=r+Vector3(-.023,0,z);var b:=r+Vector3(.85,.39,z)
		var c:=r+Vector3(1.66,.19,z)
		for segment:Array in [[a,b],[b,c]]:
			var m:Vector3=segment[0];var n:Vector3=segment[1]
			w._quad(m,n,n+Vector3(0,.041,.042),m+Vector3(0,.041,.042),t.lightened(.11))
			w._quad(m+Vector3(0,.041,.042),n+Vector3(0,.041,.042),n+Vector3(0,0,.105),m+Vector3(0,0,.105),t)
	w._beam(r+Vector3(-.04,-.035,-1.33),r+Vector3(-.04,-.035,1.36),.049,INK)
	var e:=r+Vector3(-.04,-.04,1.29)
	w._beam(e,e+Vector3(.31,-.093,.025),.047,INK)
	w._beam(e+Vector3(.31,-.093,.025),e+Vector3(1.35,-.36,-.06),.04,INK)
	w._beam(e+Vector3(1.35,-.36,-.06),e+Vector3(1.35,-1.91,-.065),.039,INK)
	w.skin=w.SurfaceSkin.TEAK
	# Bench and back slats. The mat has a warm repeating hand-woven motif;
	# a roll of bedding and kettle establish rest and refill before reading.
	for z:float in [-.75,.75]:
		for x:float in [-.16,.42]:
			w._box(p+Vector3(x,.333,z),Vector3(.115,.38,.13),WOOD.darkened(.17))
	for i in 4:
		w._box(p+Vector3(-.20+.193*i,.504,0),Vector3(.187,.090,1.84),TEAK.darkened(.13+.07*sin(i*2.6)))
	w._box(p+Vector3(.49,.73,0),Vector3(.082,.29,1.81),WOOD)
	for i in 12:
		w._box(p+Vector3(.502,.768,(i-5.5)*.144),Vector3(.092,.239,.101),TEAK.darkened(.13*(i%3)))
	var mat:=p+Vector3(0,.563,-.18)
	w._box(mat,Vector3(.58,.032,1.04),Color("#b19155"))
	for i in 17:
		var z:float=(i-8)*.059
		w._box(mat+Vector3(0,.0162,z),Vector3(.577,.004,.013),TEAK.darkened(.23))
		for j in 5:
			if posmod(i+j*2,7)>2:continue
			w._box(mat+Vector3((j-2)*.107,.019,z+.019),Vector3(.071,.006,.019),CLOTH)
	for i in 12:
		var z:float=(i-5.5)*.080
		w._beam(mat+Vector3(-.289,.009,z),mat+Vector3(-.36,-.018+.01*sin(i),z+.016),.008,BRASS.darkened(.26))
	var roll:=p+Vector3(.16,.621,-.644)
	w._frustum(roll+Vector3.LEFT*.261,roll+Vector3.RIGHT*.251,.086,.086,CLOTH,13)
	w._frustum(roll+Vector3.LEFT*.266,roll+Vector3.LEFT*.262,.069,.069,IVORY.darkened(.31),11)
	for x:float in [-.162,.157]:
		w._frustum(roll+Vector3.RIGHT*x,roll+Vector3.RIGHT*(x+.025),.092,.092,BRASS.darkened(.15),11)
	var kettle:=p+Vector3(.10,.634,.695)
	w.skin=w.SurfaceSkin.TIN
	w._frustum(kettle-Vector3.UP*.082,kettle+Vector3.UP*.142,.103,.089,Color("#b36c50"),13)
	w._frustum(kettle+Vector3.UP*.126,kettle+Vector3.UP*.161,.098,.075,INK,11)
	w._beam(kettle+Vector3(-.081,.024,.052),kettle+Vector3(-.171,.128,.081),.026,Color("#b36c50"))
	w._beam(kettle+Vector3(.088,.053,0),kettle+Vector3(.121,.178,0),.020,INK)
	w._beam(kettle+Vector3(.121,.178,0),kettle+Vector3(.072,.219,0),.020,INK)
	w._beam(kettle+Vector3(.072,.219,0),kettle+Vector3(.02,.205,0),.02,INK)

	var c:=REST_SIGN
	_plaque(w,c,Vector2(.76,.405),Color("#43685c"),IVORY.darkened(.18))
	for x:float in [-.30,.30]:
		_bracket(w,c+Vector3(x,.211,.022),c+Vector3(x,.578,-.139))
	var o:=c+Vector3(0,0,.069)
	_stroke(w,o,[Vector2(-.24,.023),Vector2(0,.151),Vector2(.24,.023)],.015,IVORY)
	_stroke(w,o,[Vector2(-.209,.010),Vector2(-.209,-.121),Vector2(.207,-.121),Vector2(.207,.010)],.013,IVORY)
	_stroke(w,o,[Vector2(-.154,-.071),Vector2(.161,-.071),Vector2(.161,-.018)],.012,GOLD)
	_stroke(w,o,[Vector2(-.145,-.033),Vector2(-.109,-.026),Vector2(-.087,-.061)],.019,GOLD)
	w._hanging_paper(r+Vector3(.314,-.337,.67),Color("#ffd58b"),.63)
	_weave_basket(w,p+Vector3(.10,.18,-.58))

static func _weave_basket(w,b:Vector3) -> void:
	# The curved profile, near-diagonal stakes and alternating warp imply
	# a real woven rain-cloth basket, rather than a noise-print cylinder.
	var straw:=Color("#967653")
	w.skin=w.SurfaceSkin.TEAK
	w._frustum(b,b+Vector3.UP*.24,.126,.174,straw.darkened(.11),12)
	for i in 14:
		var a:=TAU*i/14.
		var c:=a+.19
		var u:=Vector3(cos(a),0,sin(a))
		var v:=Vector3(cos(c),0,sin(c))
		w._beam(b+u*.13,b+v*.174+Vector3.UP*.242,.010,straw.lightened(.13-.059*float(i%3)))
	for j in 5:
		var y:=.035+.042*j
		var r:=lerpf(.125,.174,y/.24)
		w._frustum(b+Vector3.UP*y,b+Vector3.UP*(y+.014),r+.008,r+.010,straw.darkened(.23-.033*float(j%3)),12)
	w._frustum(b+Vector3.UP*.230,b+Vector3.UP*.251,.18,.178,straw.lightened(.19),13)
	w._frustum(b+Vector3.UP*.251,b+Vector3.UP*.255,.147,.147,INK.darkened(.18),12)
