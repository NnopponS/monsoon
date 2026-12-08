extends RefCounted
## Authored edges built into the existing PaintedVillage batch. These are physical
## barriers in two specific locations, not a new restriction across the map.
## X/Z sketches have continuous wall collision; axial route/crossings stay open.
const VILLAGE_BANK := [
	Vector2(6.05,12.15),Vector2(5.88,10.52),Vector2(6.22,6.49),
	Vector2(6.67,3.27),Vector2(8.32,1.95),Vector2(14.24,1.36),
	Vector2(17.91,2.65),Vector2(17.77,11.44),Vector2(15.82,13.37),
	Vector2(10.36,13.83),Vector2(6.05,12.15)
]
const WEST_COURTYARD := [Vector2(-8.35,11.85),Vector2(-8.23,9.38),Vector2(-6.93,8.49),Vector2(-5.34,8.79)]
# Ends return beyond the core play lanes. The north/east entrance lies on
# (−78,64)→(−95,80), and the west gallery path remains outside these sections.
const PUMP_EAST := [Vector2(-85.1,74.1),Vector2(-84.64,81.2),Vector2(-85.57,88.4),Vector2(-87.25,91.65)]
const PUMP_SOUTH := [Vector2(-87.25,91.65),Vector2(-95.5,93.2),Vector2(-102.45,93.2),Vector2(-105.4,91.9)]
const PUMP_COVER := [Vector3(-104.1,0,74.75), Vector3(-87.1,0,85.87)]
const SPOOL := Vector3(-101.72,0,73.28)
const SERVICE_ISLAND := Vector3(-96.2,0,89.18)
const SHADE_COVER := Vector3(-91.48,0,85.08)
const WALL_STONE := Color("#747565")
const WALL_MOSS := Color("#596450")
const SLUICE_IRON := Color("#526c66")
const OXIDE := Color("#a56746")
const RAIL := Color("#b39a69")
const WOOD := Color("#806148")
const DARK := Color("#414b43")

static func street(w) -> void:
	# A storm garden between the old lane and the house, not a wall placed in a
	# road. Its water is above the underlying game ground, visibly held by the
	# existing path's grade and a stone-lined, bamboo-topped parapet.
	var group:=_barrier(w,"LandingBankBarriers")
	_edge(w,group,VILLAGE_BANK,false)
	_edge(w,group,WEST_COURTYARD,false,true)
	w.skin=w.SurfaceSkin.PLASTER
	var lip:=[Vector2(6.21,11.89),Vector2(6.16,10.51),Vector2(6.56,6.49),
		Vector2(6.95,3.48),Vector2(8.44,2.24),Vector2(14.19,1.65),
		Vector2(17.62,2.89),Vector2(17.48,11.29),Vector2(15.73,13.09),Vector2(10.38,13.55)]
	var c:=Vector3(11.24,.074,7.3)
	for i in lip.size():
		var p:Vector2=lip[i];var q:Vector2=lip[(i+1)%lip.size()]
		w._tri(c,Vector3(p.x,.074,p.y),Vector3(q.x,.074,q.y),Color("#335953").lightened(.021*sin(i*2.34)))
	w.skin=w.SurfaceSkin.PLASTER
	for k in 16:
		var x:=7.8+float(k%5)*1.81+.27*sin(k*5.31)
		var z:=4.34+float(k/5)*1.87+.73*cos(k*7.7)
		w._flat(x,z,.53+.31*sin(k*2.1),.055,Color("#527e75").lightened(.046*sin(k*1.7)),.078)
	for p: Vector3 in [Vector3(7.3,0,5.6),Vector3(7.42,0,9.32),Vector3(9.72,0,12.58),
			Vector3(14.52,0,11.38),Vector3(15.14,0,3.09),Vector3(17.18,0,7.12)]:
		w._reed_fan(p,.68+.31*absf(sin(p.z)))
		w._reed_fan(p+Vector3(.18,0,.36),.42)
		for i in 3: _rush_seed(w,p+Vector3(-.18+i*.14,.08,-.12-i*.10),.67+.19*i)
	w._orchard_tree(Vector3(15.44,0,10.40),5.2,3.29)
	w._banana(Vector3(15.95,0,4.10),2.46,1.38)
	w._banana(Vector3(17.08,0,5.34),2.10,2.28)
	# The west wash corner keeps the clear approach to both Mali and the ticket
	# door. Capped earthen jars, planks, and a wicker eel trap share one story.
	w._water_jar(Vector3(-7.57,0,8.98),.86)
	w._water_jar(Vector3(-7.57,0,10.21),.61)
	w._ferry_crate(Vector3(-7.18,0,10.90),.78,-.22)
	_eel_trap(w,Vector3(-7.0,.24,9.56))
	w._reed_fan(Vector3(-7.94,0,11.21),.68)
	w._reed_fan(Vector3(-7.98,0,9.91),.47)
	w._lane_planter(Vector3(4.61,0,10.19),.64)

static func pump(w) -> void:
	var group:=_barrier(w,"PumpYardFloodwalls")
	_edge(w,group,PUMP_EAST,true)
	_edge(w,group,PUMP_SOUTH,true)
	w.skin=w.SurfaceSkin.ASPHALT
	# A single slab wraps the pump manifold before narrowing to the old road.
	# Channel belts, inset grates and paint are flush; there are no curb snags.
	var corners: Array[Vector2]=[Vector2(-103.6,70.36),Vector2(-96.0,72.8),
		Vector2(-90.18,74.27),Vector2(-89.66,86.5),Vector2(-96.48,90.1),
		Vector2(-103.7,88.49),Vector2(-106.44,81.48),Vector2(-106,72.8)]
	for i in corners.size():
		var p:=corners[i];var q:=corners[(i+1)%corners.size()]
		w._tri(Vector3(-97.5,.07,81.2),Vector3(p.x,.07,p.y),Vector3(q.x,.07,q.y),Color("#6e7065").darkened(.03+.045*sin(i*2.635)))
	for x:float in [-102.8,-98.62,-94.55]:
		w._path(Vector2(x,74.15),Vector2(x-.09,87.26),.036,Color("#46514d"),.076)
	for z:float in [76.57,80.90,85.47]:
		w._path(Vector2(-104.14,z),Vector2(-90.85,z+.18),.037,Color("#4e5950"),.077)
	_grate(w,Vector2(-102.25,73.46),0.38)
	_grate(w,Vector2(-90.86,83.64),PI/2.0)
	_grate(w,Vector2(-90.78,86.22),PI/2.0)
	_trench(w)
	# Low machinery cover sits outside all six straight pursuit lines. Both
	# blocks have matching bodies; no wire or fringe hides a hard collider.
	_manifold(w,group,PUMP_COVER[0],false)
	_manifold(w,group,PUMP_COVER[1],true)
	_spool_caddy(w,group)
	_intake_island(w,group)
	_service_shade(w,group)
	# A single downspout feeds planted banks. Taller silhouettes are behind,
	# never in the dodge strip or in the view of the objectives.
	for p: Vector3 in [Vector3(-84.16,0.0,77.8),Vector3(-84.36,0.0,84.9),Vector3(-85.74,0.0,90.1),
			Vector3(-93.4,0.0,94.0),Vector3(-97.7,0.0,94.2),Vector3(-101.2,0.0,94.3),Vector3(-104.7,0.0,93.8)]:
		w._reed_fan(p,1.1+.31*absf(sin(p.z*.8)))
		w._reed_fan(p+Vector3(.39,0,-.48),.67)
		var d:=Vector2(p.x,p.z)
		w._relief_drain(PackedVector2Array([d-Vector2(.32,1.0),d+Vector2(.42,.31),d+Vector2(.55,1.88)]))
		w.skin=w.SurfaceSkin.LEAF
		for i in 3: _rush_seed(w,p+Vector3(-.14+i*.22,.01,i*.13),.68+.19*i)
	w._orchard_tree(Vector3(-83.2,0.,87.64),5.4,2.9)
	w._orchard_tree(Vector3(-97.68,0,102.79),6.3,1.2)
	w._banana(Vector3(-88.15,0,94.9),3.3,1.54)
	w._banana(Vector3(-91.63,0,95.10),2.9,2.36)
	w._banana(Vector3(-95.07,0,95.66),2.3,1.39)

static func _barrier(w,title:String) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=title
	w.add_child(body)
	return body

static func _block(body:StaticBody3D,p:Vector3,dim:Vector3,yaw:=0.0) -> void:
	var collider:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=dim
	collider.shape=box
	body.add_child(collider)
	collider.position=p
	collider.rotation.y=yaw

static func _edge(w,b:StaticBody3D,points:Array,steel:bool,short:=false) -> void:
	var wall_h:=.57 if steel else (.44 if short else .53)
	var total:=1.19 if steel else (1.02 if short else 1.17)
	for i in range(points.size()-1):
		var s:Vector2=points[i]
		var e:Vector2=points[i+1]
		var long:=s.distance_to(e)
		var delta:=(e-s)/long
		var yaw:=atan2(delta.x,delta.y)
		var center:=Vector3((s.x+e.x)*.5,0,(s.y+e.y)*.5)
		var p:=Vector3(s.x,0,s.y)
		var q:=Vector3(e.x,0,e.y)
		w.skin=w.SurfaceSkin.PLASTER
		# Separate courses give actual relief, foundation moss and a dressed cap.
		w._box(center+Vector3.UP*wall_h*.47,Vector3(.37,wall_h*.94,long+.065),WALL_MOSS,yaw)
		for row in 2:
			var cols:=mini(9,ceili(long/(1.02 if steel else .69)))
			for col in cols:
				var l:=col/float(cols)
				var r:=(col+1)/float(cols)
				var a:=p.lerp(q,l)
				var t:=p.lerp(q,r)
				var m:=(a+t)*.5
				var mottling:=.078*sin(i*4.3+col*3.8+row*2.13)
				w._box(m+Vector3.UP*(wall_h*(.25+row*.41)),Vector3(.413-row*.018,wall_h*.355,a.distance_to(t)-.028),
					WALL_STONE.lightened(mottling+.025*row),yaw+.018*sin(col*2.33+row))
		w._box(center+Vector3.UP*(wall_h-.018),Vector3(.478,.086,long+.08),WALL_STONE.lightened(.13),yaw)
		var count:=ceili(long/(1.76 if steel else 1.53))
		w.skin=w.SurfaceSkin.TIN if steel else w.SurfaceSkin.TEAK
		var rail_color := SLUICE_IRON if steel else RAIL
		var post_color := SLUICE_IRON.darkened(.18) if steel else WOOD
		for j in range(count+1):
			if j==0 and i!=0:continue
			var pos:=p.lerp(q,float(j)/count)
			w._box(pos+Vector3.UP*(wall_h+.046),Vector3(.252,.084,.25),OXIDE if steel else WALL_MOSS,yaw)
			w._box(pos+Vector3.UP*((wall_h+total)*.5),Vector3(.145,total-wall_h,.143),post_color,yaw+.08*sin(j+i*2.71))
			w._box(pos+Vector3.UP*(total-.029),Vector3(.161,.066,.16),post_color.lightened(.17),yaw)
			var tie_y:=wall_h+.40
			w._box(pos+Vector3.UP*tie_y,Vector3(.165,.052,.165),OXIDE if steel else RAIL.lightened(.18),yaw)
		for dy:float in [.16,.40]:
			var yy:=wall_h+dy
			w._box(center+Vector3.UP*yy,Vector3(.111,.081,long+.055),rail_color.darkened(dy*.12),yaw)
		for dy:float in [.285]:
			if steel:
				w._box(center+Vector3.UP*(wall_h+dy),Vector3(.092,.068,long+.044),rail_color.darkened(.18),yaw)
		if not steel:
			# Slanted infill below the highest rail is a visible stop, not a force field.
			var n:=ceili(long/.32)
			for j in n:
				var u:=(j+.5)/n
				var pos:=p.lerp(q,u)
				var lean:=Vector3(delta.x,0,delta.y)*.104
				w._beam(pos+Vector3.UP*(wall_h+.056)-lean,pos+Vector3.UP*(total-.093)+lean,.026,
					rail_color.darkened(.11+.068*sin(j*3.44+i)))
		# Extra 7 cm overlap closes narrow seams even at irregular corners.
		_block(b,center+Vector3.UP*(total*.5),Vector3(.39,total,long+.07),yaw)

static func _rush_seed(w,p:Vector3,h:float) -> void:
	w.skin=w.SurfaceSkin.LEAF
	var tip:=p+Vector3(.10,h,.035)
	w._beam(p,tip,.011,Color("#7e805a"))
	w._frustum(tip-Vector3.UP*.074,tip+Vector3.UP*.095,.035,.021,Color("#877252"),5)

static func _eel_trap(w,p:Vector3) -> void:
	w.skin=w.SurfaceSkin.TEAK
	var nose:=p+Vector3(.47,.15,.14)
	var end:=p-Vector3(.45,.02,.11)
	var dir:=(nose-end).normalized()
	for i in 12:
		var a:=TAU*i/12.
		var s:=Vector3.UP*cos(a)+dir.cross(Vector3.UP)*sin(a)
		w._beam(end+s*.15,nose+s*.107,.013,RAIL.darkened(.17+.18*absf(sin(i*2.46))))
	for k in 5:
		var m:=end.lerp(nose,float(k)/4.)
		var r:=lerpf(.155,.113,float(k)/4.)
		w._frustum(m-dir*.013,m+dir*.014,r,r,WOOD.lightened(.08),12)

static func _grate(w,p:Vector2,yaw:float) -> void:
	var a:=Vector3(p.x,.084,p.y)
	w.skin=w.SurfaceSkin.TIN
	w._box(a,Vector3(.76,.021,.52),Color("#414c47"),yaw)
	for i in 7:
		w._box(a+Vector3(.025,.015,(i-3)*.062).rotated(Vector3.UP,yaw),Vector3(.57,.012,.028),
			SLUICE_IRON.darkened(i*.021),yaw)

static func _manifold(w,b:StaticBody3D,p:Vector3,east:bool) -> void:
	var yaw:=.22 if east else -.31
	w.skin=w.SurfaceSkin.PLASTER
	w._box(p+Vector3.UP*.17,Vector3(1.66,.34,2.09),WALL_STONE,yaw)
	w._box(p+Vector3.UP*.34,Vector3(1.76,.14,2.18),WALL_STONE.lightened(.13),yaw)
	w.skin=w.SurfaceSkin.TIN
	var trunk:=p+Vector3.UP*.67
	w._box(trunk,Vector3(1.35,.65,1.76),SLUICE_IRON,yaw)
	for h:float in [.43,.72,.98]:
		w._box(p+Vector3.UP*h,Vector3(1.43,.074,1.82),SLUICE_IRON.lightened(.14),yaw)
	for i in 8:
		w._box(trunk+Vector3(.685,.05,(i-3.5)*.17).rotated(Vector3.UP,yaw),Vector3(.062,.303,.054),DARK,yaw)
	for s:float in [-1.,1.]:
		var o:=trunk+Vector3(s*.51,.38,.23).rotated(Vector3.UP,yaw)
		w._frustum(o,o+Vector3.UP*.088,.22,.22,OXIDE,10)
		w._frustum(o+Vector3.UP*.088,o+Vector3.UP*.27,.15,.125,DARK,9)
		w._frustum(o+Vector3.UP*.268,o+Vector3.UP*.31,.19,.18,SLUICE_IRON.lightened(.16),10)
	var at:=trunk+Vector3(-.45,.385,-.69).rotated(Vector3.UP,yaw)
	w._frustum(at,at+Vector3.UP*.116,.116,.08,OXIDE,10)
	for i in 5:
		w._box(trunk+Vector3(-.53+i*.235,.39,-.79).rotated(Vector3.UP,yaw),Vector3(.112,.03,.11),Color("#b9a169"),yaw-.22)
	_block(b,p+Vector3.UP*.49,Vector3(1.56,.98,1.95),yaw)

static func _spool_caddy(w,b:StaticBody3D) -> void:
	# An old flood-warning cable trolley serves as waist-level cover at the
	# corner of the forecourt. Its tapered spool and winding read in profile.
	var p:=SPOOL
	var yaw:=-.23
	var axis:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var across:=Vector3.BACK.rotated(Vector3.UP,yaw)
	w.skin=w.SurfaceSkin.TIN
	w._box(p+Vector3.UP*.19,Vector3(1.14,.23,1.45),SLUICE_IRON.darkened(.31),yaw)
	for width:float in [-.48,.48]:
		for z:float in [-.53,.53]:
			var hub:=p+axis*width+across*z+Vector3.UP*.20
			w._frustum(hub-axis*.105,hub+axis*.105,.176,.176,DARK.darkened(.14),10)
			w._frustum(hub+signf(width)*axis*.106,hub+signf(width)*axis*.144,.116,.101,OXIDE,8)
	for z:float in [-.64,.64]:
		var end:=p+across*z+Vector3.UP*.321
		w._box(end,Vector3(1.26,.12,.17),SLUICE_IRON,yaw)
	w.skin=w.SurfaceSkin.TEAK
	var drum:=p+Vector3.UP*.745
	for m:float in [-1.,1.]:
		var flange:=drum+axis*m*.46
		w._frustum(flange-axis*.058,flange+axis*.058,.438,.438,WOOD,14)
		w._frustum(flange+axis*m*.061,flange+axis*m*.093,.337,.337,RAIL.darkened(.27),14)
		for j in 6:
			var angle:=float(j)*TAU/6.
			var rim:=across*cos(angle)+Vector3.UP*sin(angle)
			w._beam(flange+axis*m*.096+rim*.11,flange+axis*m*.096+rim*.34,.023,DARK)
			var pin:=flange+axis*m*.101+rim*.30
			w._frustum(pin,pin+axis*m*.037,.023,.019,RAIL,6)
	w.skin=w.SurfaceSkin.TIN
	w._frustum(drum-axis*.39,drum+axis*.39,.31,.31,Color("#313e43"),12)
	for j in 14:
		var cable:=drum+axis*((j-6.5)*.051)
		w._frustum(cable-axis*.015,cable+axis*.015,.329,.329,Color("#5b635a").darkened(.041*float(j%3)),12)
	_block(b,p+Vector3.UP*.46,Vector3(1.04,.92,1.34),yaw)

static func _trench(w) -> void:
	# A flush, riveted stormwater race aligns with the service island. The
	# solid floor remains flat so the player and all echoes can cross it.
	var points:=PackedVector2Array([Vector2(-97.85,71.86),Vector2(-97.32,74.98),
		Vector2(-96.42,76.54),Vector2(-96.20,88.50)])
	for i in range(points.size()-1):
		var a:=points[i]
		var z:=points[i+1]
		var n:=(z-a).normalized().orthogonal()
		w.skin=w.SurfaceSkin.PLASTER
		w._path(a,z,.72,Color("#8a8f76"),.083)
		w._path(a,z,.57,Color("#4d615a"),.089)
		w._path(a,z,.44,Color("#203d42"),.092)
		w._path(a-n*.185,z-n*.185,.029,Color("#71918a"),.094)
		for j in ceili(a.distance_to(z)*3.2):
			var t:=(float(j)+.49)/ceili(a.distance_to(z)*3.2)
			var p:=a.lerp(z,t)
			if j%3!=1:
				w._path(p-n*.12,p+n*(.15+.024*sin(j*3.434)),.024,Color("#50736f").darkened(.1*sin(j*2.6)),.097)
			if j%4==1:
				var q:=p+n*.54
				w._path(q,q+n*.23,.043,Color("#a19a6d").darkened(.12),.081)
	_grate(w,Vector2(-97.12,75.37),.17)
	_grate(w,Vector2(-96.26,83.86),.04)

static func _intake_island(w,b:StaticBody3D) -> void:
	var p:=SERVICE_ISLAND
	w.skin=w.SurfaceSkin.PLASTER
	w._box(p+Vector3.UP*.16,Vector3(2.68,.32,1.39),WALL_STONE.darkened(.12),.04)
	w._box(p+Vector3.UP*.323,Vector3(2.73,.081,1.43),WALL_STONE.lightened(.12),.04)
	for x:float in [-.98,.87]:
		w._box(p+Vector3(x,.463,.13),Vector3(.39,.27,.67),WALL_MOSS)
	w.skin=w.SurfaceSkin.TIN
	var elbows:Array[Vector3]=[p+Vector3(-1.09,.34,.23),p+Vector3(-1.09,.89,.23),
		p+Vector3(-.90,1.06,.23),p+Vector3(.91,1.06,.23),p+Vector3(1.07,.875,.23),p+Vector3(1.07,.39,.23)]
	for i in range(elbows.size()-1):
		var a:=elbows[i]
		var e:=elbows[i+1]
		w._frustum(a,e,.178,.178,SLUICE_IRON.lightened(.12),10)
		if i!=2:
			var m:=a.lerp(e,.79)
			var d:=(e-a).normalized()*.048
			w._frustum(m-d,m+d,.217,.217,OXIDE.darkened(.16),11)
	var pipe:=p+Vector3(-.33,1.06,.23)
	for d:float in [-.24,.24]:
		w._frustum(pipe+Vector3(d-.041,0,0),pipe+Vector3(d+.041,0,0),.221,.221,SLUICE_IRON,10)
	w._frustum(pipe,pipe+Vector3.UP*.20,.16,.08,SLUICE_IRON,8)
	var wheel:=pipe+Vector3.UP*.20
	for i in 10:
		var angle:=TAU*i/10.
		var next:=TAU*(i+1)/10.
		var a:=wheel+Vector3(cos(angle),0,sin(angle))*.26
		var d:=wheel+Vector3(cos(next),0,sin(next))*.26
		w._beam(a,d,.037,OXIDE.lightened(.19))
		if i%2==0: w._beam(wheel,a,.028,OXIDE)
	var housing:=p+Vector3(0,.666,-.21)
	w._box(housing,Vector3(.71,.625,.52),DARK)
	w._box(housing+Vector3(0,.035,-.268),Vector3(.59,.523,.055),SLUICE_IRON)
	for x:float in [-.18,.18]:
		w._frustum(housing+Vector3(x,.092,-.318),housing+Vector3(x,.092,-.340),.053,.041,OXIDE,8)
	_block(b,p+Vector3.UP*.49,Vector3(2.45,.98,1.28),.04)

static func _service_shade(w,b:StaticBody3D) -> void:
	# A single lean-to marks the flooded eastern shoulder, not the center
	# of the arena. Its physical inventory stack stays inside the footprint.
	var p:=SHADE_COVER
	w.skin=w.SurfaceSkin.PLASTER
	w._box(p+Vector3.UP*.145,Vector3(2.22,.29,2.20),WALL_MOSS)
	w._box(p+Vector3.UP*.276,Vector3(2.29,.065,2.26),WALL_STONE)
	w.skin=w.SurfaceSkin.TEAK
	for x:float in [-.99,.99]:
		for z:float in [-.97,.97]:
			var post:=p+Vector3(x,0,z)
			var top:=3.02 if z>0. else 2.61
			w._box(post+Vector3.UP*(top*.51),Vector3(.133,top,.138),WOOD.darkened(.24))
			w._box(post+Vector3.UP*.405,Vector3(.175,.18,.177),WALL_STONE.darkened(.06))
			w._beam(post+Vector3.UP*(top-.58),post+Vector3(-signf(x)*.42,top-.08,0.0),.035,RAIL)
	for i in 10:
		var u:=(float(i)-4.5)*.194
		var tint:=WOOD.darkened(.16+.055*sin(i*2.43))
		w._box(p+Vector3(u,1.58,.932),Vector3(.127,1.37,.083),tint)
	for z:float in [-.97,.97]:
		var high:=3.02 if z>0. else 2.61
		w._box(p+Vector3(0,high,z),Vector3(2.27,.145,.145),WOOD)
	w._ferry_crate(p+Vector3(.45,.305,.46),.9,.12)
	w._ferry_crate(p+Vector3(.47,.902,.34),.72,-.19)
	w._ferry_crate(p+Vector3(-.33,.305,.48),.78,.08)
	# Metal roof is cut as individual corrugations, but baked as a single mesh.
	w.skin=w.SurfaceSkin.TIN
	for i in 24:
		var x:=float(i)*.123-1.47
		var a:=p+Vector3(x,2.62,-1.54)
		var d:=p+Vector3(x,3.16,1.22)
		var high:=Vector3(.041,.043,0)
		var end:=Vector3(.123,0,0)
		var zinc:=Color("#658580").darkened(.13+.066*sin(i*3.15))
		w._quad(a,d,d+high,a+high,zinc.lightened(.13))
		w._quad(a+high,d+high,d+end,a+end,zinc)
	var gutter:=p+Vector3(-1.49,2.59,-1.53)
	w._beam(gutter,gutter+Vector3.RIGHT*2.99,.051,SLUICE_IRON)
	var bend:=gutter+Vector3.RIGHT*2.86
	w._beam(bend,bend+Vector3(-.36,-.49,.47),.035,SLUICE_IRON.lightened(.13))
	w._beam(bend+Vector3(-.36,-.49,.47),bend+Vector3(-.36,-2.14,.47),.036,SLUICE_IRON.lightened(.13))
	w._hanging_paper(p+Vector3(-.52,2.10,-.86),Color("#f9c97e"),.87)
	# The crate wall is solid, but the awning deliberately overhangs the
	# otherwise clear edge of the arena with full head height.
	_block(b,p+Vector3(.14,.71,.45),Vector3(1.64,1.42,1.12))
	for z:float in [-.97,.97]:
		_block(b,p+Vector3(.99,1.17,z),Vector3(.145,2.34,.15))
