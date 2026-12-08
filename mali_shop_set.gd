extends RefCounted
## Original dock-side work set. All visible props are baked into the existing
## painted village batch; anchor nodes serve real collision/light and tests.
const POST:=Vector3(-4.456,1.086,4.694)
const LAMP:=Vector3(-4.544,2.106,5.252)
const STOCK:=Vector3(-4.887,0,4.001)
const TEAK:=Color("#76533c")
const SEA:=Color("#52655a")
const DAMP:=Color("#4b5247")
const STRAW:=Color("#a68959")
const TIN:=Color("#455854")
const BRASS:=Color("#a78b57")
const CALCITE:=Color("#b6ad8d")
const PAPER:=Color("#c9c0a2")

static func build(w)->void:
	var home:=Node3D.new();home.name="MaliWetRecords";w.add_child(home)
	var plate:=Marker3D.new();plate.name="HighWaterPlate";plate.position=POST;home.add_child(plate)
	var lamp:=Marker3D.new();lamp.name="RecordsLamp";lamp.position=LAMP;home.add_child(lamp)
	_stock(w,home)
	_waterline(w)
	_lamp(w)
	_threshold(w)

static func _ink(w,at:Vector3,strokes:PackedVector2Array,thickness:float,color:Color)->void:
	for i in range(strokes.size()-1):
		var p:=strokes[i];var q:=strokes[i+1];var n:=(q-p).orthogonal().normalized()*thickness
		var a:=at+Vector3(p.x,p.y,0);var b:=at+Vector3(q.x,q.y,0);var k:=Vector3(n.x,n.y,0)
		w._quad(a-k,b-k,b+k,a+k,color)

static func _waterline(w)->void:
	# Mineral tide left on real timbers: chalk line, capillary halo and a
	# darker protection coating below. Not an inspectable quest prompt.
	w.skin=w.SurfaceSkin.TEAK
	for x:float in [-4.457,-2.345]:
		var post:=Vector3(x,POST.y,4.686)
		for s:float in [-1.,1.]:
			for j in range(8):
				var y:float=.026+j*.121
				var shade:=DAMP.lerp(TEAK,.18+j*.031)
				w._box(Vector3(x+s*.039,y,4.643),Vector3(.008,.102,.082),shade)
		for j in range(7):
			var p:=post+Vector3(-.048+.014*j,-.006+.007*sin(j*2.36),.007)
			w._box(p,Vector3(.020,.008+.004*cos(j*3.0),.005),CALCITE.darkened(.10+.055*(j%4)))
		# Lower tide appears across the posts and the counter's front stiles.
		w._box(Vector3(x,.789,4.695),Vector3(.076,.009,.006),CALCITE.darkened(.26))
	# Stain at the receding level. The highest marked flood sits above the
	# countertop at 1.086m, where the family kept a small dated benchmark.
	for x:float in [-4.396,-3.744,-3.062,-2.397]:
		for j in range(5):
			var c:=Vector3(x-.039+.019*j,.789+.004*sin(j*2.66+x),5.995)
			w._box(c,Vector3(.018,.009+.003*sin(j+x),.006),CALCITE.darkened(.16+.11*(j%2)))
	w.skin=w.SurfaceSkin.TIN
	var board:=POST+Vector3(-.038,.050,.026)
	w._box(board,Vector3(.232,.103,.031),BRASS.darkened(.23))
	w._box(board+Vector3.BACK*.018,Vector3(.202,.076,.012),SEA.darkened(.31))
	for x:float in [-.095,.096]:
		var nail:=board+Vector3(x,.035,.022)
		w._frustum(nail,nail+Vector3.BACK*.004,.009,.007,BRASS,7)
	# Hand-painted B.E. 2547 (2004); no clue answer or floating Label3D.
	var p:=board+Vector3(-.083,-.012,.026)
	var digits:Array[PackedVector2Array]=[
		PackedVector2Array([Vector2(.003,.026),Vector2(.008,.034),Vector2(.016,.034),Vector2(.023,.025),Vector2(.017,.017),Vector2(.008,.021),Vector2(.007,.008),Vector2(.016,.002),Vector2(.032,.007),Vector2(.037,.023),Vector2(.034,.036)]),
		PackedVector2Array([Vector2(.006,.008),Vector2(.006,.028),Vector2(.014,.035),Vector2(.021,.028),Vector2(.017,.019),Vector2(.010,.022),Vector2(.012,.014),Vector2(.026,.012),Vector2(.027,.030),Vector2(.035,.039),Vector2(.039,.028),Vector2(.036,.007)]),
		PackedVector2Array([Vector2(.007,.003),Vector2(.005,.025),Vector2(.013,.033),Vector2(.020,.027),Vector2(.017,.019),Vector2(.011,.020),Vector2(.017,.012),Vector2(.033,.018),Vector2(.035,.035),Vector2(.038,.004)]),
		PackedVector2Array([Vector2(.005,.025),Vector2(.006,.034),Vector2(.015,.034),Vector2(.019,.025),Vector2(.013,.019),Vector2(.007,.023),Vector2(.009,.007),Vector2(.020,.005),Vector2(.026,.019),Vector2(.029,.034),Vector2(.036,.029),Vector2(.040,.037)])
	]
	for i in digits.size():
		_ink(w,p+Vector3.RIGHT*.044*i,digits[i],.00235,PAPER.darkened(.076*(i%2)))

static func _stock(w,home:Node3D)->void:
	w.skin=w.SurfaceSkin.TEAK
	var p:=STOCK
	# One dry storage cabinet beside the post, legs still discolored by
	# the flood. The covered slip rail and its blank edges face the shop.
	for x:float in [-.423,.393]:
		for z:float in [-.208,.212]:
			var foot:=p+Vector3(x,0,z)
			w._box(foot+Vector3.UP*.498,Vector3(.085,.992,.090),TEAK.darkened(.08))
			w._box(foot+Vector3.UP*.137,Vector3(.115,.210,.108),DAMP)
			w._box(foot+Vector3.UP*.238,Vector3(.102,.029,.100),CALCITE.darkened(.29))
			w._beam(foot+Vector3.UP*.485,foot+Vector3(0,.654,-2*z),.025,TEAK.darkened(.04))
	for j in range(10):
		var x:=float(j-5)*.082+.048
		var p0:=p+Vector3(x,.605,-.212)
		w._box(p0,Vector3(.079,.646,.056),TEAK.lightened(.07*sin(j*2.31)))
		for k in range(3):
			var offset:=sin(j*1.9+k*2.0)*.026
			w._box(p0+Vector3(offset,-.273+k*.096,.028),Vector3(.017,.087+.037*sin(j+k),.004),DAMP.darkened(.03*k))
	for j in range(5):
		var z:=float(j-2)*.092
		w._box(p+Vector3(-.014,.892,z),Vector3(.958,.058,.087),TEAK.lightened(.065*cos(j*2.0)))
		w._box(p+Vector3(-.013,.275,z),Vector3(.915,.067,.087),TEAK.darkened(.08+.043*(j%2)))
	w._box(p+Vector3(-.013,.875,.248),Vector3(.962,.054,.037),TEAK.darkened(.19))
	w._box(p+Vector3(-.013,.358,.212),Vector3(.801,.138,.068),SEA)
	for x:float in [-.328,.322]:
		w._box(p+Vector3(x,.655,-.177),Vector3(.103,.485,.047),TEAK.lightened(.13))
		w._box(p+Vector3(x,.569,.248),Vector3(.096,.094,.039),SEA.darkened(.35))
	# Wet goods live low; carbon copies dry under a drip cap. The slips
	# are blank backs, not fake interactables, lore texts or duplicates.
	_basket(w,p+Vector3(.126,.918,.008))
	_dispatch_rail(w,p+Vector3(-.175,1.306,-.169))
	var body:=StaticBody3D.new();body.name="StormStock";home.add_child(body);body.position=p
	var shape:=CollisionShape3D.new();var solid:=BoxShape3D.new();solid.size=Vector3(.96,.896,.508)
	shape.shape=solid;body.add_child(shape);shape.position=Vector3(-.014,.450,.0)

static func _basket(w,p:Vector3)->void:
	var fiber:=STRAW.darkened(.22)
	w.skin=w.SurfaceSkin.TEAK
	_ring(w,p,p+Vector3.UP*.246,.152,.205,fiber)
	for i in range(18):
		var a:=TAU*i/18.; var dx:=Vector3(cos(a),0,sin(a))
		var d1:=dx.rotated(Vector3.UP,.075)
		var mid:=(dx+d1).normalized()
		w._beam(p+dx*.151,p+d1*.207+Vector3.UP*.247,.006,STRAW.lightened(.077*cos(i*2.13)))
		w._beam(p+dx*.157+Vector3.UP*.033,p+mid*.183+Vector3.UP*.157,.004,TEAK.lightened(.19))
	for j in range(6):
		var y:=.043+.035*j;var r:=lerpf(.152,.206,y/.248)
		_ring(w,p+Vector3.UP*y,p+Vector3.UP*(y+.010),r+.004,r+.004,STRAW.darkened(.111+.045*(j%3)))
	_ring(w,p+Vector3.UP*.229,p+Vector3.UP*.257,.211,.207,STRAW.lightened(.16))
	_ring(w,p+Vector3.UP*.257,p+Vector3.UP*.254,.207,.193,STRAW.lightened(.16))
	# Dark lining has a broken raised lip sewn on rope, not a solid lid:
	# only a black basin with an inner fold is visible when the basket is empty.
	var c:=p+Vector3.UP*.164
	for j in range(14):
		var a:=TAU*j/14.;var b:=TAU*(j+1)/14.
		var d:=Vector3(cos(a),0,sin(a));var e:=Vector3(cos(b),0,sin(b))
		var h:=Vector3.UP*(.076+.013*sin(j*2.24));var k:=Vector3.UP*(.076+.013*sin((j+1)*2.24))
		var ink:=SEA.darkened(.36+.08*cos(j*2.2))
		w._tri(c,c+d*.144,c+e*.144,ink.darkened(.25))
		w._quad(c+d*.144,c+e*.144,c+e*.199+k,c+d*.199+h,ink)
		w._beam(c+d*.196+h,c+e*.196+k,.005,SEA.darkened(.27))
	for signf:float in [-1.,1.]:
		w._beam(p+Vector3(signf*.175,.190,-.047),p+Vector3(signf*.219,.236,-.034),.015,STRAW)
		w._beam(p+Vector3(signf*.219,.236,-.034),p+Vector3(signf*.218,.237,.044),.014,STRAW)
		w._beam(p+Vector3(signf*.218,.237,.044),p+Vector3(signf*.175,.191,.061),.015,STRAW.darkened(.18))

static func _ring(w,base:Vector3,top:Vector3,r0:float,r1:float,c:Color)->void:
	# Open round meshes keep the woven sides and the actual lined cavity.
	for i in range(14):
		var a:=TAU*i/14.;var b:=TAU*(i+1)/14.
		var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
		w._quad(base+u*r0,base+v*r0,top+v*r1,top+u*r1,c.lightened(.035*sin(i*2.1)))

static func _dispatch_rail(w,p:Vector3)->void:
	w.skin=w.SurfaceSkin.TEAK
	for x:float in [-.266,.226]:
		w._box(p+Vector3(x,.001,-.045),Vector3(.057,.689,.064),TEAK.darkened(.12))
		w._beam(p+Vector3(x,.324,-.065),p+Vector3(x,.235,.188),.021,TEAK)
	w._box(p+Vector3(-.023,.084,-.065),Vector3(.558,.379,.059),SEA.darkened(.19))
	w._box(p+Vector3(-.024,-.131,.025),Vector3(.551,.052,.210),TEAK)
	for i in range(4):
		var c:=p+Vector3(-.210+.117*i,-.020+.016*sin(i*2.1),.079)
		var hi:=.103-.011*(i%3)
		var a:=c+Vector3(-.044,-.086,.003);var b:=c+Vector3(.046,-.087,.010)
		var d:=c+Vector3(-.041,hi,-.014);var e:=c+Vector3(.048,hi+.007,-.008)
		var tint:=PAPER.darkened(.09+.06*(i%3))
		w._quad(a,b,e,d,tint)
		w._quad(a,a+Vector3(.023,.019,.002),b+Vector3(-.035,.014,-.007),b,tint.darkened(.21))
		w._box(c+Vector3(0,.097,.013),Vector3(.029,.036,.020),BRASS.darkened(.25))
	w._beam(p+Vector3(-.311,.051,.108),p+Vector3(.279,.051,.108),.016,TEAK.lightened(.21))
	w.skin=w.SurfaceSkin.TIN
	for i in range(8):
		var q:=p+Vector3(-.329+.081*i,.337,-.130)
		var front:=q+Vector3(0,-.078,.374)
		var ridge:=Vector3(.032,.019,0)
		var off:=Vector3.RIGHT*.082
		var c:=TIN.lightened(.07*sin(i*2.3))
		w._quad(q,front,front+ridge,q+ridge,c.lightened(.08))
		w._quad(q+ridge,front+ridge,front+off,q+off,c)
	w._beam(p+Vector3(-.342,.247,.254),p+Vector3(.333,.247,.254),.025,TIN)

static func _lamp(w)->void:
	var p:=LAMP
	w.skin=w.SurfaceSkin.TIN
	var hinge:=Vector3(-4.455,2.346,4.756)
	w._box(hinge,Vector3(.098,.142,.044),TIN)
	w._beam(hinge,Vector3(p.x,2.408,p.z),.024,TIN)
	w._beam(Vector3(p.x,2.408,p.z),p+Vector3.UP*.174,.018,TIN)
	w._frustum(p+Vector3.UP*.081,p+Vector3.UP*.163,.189,.076,SEA.darkened(.21),14)
	w._frustum(p+Vector3.UP*.069,p+Vector3.UP*.089,.196,.186,BRASS.darkened(.13),14)
	w._frustum(p-Vector3.UP*.028,p+Vector3.UP*.073,.045,.065,Color("#ffe0a0"),12,true)
	for i in range(4):
		var n:=Vector3(cos(i*TAU/4.),0,sin(i*TAU/4.))
		w._beam(p+n*.120+Vector3.UP*.067,p+n*.069-Vector3.UP*.051,.009,TIN)
		w._beam(p+n*.069-Vector3.UP*.051,p+n.rotated(Vector3.UP,PI*.5)*.069-Vector3.UP*.051,.008,TIN.darkened(.16))

static func _threshold(w)->void:
	# Repaired low landing sits flush in the real player lane, avoiding
	# another step collider or decorative objects in front of the counter.
	w.skin=w.SurfaceSkin.PLASTER
	var a:=Vector2(-5.082,6.68);var b:=Vector2(-2.331,6.709)
	w._path(a-Vector2(0,.201),b-Vector2(0,.201),.771,Color("#5e6457"),.044)
	for i in range(11):
		var p:=a.lerp(b,(i+.5)/11.)
		var hz:=.346+.033*sin(i*2.22)
		var tone:=Color("#756c58").darkened(.05+.043*cos(i*2.19))
		var jitter:=.027*sin(i*3.14)
		var x0:=p.x-.119; var x1:=p.x+.121
		var z0:=p.y-.43; var z1:=p.y+hz+jitter
		var q:=Vector3(x0,.054,z0);var r:=Vector3(x1,.055,z0+.014)
		var s:=Vector3(x1-.008,.055,z1-.018);var t:=Vector3(x0+.010,.054,z1+.007)
		w._quad(q,t,s,r,tone)
		w._quad(t,t-Vector3.UP*.022,s-Vector3.UP*.021,s,tone.darkened(.26))
	w._path(a+Vector2(.033,.338),b+Vector2(-.012,.364),.041,Color("#7f816b"),.055)
