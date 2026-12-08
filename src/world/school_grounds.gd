extends RefCounted
## School rain-jar yard, outside the records walk. Hand-built silhouettes, no alpha
## foliage. Only the jars and bamboo propagation screen have collision. Sorted like a school groundskeeper planted it: clay at
## the front, a shallow water garden, bamboo propagation screen at the back.
static func build(world: Node3D) -> Node3D:
	var existing := world.get_node_or_null("SchoolRainYard") as Node3D
	if existing: return existing
	var yard := Node3D.new()
	yard.name = "SchoolRainYard"
	yard.position = Vector3(102.1,0,-96.9)
	world.add_child(yard)
	var work := GroundsMesh.new()
	work.make(yard)
	var fittings := StaticBody3D.new()
	fittings.name = "SolidYardFittings"
	yard.add_child(fittings)
	for row: Vector3 in [Vector3(0,1.20,0),Vector3(1.82,1.03,-.81)]:
		var shape := CylinderShape3D.new()
		shape.radius = .61*row.y
		shape.height = 1.16*row.y
		var hull := CollisionShape3D.new()
		hull.shape = shape
		hull.position = Vector3(row.x,shape.height*.5,row.z)
		fittings.add_child(hull)
	var lattice := BoxShape3D.new()
	lattice.size = Vector3(4.73,1.31,.18)
	var screen := CollisionShape3D.new()
	screen.shape = lattice
	screen.position = Vector3(4.65,.655,-1.74)+Vector3(.99,0,-.13).normalized()*2.33
	screen.rotation.y = atan2(.13,.99)
	fittings.add_child(screen)
	return yard

class GroundsMesh extends RefCounted:
	var st: SurfaceTool
	const CLAY := Color("#be7950")
	const GLAZE := Color("#8b573f")
	const SLIP := Color("#e2b379")
	const BAMBOO := Color("#bbac72")
	const FIBRE := Color("#6b513c")
	const WET := Color("#61827f")
	const STONE := Color("#9a927a")
	const GREENS := [Color("#659471"),Color("#83a36d"),Color("#98a465"),Color("#527b63")]

	func begin() -> void:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func finish(yard: Node3D, label: String, rough: float) -> void:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = rough
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		st.index()
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = st.commit()
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 78.
		yard.add_child(part)

	func vert(v: Vector3, n: Vector3, c: Color) -> void:
		st.set_color(c); st.set_normal(n); st.add_vertex(v)
	func tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
		var n := (b-a).cross(c-a).normalized()
		vert(a,n,col); vert(c,n,col); vert(b,n,col)
	func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
		tri(a,b,c,col); tri(a,c,d,col)
	func rod(a: Vector3,b: Vector3,r: float,top: float,col: Color,sides: int=7) -> void:
		var axis := (b-a).normalized()
		var side := axis.cross(Vector3.FORWARD if absf(axis.z)<.85 else Vector3.UP).normalized()
		var rear := axis.cross(side)
		for j in sides:
			var phi := TAU*float(j)/sides
			var end := TAU*float(j+1)/sides
			var u := side*cos(phi)+rear*sin(phi)
			var v := side*cos(end)+rear*sin(end)
			quad(a+r*u,a+r*v,b+top*v,b+top*u,col.darkened(.035*(j%3)))
			if top>.001: tri(b,b+top*u,b+top*v,col.lightened(.07))

	func make(yard: Node3D) -> void:
		begin()
		jar(Vector3.ZERO,1.20,CLAY)
		jar(Vector3(1.82,0,-.81),1.03,GLAZE.lightened(.15))
		finish(yard,"ThrownStonewareAndWater",.37)
		begin()
		# A little run-off channel. It curls around the jars rather than cutting
		# through the school approach. No raised geometry crosses a playable route.
		var line: Array[Vector2] = [Vector2(-1.97,1.77),Vector2(-1.32,1.51),Vector2(.45,1.19),Vector2(2.11,.71),Vector2(4.40,.20),Vector2(6.65,-.26),Vector2(8.71,-.89)]
		for i in range(line.size()-1):
			var a := Vector3(line[i].x,0,line[i].y); var b := Vector3(line[i+1].x,0,line[i+1].y)
			var flank := Vector3(.17,0,.985)
			var h := Vector3.UP
			quad(a-flank*.77+h*.048,b-flank*.77+h*.048,b+flank*.77+h*.048,a+flank*.77+h*.048,Color("#777a58"))
			quad(a-flank*.40+h*.055,b-flank*.40+h*.055,b+flank*.34+h*.055,a+flank*.34+h*.055,WET.darkened(.22))
			# Individual stones of the old gutter have humped crowns and broken ends.
			for s: float in [-1.,1.]:
				for k in 3:
					var center := a.lerp(b,(k+.5)/3.)+flank*(s*(.49+.055*sin(i+k)))
					stone(center,a.direction_to(b),a.distance_to(b)*.145,.12+.036*((k+i)%3),.10+.022*((i+2*k)%4),i+k)
		# Small dipping cup with a long bamboo handle rests against the first jar.
		rod(Vector3(-.48,1.34,.13),Vector3(.68,1.62,.30),.029,.022,BAMBOO)
		rod(Vector3(-.55,1.29,.13),Vector3(-.55,1.38,.13),.065,.10,Color("#b6b8a0"),12)
		# Offset screen hung between split bamboo stakes; uneven tops read against
		# the far lawn, broken weave deliberately gives sightlines through.
		var start := Vector3(4.65,0,-1.74)
		var along := Vector3(.99,0,-.13).normalized()
		for i in 4:
			var base := start + along*i*1.54
			var top := base+Vector3(.11*sin(i*2.),1.50+.09*cos(i),.07)
			rod(base,top,.068,.050,BAMBOO)
			for fy: float in [.22,.59,1.12]:
				var knot := base.lerp(top,fy/top.y)
				rod(knot,knot+Vector3.UP*.038,.071,.066,FIBRE)
		for level: float in [.48,1.15]:
			var a := start+Vector3(0,level,.082)
			rod(a,a+along*4.67,.043,.036,BAMBOO.darkened(.15))
		for i in 21:
			if i in [7,16]: continue
			var base := start + along*(.14+.21*i)+Vector3(0,.32,.09)
			rod(base,base+Vector3(.25+.09*sin(i),.97+.07*cos(i),.025),.028,.023,BAMBOO.darkened(.08+.035*(i%3)),5)
		finish(yard,"StoneGutterAndNurseryScreen",.91)
		begin()
		for v: Vector3 in [Vector3(-2.12,0,1.72),Vector3(-1.42,0,1.78),Vector3(2.98,0,1.16),Vector3(4.08,0,.86),Vector3(6.72,0,-.71)]:
			arrowhead(v)
		# A working banana mat: mature parent, offset follower and a young sucker.
		banana(Vector3(8.82,0,-2.00),2.30,.19)
		banana(Vector3(10.28,0,-1.61),1.55,1.71)
		banana(Vector3(8.21,0,-2.37),.95,2.65)
		finish(yard,"FoldedBankLeavesAndBananaMat",.81)

	func stone(at: Vector3,dir: Vector3,long: float,wide: float,height: float,k: int) -> void:
		var flank := Vector3(-dir.z,0,dir.x)
		var tone := STONE.darkened(.045*(k%4))
		var peak := at+Vector3.UP*height + .13*long*dir
		for i in 7:
			var a := TAU*i/7.; var b := TAU*(i+1)/7.
			var ea := at+dir*(long*cos(a))+flank*(wide*sin(a))
			var eb := at+dir*(long*cos(b))+flank*(wide*sin(b))
			tri(ea,peak,eb,tone.darkened(.025*float(i%3)))

	func shellpoint(o: Vector3,r: float,h: float,a: float) -> Vector3:
		return o + Vector3(r*cos(a),h,r*sin(a))
	func jar(o: Vector3,k: float,col: Color) -> void:
		# Lathed foot, full shoulder, narrowed neck, rollover lip and dark hollow
		# interior. The lighter parallel throwing rings are in the mesh itself.
		var profile: Array[Vector2] = [Vector2(.35,.025),Vector2(.39,.07),Vector2(.40,.12),Vector2(.49,.22),Vector2(.61,.44),Vector2(.664,.65),Vector2(.65,.81),Vector2(.61,.91),Vector2(.59,.929),Vector2(.60,.950),Vector2(.54,1.009),Vector2(.43,1.066),Vector2(.35,1.09),Vector2(.35,1.134),Vector2(.394,1.15),Vector2(.397,1.195),Vector2(.365,1.21),Vector2(.313,1.193),Vector2(.307,1.15),Vector2(.34,1.075),Vector2(.41,1.04)]
		const N := 28
		for i in range(profile.size()-1):
			var p := profile[i]*k; var q := profile[i+1]*k
			var tone := col
			if i<4: tone=col.darkened(.19-.025*i)
			elif i in [7,9]: tone=SLIP.darkened(.09)
			elif i in [13,14,15]: tone=col.lightened(.18)
			elif i>=17: tone=col.darkened(.43)
			for j in N:
				var a := TAU*j/N; var b := TAU*(j+1)/N
				var s := Vector2(q.y-p.y,p.x-q.x).normalized()
				var na := Vector3(s.x*cos(a),s.y,s.x*sin(a)); var nb := Vector3(s.x*cos(b),s.y,s.x*sin(b))
				var aa := shellpoint(o,p.x,p.y,a); var bb := shellpoint(o,p.x,p.y,b)
				var cc := shellpoint(o,q.x,q.y,b); var dd := shellpoint(o,q.x,q.y,a)
				var hue := tone.darkened(.019*(1.+sin(TAU*j/N*3.+float(i)*.2)))
				vert(aa,na,hue);vert(bb,nb,hue);vert(cc,nb,hue)
				vert(aa,na,hue);vert(cc,nb,hue);vert(dd,na,hue)
		# Water at a visible depth, not a sealed pot lid.
		for j in N:
			var a := TAU*j/N; var b := TAU*(j+1)/N
			var c := o+Vector3.UP*1.043*k
			tri(c,shellpoint(o,.412*k,1.043*k,b),shellpoint(o,.412*k,1.043*k,a),WET.darkened(.29))
		# Slip-painted diamond ribbon follows the belly, not billboarded onto it.
		for j in 24:
			var a := TAU*j/24.; var b := TAU*(j+1)/24.; var mid := (a+b)*.5
			var x := shellpoint(o,.662*k,.772*k,a+.014)
			var y := shellpoint(o,.653*k,.822*k,mid)
			var z := shellpoint(o,.662*k,.772*k,b-.014)
			var w := shellpoint(o,.662*k,.749*k,mid)
			quad(x,y,z,w,SLIP.darkened(.19 if j%4==0 else .05))

	func arrowhead(p: Vector3) -> void:
		for i in 6:
			var az := i*2.4+p.x
			var dir := Vector3(cos(az),0,sin(az)); var side := Vector3(-dir.z,0,dir.x)
			var h := .36+.16*((i+1)%3)
			var hub := p + dir*.19 + Vector3.UP*h
			rod(p+dir*.06,hub,.019,.013,Color("#819456"),5)
			var center := hub + dir*.12+Vector3.UP*.055
			var tip := hub + dir*.45-Vector3.UP*.11
			var a := hub-dir*.11+side*.13
			var b := hub-dir*.11-side*.13
			var l := hub+dir*.11+side*.162
			var r := hub+dir*.11-side*.162
			var hue: Color = GREENS[(i+2)%4]
			tri(hub,a,center,hue);tri(a,l,center,hue);tri(l,tip,center,hue)
			tri(center,tip,r,hue.darkened(.13));tri(center,r,b,hue.darkened(.13));tri(center,b,hub,hue.darkened(.13))

	func banana(p: Vector3,h: float,turn: float) -> void:
		var lean := Vector3(.12,.98,-.05)*h
		rod(p,p+lean,.115*h,.062*h,Color("#8d995e"),9)
		# Torn outer sheaths overlap the stem; long arched, split blades catch
		# the low sky without an alpha card or a solid polygonal crown.
		for i in 5:
			var a := i*TAU/5.+turn
			var d := Vector3(cos(a),0,sin(a))
			var s := Vector3(-d.z,0,d.x)
			var q := p+lean*.36+d*.083*h
			tri(q-s*.052*h,q+s*.052*h,p+lean*(.62+.07*(i%3))+d*.07*h,Color("#b29a68"))
		for i in 8:
			var angle := turn+i*2.39996
			var d := Vector3(cos(angle),0,sin(angle)); var s := Vector3(-d.z,0,d.x)
			var c := p+lean*(.77+.03*(i%5))
			var length := (1.02+.115*(i%3))*h
			var arch := (.48+.065*(i%4))*h
			var fall := (.46+.09*(i%3))*h
			var petiole := c+d*.16*h+Vector3.UP*.24*h
			rod(c,petiole,.032*h,.021*h,GREENS[1].lightened(.1),5)
			var hue: Color=GREENS[(i+1)%4]
			for j in 7:
				var t := j/7.; var u := (j+1)/7.
				var m := petiole+d*(length*t)+Vector3.UP*(arch*sin(t*PI*.90)-fall*t*t)
				var n := petiole+d*(length*u)+Vector3.UP*(arch*sin(u*PI*.90)-fall*u*u)
				# Gaps between strips get slightly deeper on mature blades.
				for side: float in [-1.,1.]:
					var width := .155*h*sin(PI*(.035+.955*t))
					var width2 := .155*h*sin(PI*(.035+.955*u))
					var lead := .020 if j%3==0 else .011
					var e := m+side*s*width - Vector3.UP*width*.38 + d*lead
					var f := n+side*s*width2 - Vector3.UP*width2*(.31+.08*(j%3)) - d*lead
					if j>2 and (j+i+int(side))%3==0:f-=d*(.06*h)
					var color := hue.darkened(.12 if side<0 else .013*(j%3))
					if side>0:quad(m,n,f,e,color)
					else:quad(m,e,f,n,color)
