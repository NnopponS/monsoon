extends RefCounted
## A single buried line for the village public-address loudspeakers.
## Coherent road engineering, not scatter. Service lids stay sealed and flush,
## and verge mounds never replace the grade of the actual walking corridor.
const RUN:=[Vector2(77.6,65.9),Vector2(82.8,71.1),Vector2(86.7,75.9),Vector2(88.95,81.30),Vector2(92.1,85.70),Vector2(96.8,90.5),Vector2(101.1,94.3),Vector2(107.44,94.52)]
const CAST:=Color("#7c8479")
const CHALK:=Color("#b1ac92")
const SILT:=Color("#4b584d")
const IRON:=Color("#465a55")
const DEPOSITS:=[Vector2(1.00,.00),Vector2(.81,.67),Vector2(.13,.91),Vector2(-.73,.77),Vector2(-1.00,.03),Vector2(-.82,-.65),Vector2(-.10,-1.00),Vector2(.66,-.73)]
static func flat(p:Vector2,h:float)->Vector3:return Vector3(p.x,h,p.y)
static func build(w)->void:
	var prior:int=w.skin
	# The line is buried. Floods exposed disturbed silt only around the three
	# inspection pits. Leave the ground between them completely untouched.
	for j in [1,4,6]:
		var p:Vector2=RUN[j];var d:Vector2=RUN[j-1].direction_to(RUN[j+1]);var e:=d.orthogonal()
		var yaw:=atan2(d.x,d.y)
		w.skin=w.SurfaceSkin.TURF
		for i in DEPOSITS.size():
			var n:Vector2=DEPOSITS[i]
			var m:Vector2=DEPOSITS[(i+1)%DEPOSITS.size()]
			var a:=p+e*n.x*(.93+.07*sin(i+j))+d*n.y*(1.31+.15*cos(i-j))
			var b:=p+e*m.x*(.93+.07*sin((i+1)%DEPOSITS.size()+j))+d*m.y*(1.31+.15*cos((i+1)%DEPOSITS.size()-j))
			w._tri(flat(p,.024),flat(b,.002),flat(a,.002),SILT.lerp(w.SOIL,.30+.10*cos(i*.9+j)))
		# A low dark cast seat surrounds two separate weathered covers. Each
		# half has a wide transverse joint and two rectangular lifting pockets.
		w.skin=w.SurfaceSkin.PLASTER
		w._box(flat(p,.033),Vector3(.97,.06,1.42),CAST.darkened(.37),yaw)
		for s:float in [-.335,.335]:
			w._box(flat(p+d*s,.068),Vector3(.89,.029,.62),CAST.darkened(.02 if s>0 else .10),yaw)
			for k:float in [-.25,.25]:
				w._box(flat(p+d*(s+.015)+e*k,.084),Vector3(.044,.005,.105),IRON.darkened(.32),yaw)
	# The old survey marker belongs to the first box, outside the travel
	# corridor. Its whitewashed cap catches lantern light, not emission.
	var axis:Vector2=RUN[0].direction_to(RUN[2])
	var post:Vector3=flat(RUN[1]+axis.orthogonal()*.97,0)
	w.skin=w.SurfaceSkin.PLASTER
	w._box(post+Vector3.UP*.36,Vector3(.21,.72,.21),CHALK.darkened(.16))
	w._box(post+Vector3.UP*.61,Vector3(.218,.15,.218),Color("#984f3c"))
	w._frustum(post+Vector3.UP*.72,post+Vector3.UP*.78,.15,.106,CHALK,4)
	w._collider(post+Vector3.UP*.38,Vector3(.23,.76,.23))
	# A run is only legible if it has a terminus: a steel service riser emerges
	# from the soil and turns in towards the tower footing.
	var foot:=flat(RUN.back(),0)+Vector3(-.82,0,-.14)
	w.skin=w.SurfaceSkin.TIN
	w._frustum(foot+Vector3.UP*.06,foot+Vector3.UP*1.20,.074,.074,IRON,9)
	for h:float in [.22,.87]:w._frustum(foot+Vector3.UP*h,foot+Vector3.UP*(h+.047),.087,.087,CAST,9)
	# Galvanized bend and old service head enter the structure from outside
	# the existing concrete block, not through its centre.
	w._frustum(foot+Vector3.UP*1.2,foot+Vector3(.20,1.34,0),.074,.074,IRON,9)
	w._frustum(foot+Vector3(.20,1.34,0),foot+Vector3(.54,1.34,0),.074,.074,IRON,9)
	w.skin=prior
