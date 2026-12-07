extends Node3D
## Mali, keeper of the ice-boat ledger. Front of the trading counter is +Z.
## Distinctive inventory objects double as a language-independent shop sign.

const GOODS := [
	["heal", 3, "Ginger broth", "น้ำขิงร้อน", "Drink now to recover up to 60 health.", "ดื่มทันทีเพื่อฟื้นพลังชีวิตสูงสุด 60 หน่วย"],
	["charge", 4, "Spare dry cells", "ถ่านไฟฉายสำรอง", "Fit a fresh pair to refill your signal meter.", "เปลี่ยนถ่านเพื่อเติมพลังสัญญาณจนเต็ม"],
	["bell", 7, "Storm Bell", "ระฆังมรสุม", "Unlock a sweeping pulse for groups of echoes.", "ปลดล็อกคลื่นวงกว้างสำหรับรับมือเงาหลายตัว"],
	["lantern", 10, "Mirror Lantern", "ตะเกียงกระจก", "Unlock a narrow, long-range signal beam.", "ปลดล็อกลำแสงแคบที่ส่งได้ไกล"],
	["thread", 6, "Jade Spool", "กระสวยหยก", "Unlock quick pulses for echoes that get close.", "ปลดล็อกคลื่นระยะใกล้ที่ปล่อยซ้ำได้เร็ว"]
]
const LINES := [
	["Count the ice baskets, Khim. Three went over the river after the last bus. I wrote it down.", "ขิม ลองนับเข่งน้ำแข็งดูสิ หลังรถเที่ยวสุดท้ายออก ยังมีคนขนข้ามฟากอีกสามเข่ง ป้าจดไว้เอง"],
	["See the waterline on my counter? The schoolroom was higher. Ask Teacher Yaem what she kept up there.", "เห็นคราบน้ำตรงเคาน์เตอร์ไหม ห้องเรียนอยู่สูงกว่านี้ ลองถามครูแย้มดูว่าตอนนั้นเก็บอะไรไว้บ้าง"],
	["The pump log has a box for replies. Blank doesn't mean everyone got out.", "ในสมุดที่สถานีสูบน้ำมีช่องให้จดเสียงตอบกลับนะ ช่องว่างไม่ได้แปลว่าทุกคนหนีทัน"],
	["When Fon came for batteries she knocked twice, waited, then knocked once. Even when the shop was open.", "ตอนฝนมาซื้อถ่าน ชอบเคาะสองที เว้นจังหวะ แล้วเคาะอีกที ร้านเปิดอยู่ก็ยังเคาะ"],
	["If somebody answers, ask them which road they heard. A crackle isn't a reply.", "ถ้าได้ยินคนตอบ ให้เขาทวนชื่อถนนด้วยนะ เสียงซ่าอย่างเดียวไม่นับ"],
	["There. A voice from the other bank. Put the kettle on, Khim. They have a long walk back.", "นั่นไง เสียงจากอีกฝั่ง ขิมช่วยตั้งกาน้ำร้อนที กว่าพวกเขาจะเดินกลับมาก็คงเหนื่อยกัน"]
]

func catalog(lang: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var thai := lang.to_lower().begins_with("th")
	for entry: Array in GOODS:
		out.append({"id":entry[0], "price":entry[1], "title":entry[3 if thai else 2], "description":entry[5 if thai else 4]})
	return out

func dialogue(lang: String, completed: int) -> String:
	var beat := clampi(completed, 0, LINES.size()-1)
	return str(LINES[beat][1 if lang.to_lower().begins_with("th") else 0])

# Painted vertex colours and shaped profiles are batched by moving part, not by prop.
# The entire stall can therefore share the same rough, untextured material.
var _brush: StandardMaterial3D
var _tool: SurfaceTool
var _chest: Node3D
var _head: Node3D
var _wrist: Node3D
var _t := 0.0
var _hello := -1.0
var _inks := {}

func _ready() -> void:
	_brush = StandardMaterial3D.new()
	_brush.vertex_color_use_as_albedo = true
	_brush.vertex_color_is_srgb = true
	_brush.roughness = .96
	_brush.metallic_specular = .18
	_build_kiosk()
	_build_mali()

func _joint(parent: Node3D, at: Vector3, label: String) -> Node3D:
	var n := Node3D.new()
	n.name = label
	parent.add_child(n)
	n.position = at
	return n

func _begin() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_material(_brush)

func _end(parent: Node3D, label: String) -> void:
	_tool.index()
	var n := MeshInstance3D.new()
	n.mesh = _tool.commit()
	n.name = label
	parent.add_child(n)

func _ink(html: String) -> Color:
	if not _inks.has(html):
		_inks[html] = Color(html)
	return _inks[html]

func _v(point: Vector3, normal: Vector3, ink: Color) -> void:
	_tool.set_normal(normal); _tool.set_color(ink); _tool.add_vertex(point)

# All quads come in counterclockwise mathematical order seen from the outside;
# Godot uses clockwise front faces. Supply outward normals independently.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: String) -> void:
	var n := (b-a).cross(c-a).normalized()
	var col := _ink(ink)
	_v(a,n,col); _v(c,n,col); _v(b,n,col)
	_v(a,n,col); _v(d,n,col); _v(c,n,col)

func _box(p: Vector3, s: Vector3, ink: String) -> void:
	var h := s*.5
	var a:=p+Vector3(-h.x,-h.y,h.z); var b:=p+Vector3(h.x,-h.y,h.z)
	var c:=p+Vector3(h.x,h.y,h.z); var d:=p+Vector3(-h.x,h.y,h.z)
	var dep:=Vector3(0,0,-s.z)
	_quad(a,b,c,d,ink); _quad(b,b+dep,c+dep,c,ink); _quad(a+dep,a,d,d+dep,ink)
	_quad(c+dep,d+dep,d,c,ink); _quad(a+dep,b+dep,b,a,ink); _quad(b+dep,a+dep,d+dep,c+dep,ink)

# A smooth, bent brushstroke with a stable tangent frame and tapered ends.
func _stroke(points: Array, widths: Array, ink: String, sides: int=6) -> void:
	var col:=_ink(ink)
	var rings:Array=[]; var dirs:Array=[]
	for i in points.size():
		var p:Vector3=points[i]
		var tangent:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var ref:=Vector3.BACK if absf(tangent.z)<.86 else Vector3.UP
		var xx:=tangent.cross(ref).normalized()
		var zz:=tangent.cross(xx).normalized()
		if i>0:
			# Project the original seam into each local tangent plane (parallel transport).
			var old_x:Vector3=dirs[i-1][0]
			var smooth_x:=old_x-tangent*old_x.dot(tangent)
			if smooth_x.length_squared()>.05:
				xx=smooth_x.normalized(); zz=tangent.cross(xx).normalized()
		var row:Array=[]; var dr:Array=[]
		for j in sides:
			var angle:=TAU*j/sides
			var normal:=xx*cos(angle)+zz*sin(angle)
			dr.append(normal); row.append(p+normal*float(widths[i]))
		rings.append(row); dirs.append(dr)
	for i in rings.size()-1:
		for j in sides:
			var k:=(j+1)%sides
			_v(rings[i][j],dirs[i][j],col); _v(rings[i+1][k],dirs[i+1][k],col); _v(rings[i][k],dirs[i][k],col)
			_v(rings[i][j],dirs[i][j],col); _v(rings[i+1][j],dirs[i+1][j],col); _v(rings[i+1][k],dirs[i+1][k],col)

func _line(a:Vector3,b:Vector3,width:float,ink:String,sides:int=6) -> void:
	_stroke([a,b],[width,width],ink,sides)

# Each row = [relative height, x radius, depth radius, forward offset, horizontal offset?].
func _profile(origin: Vector3, rows: Array, ink: String, seg:int=18) -> void:
	var verts:Array=[]; var normals:Array=[]; var col:=_ink(ink)
	for i in rows.size():
		var row:Array=rows[i]; var lo:Array=rows[maxi(0,i-1)]; var hi:Array=rows[mini(rows.size()-1,i+1)]
		var ring:Array=[]; var norm:Array=[]
		for j in seg:
			var ang:=TAU*j/seg
			var sn:=sin(ang); var cs:=cos(ang)
			var cox:=float(row[4]) if row.size()>4 else 0.
			ring.append(origin+Vector3(cox+float(row[1])*sn,row[0],float(row[3])+float(row[2])*cs))
			var dh:=maxf(.0001,float(hi[0])-float(lo[0]))
			var tangent:=Vector3(float(row[1])*cs,0,-float(row[2])*sn)
			var slope:=Vector3((float(hi[1])-float(lo[1]))*sn,dh,(float(hi[2])-float(lo[2]))*cs+float(hi[3])-float(lo[3]))
			norm.append(tangent.cross(slope).normalized())
		verts.append(ring); normals.append(norm)
	for i in rows.size()-1:
		for j in seg:
			var k:=(j+1)%seg
			_v(verts[i][j],normals[i][j],col); _v(verts[i+1][k],normals[i+1][k],col); _v(verts[i][k],normals[i][k],col)
			_v(verts[i][j],normals[i][j],col); _v(verts[i+1][j],normals[i+1][j],col); _v(verts[i+1][k],normals[i+1][k],col)

func _oval(p: Vector3, radii:Vector3, ink:String, seg:int=12, lat:int=6) -> void:
	var rows:Array=[]
	for j in lat+1:
		var t:float=PI*j/lat-PI*.5
		rows.append([radii.y*sin(t),maxf(.0001,radii.x*cos(t)),maxf(.0001,radii.z*cos(t)),0])
	_profile(p,rows,ink,seg)

func _build_kiosk() -> void:
	var body:=StaticBody3D.new()
	var hit:=CollisionShape3D.new()
	var solid:=BoxShape3D.new()
	solid.size=Vector3(2.15,1.55,1.05); hit.shape=solid
	body.name="ShopCounterCollision"; add_child(body); body.position=Vector3(0,.77,.15); body.add_child(hit)
	_begin()
	# Salvaged mortice-and-tenon frame, individual plank faces and open-front stock drawers.
	_box(Vector3(0,.46,.39),Vector3(2.13,.85,.64),"#403326")
	for x:float in [-1.,-.34,.34,1.]:
		_box(Vector3(x,.47,.743),Vector3(.073,.89,.092),"#835137")
		for y:float in [.137,.81]:
			_oval(Vector3(x,y,.793),Vector3(.014,.012,.006),"#392b21",8,4)
	for i in 3:
		var x:float=(i-1)*.672
		_box(Vector3(x,.36,.727),Vector3(.595,.38,.034),["#4c6860","#526c5d","#426357"][i])
		for k in 5:
			var yy:=.20+k*.069
			_stroke([Vector3(x-.285,yy,.748),Vector3(x-.12,yy+.008,.75),Vector3(x+.19,yy-.003,.749)],[.001,.003,.001],"#8a9682",5)
		_box(Vector3(x,.62,.73),Vector3(.59,.15,.03),"#292c27")
		# Pull-out bin projects forward, dark interior above the low drawer front.
		_box(Vector3(x,.575,.812),Vector3(.55,.03,.22),"#8d6645")
		_box(Vector3(x,.617,.916),Vector3(.56,.088,.036),"#a36c48")
		for s:float in [-1,1]:
			_box(Vector3(x+s*.274,.624,.819),Vector3(.022,.112,.195),"#704d34")
		for k in 4:
			var mx:=x+(k-1.5)*.106
			if i==0:
				_oval(Vector3(mx,.638,.823),Vector3(.064,.049,.046),"#c68a4a",8,5)
			elif i==1:
				_profile(Vector3(mx,.588,.82),[[0,.039,.033,0],[.017,.052,.042,0],[.084,.039,.033,0],[.096,.01,.008,0]],"#617b4b",8)
			else:
				_box(Vector3(mx,.634,.82),Vector3(.077,.107,.068),"#cba56c")
				_box(Vector3(mx,.655,.858),Vector3(.079,.02,.009),"#52625a")
		_stroke([Vector3(x-.069,.625,.939),Vector3(x-.048,.601,.958),Vector3(x+.05,.601,.958),Vector3(x+.069,.625,.939)],[.008,.01,.01,.008],"#c49a57")
	for i in 4:
		var z:=.17+i*.18
		_box(Vector3(0,.947,z),Vector3(2.29,.068,.177),["#a7774e","#a37451","#aa7950","#966846"][i])
	for s:float in [-1,1]:
		_box(Vector3(s*1.055,1.26,-.56),Vector3(.079,2.50,.089),"#71533b")
		_line(Vector3(s*1.05,1.98,-.52),Vector3(s*1.04,2.4,.45),.029,"#846347")
	_box(Vector3(0,2.414,.64),Vector3(2.39,.047,.045),"#705a40")
	# Curved canvas across a tensioned frame; sag and hem follow the same profile.
	for i in 10:
		var x1:float=-1.22+i*.244; var x2:=x1+.244
		var col:String=["#717d6b","#778671","#84907a","#657c70","#b88160"][i%5]
		for j in 6:
			var z1:float=-.82+j*.27; var z2:=z1+.27
			var y1:=2.52-(z1+.82)*.088-.044*sin(PI*j/6.0)
			var y2:=2.52-(z2+.82)*.088-.044*sin(PI*(j+1)/6.0)
			_quad(Vector3(x1,y2,z2),Vector3(x2,y2,z2),Vector3(x2,y1,z1),Vector3(x1,y1,z1),col)
		var ybase:=2.375
		for j in 6:
			var a:=float(j)/6.; var b:=float(j+1)/6.
			var left:=lerpf(x1,x2,a); var right:=lerpf(x1,x2,b)
			var ya:=ybase-.083-.068*sin(PI*a); var yb:=ybase-.083-.068*sin(PI*b)
			_quad(Vector3(left,ya,.80),Vector3(right,yb,.80),Vector3(right,ybase,.80),Vector3(left,ybase,.80),col)
			_line(Vector3(left,ya,.801),Vector3(right,yb,.801),.0045,"#d1ac7c",5)
	# Cambered enamel water pot, curled spout, wooden grip, chips & maker's stripe.
	var k:=Vector3(-.77,.982,.52)
	_profile(k,[[0,.078,.078,0],[.008,.117,.102,0],[.028,.139,.119,0],[.09,.152,.132,0],[.178,.14,.122,0],[.217,.101,.085,0],[.224,.083,.072,0]],"#aac9b3",22)
	_profile(k,[[.019,.135,.117,0],[.03,.141,.121,0]],"#526b61",22)
	_profile(k,[[.213,.103,.09,0],[.221,.11,.096,0],[.234,.098,.085,0],[.248,.039,.033,0],[.253,.002,.002,0]],"#4f756a",20)
	_oval(k+Vector3(0,.255,0),Vector3(.025,.018,.023),"#51453a")
	_stroke([k+Vector3(-.096,.183,-.025),k+Vector3(-.115,.291,-.014),k+Vector3(-.082,.342,0),k+Vector3(.058,.346,.012),k+Vector3(.109,.292,0),k+Vector3(.105,.18,-.015)],[.012,.012,.016,.016,.012,.012],"#493d32",8)
	_line(k+Vector3(-.065,.343,.003),k+Vector3(.05,.347,.011),.02,"#a77548",8)
	_stroke([k+Vector3(.104,.095,.018),k+Vector3(.163,.127,.017),k+Vector3(.202,.186,.018),k+Vector3(.228,.188,.021)],[.046,.036,.021,.025],"#a1bbab",12)
	for i in 8:
		var a:float=-.82+i*.22
		_oval(k+Vector3(.14*sin(a),.051+.007*sin(i*1.8),.125*cos(a)),Vector3(.006+i%3*.004,.004,.003),"#67695c",8,4)
	# Cloth-bound tally ledger with writing lines and dog-ear, plus two spare cells.
	_box(Vector3(.44,.996,.50),Vector3(.40,.029,.27),"#734a3e")
	_box(Vector3(.44,1.017,.50),Vector3(.39,.014,.258),"#ead6a9")
	_box(Vector3(.44,1.026,.50),Vector3(.014,.004,.252),"#a17e58")
	for c in 2:
		for j in 5:
			var xx:=.26+c*.204; var zz:=.418+j*.036
			_box(Vector3(xx+.075,1.026,zz),Vector3(.13-j%2*.032,.003,.004),"#977d59")
	for x:float in [.83,.91]:
		_profile(Vector3(x,.986,.50),[[0,.031,.031,0],[.10,.031,.031,0]],"#c69356",10)
		_profile(Vector3(x,.986,.50),[[.098,.031,.031,0],[.14,.031,.031,0],[.142,.013,.013,0],[.148,.011,.011,0]],"#566763",10)
	# Folded pandan parcels hanging on their own twine; do not cover Mali's silhouette.
	for i in 3:
		var x:=.73+i*.117; var y:=1.84+(i%2)*.10
		_line(Vector3(x,2.406,.14),Vector3(x,y+.09,.14),.005,"#b39b69",5)
		_profile(Vector3(x,y,.14),[[-.091,.018,.013,0],[-.071,.078,.056,0],[-.01,.074,.055,0],[.080,.033,.025,0],[.11,.005,.005,0]],["#647b4d","#7c8c58","#62764b"][i],4)
		_line(Vector3(x,y-.079,.153),Vector3(x,y+.076,.167),.005,"#c2af79",5)
		for off:float in [-.026,.028]:
			_line(Vector3(x-.046,y+off,.164),Vector3(x+.05,y+off+.011,.161),.004,"#c9b477",5)
	# Her old striped tea towel hangs over the rail, with a softly staggered lower edge.
	for i in 9:
		var xa:= -.89+i*.026; var xb:=xa+.026
		var ya:=.735+.025*cos(i*.60); var yb:=.735+.025*cos((i+1)*.60)
		var za:=.797+.013*sin(i*.90); var zb:=.797+.013*sin((i+1)*.90)
		var dye:String=["#c1b2a0","#d3bd9d","#677f75","#c8b69a","#b8a88d","#a45c4e","#cfb998","#c7b598","#ad9e87"][i]
		_quad(Vector3(xa,ya,za),Vector3(xb,yb,zb),Vector3(xb,.978,.783),Vector3(xa,.978,.783),dye)
		_quad(Vector3(xa,.978,.783),Vector3(xb,.978,.783),Vector3(xb,.983,.657),Vector3(xa,.983,.657),dye)
	# Two jasmine and marigold strings on the left post. Multi-lobed blossoms, tied with a thread loop.
	for strand in 2:
		var x:float=-.925+strand*.125; var yy:=2.035+strand*.057
		_line(Vector3(x,2.407,.11),Vector3(x,yy+.073,.11),.004,"#9e885a",5)
		for i in 7:
			var yc:=yy-i*.037; var xc:=x+.011*sin(i*.73+strand)
			for j in 4:
				var ang:=TAU*j/4.+i*.45
				_oval(Vector3(xc+.018*cos(ang),yc+.009*sin(ang),.11+.013*sin(ang)),Vector3(.016,.023,.014),"#e1d4b0" if i<4 else "#d39538",6,4)
		_profile(Vector3(x,yy-.26,.11),[[0,.005,.005,0],[.028,.027,.019,0],[.043,.014,.013,0]],"#ae643a",7)
	# Splayed palm-sugar bowl, one fresh ginger hand and fresh-cut ochre cross-sections.
	_profile(Vector3(-.304,.987,.48),[[0,.048,.042,0],[.013,.067,.053,0],[.052,.092,.078,0],[.064,.093,.079,0],[.067,.084,.071,0]],"#886345",16)
	_oval(Vector3(-.301,1.045,.48),Vector3(.081,.018,.062),"#a77a49")
	_stroke([Vector3(-.349,1.063,.484),Vector3(-.321,1.086,.487),Vector3(-.293,1.075,.49),Vector3(-.268,1.084,.48)],[.009,.021,.015,.012],"#c89752",8)
	_stroke([Vector3(-.32,1.087,.483),Vector3(-.313,1.099,.502),Vector3(-.305,1.103,.516)],[.015,.011,.008],"#d1a165",7)
	_end(self,"TeakIceCounter")

func _build_mali() -> void:
	_chest=_joint(self,Vector3(0,1.12,-.12),"Mali")
	_head=_joint(_chest,Vector3(0,.36,0),"MaliFace")
	_wrist=_joint(_chest,Vector3(-.223,.185,.018),"GreetingArm")
	_begin()
	# Fitted blouse with rounded shoulders rather than a sphere and painted-on arms.
	_profile(Vector3.ZERO,[[-.35,.204,.133,0],[-.19,.234,.158,-.006],[-.055,.217,.155,0],[.055,.243,.182,.008],[.158,.273,.169,.003],[.214,.233,.132,-.003],[.255,.109,.096,.009],[.249,.064,.058,.012]],"#994f53",26)
	_profile(Vector3(0,.225,0),[[0,.081,.074,.023],[.053,.079,.067,.021],[.097,.091,.075,.012],[.146,.103,.091,0]],"#ad7655",18)
	# Curved neckline at the base of her throat, with a tiny pearl closure on one side.
	_stroke([Vector3(-.139,.221,.10),Vector3(-.094,.216,.129),Vector3(-.038,.192,.153),Vector3(.021,.184,.161),Vector3(.067,.197,.15),Vector3(.106,.218,.122)],[.006,.006,.007,.007,.006,.004],"#be7870",8)
	_oval(Vector3(.055,.194,.157),Vector3(.008,.008,.004),"#e9c495",8,4)
	# Five-sided indigo bib with a curved, folded pocket and contrasting selvedge.
	for i in 10:
		var a:=float(i)/10.; var b:=float(i+1)/10.
		var xl:=lerpf(-.187,.187,a); var xr:=lerpf(-.187,.187,b)
		var zl:=.193-.040*pow(absf(2*a-1),2); var zr:=.193-.040*pow(absf(2*b-1),2)
		_quad(Vector3(xl,-.24,zl-.025),Vector3(xr,-.24,zr-.025),Vector3(xr*.77,.173,zr+.006),Vector3(xl*.77,.173,zl+.006),"#304e52")
	for s:float in [-1,1]:
		_stroke([Vector3(s*.156,-.24,.159),Vector3(s*.145,-.046,.183),Vector3(s*.128,.167,.169),Vector3(s*.146,.218,.11),Vector3(s*.15,.237,.041),Vector3(s*.148,.228,-.046)],[.009,.009,.012,.014,.015,.013],"#bf9678",7)
		_stroke([Vector3(s*.04,.221,.111),Vector3(s*.096,.19,.122),Vector3(s*.126,.221,.084)],[.004,.006,.002],"#c58076")
		# Draw the batik motif as wax-resist leaves, not generic noise or a checker pattern.
		for j in 3:
			var yy:float=.033+j*.045
			var xx:float=s*(.177+j%2*.015)
			_stroke([Vector3(xx,yy,.127),Vector3(xx+s*.016,yy+.02,.126),Vector3(xx+s*.024,yy+.025,.127)],[.002,.007,.001],"#d78d80",5)
	# A prominent folk-printed ginger sprig is the vendor's maker's mark. Broad where
	# the eye reads from a few metres, narrow enough to retain the feel of carved wax.
	_stroke([Vector3(-.086,.006,.199),Vector3(-.042,.027,.204),Vector3(-.005,.066,.207),Vector3(.029,.091,.207),Vector3(.061,.129,.20)],[.0025,.003,.003,.003,.001],"#c4ae81",6)
	for i in 4:
		var x:= -.047+i*.023; var y:=.031+i*.022; var zz:=.210
		_stroke([Vector3(x,y,zz),Vector3(x-.019,y+.020,zz),Vector3(x-.035,y+.022,zz-.002)],[.001,.008,.001],"#92a88c",6)
		_stroke([Vector3(x+.003,y+.006,zz),Vector3(x+.025,y+.003,zz),Vector3(x+.04,y+.011,zz-.002)],[.001,.007,.001],"#b6af83",6)
	for i in 4:
		var a:=PI*.15+i*PI*.24
		_stroke([Vector3(.060,.128,.205),Vector3(.061+.010*cos(a),.131+.013*sin(a),.206),Vector3(.061+.024*cos(a),.131+.029*sin(a),.204)],[.002,.007,.001],"#d49b74",6)
	_quad(Vector3(-.098,-.101,.198),Vector3(.106,-.089,.196),Vector3(.101,-.003,.204),Vector3(-.102,-.014,.204),"#45646a")
	_line(Vector3(-.099,-.014,.205),Vector3(.102,-.003,.206),.004,"#d2ad7e")
	for i in 9:
		var x:=i*.020-.084
		_line(Vector3(x,-.035,.205),Vector3(x+.006,-.029,.206),.0018,"#d6ba8a",4)
	_stroke([Vector3(.23,.169,-.013),Vector3(.288,.108,.043),Vector3(.308,.026,.091),Vector3(.31,-.003,.113)],[.07,.101,.087,.066],"#995054",12)
	_stroke([Vector3(.31,.01,.102),Vector3(.314,-.01,.122),Vector3(.315,-.024,.133)],[.073,.071,.065],"#bd7168",12)
	_stroke([Vector3(.315,-.012,.126),Vector3(.323,-.066,.166),Vector3(.301,-.095,.224),Vector3(.277,-.096,.279)],[.058,.054,.044,.036],"#b47d58",12)
	_hand(Vector3(.274,-.097,.284),1)
	_end(_chest,"BatikApronAndHands")
	_begin()
	_stroke([Vector3(0,0,0),Vector3(-.06,-.036,.017),Vector3(-.104,-.092,.042),Vector3(-.12,-.148,.065)],[.059,.093,.09,.073],"#9d5255",12)
	_stroke([Vector3(-.114,-.133,.06),Vector3(-.121,-.149,.067),Vector3(-.124,-.159,.072)],[.077,.075,.068],"#c17a6d",12)
	_stroke([Vector3(-.123,-.143,.069),Vector3(-.15,-.193,.099),Vector3(-.174,-.202,.142),Vector3(-.173,-.193,.185)],[.057,.054,.046,.035],"#ba805a",12)
	_hand(Vector3(-.172,-.193,.192),-1)
	_end(_wrist,"GingerStainedFingertips")
	_build_face()

func _hand(p:Vector3,s:float) -> void:
	_oval(p+Vector3(0,0,.029),Vector3(.043,.027,.052),"#c18b66",14)
	for i in 4:
		var x:=s*(-.026+i*.018)
		var length:float=[.049,.057,.052,.042][i]
		var endp:=p+Vector3(x+s*(i-1.5)*.002,-.015,.064+length)
		_stroke([p+Vector3(x,.003,.055),p+Vector3(x,.002,.067),p+Vector3(x,-.007,.06+length*.66),endp],[.011,.011,.009,.0055],"#c58f68",8)
		_oval(endp+Vector3(0,.004,-.004),Vector3(.0046,.002,.006),"#dba281",8,4)
	_stroke([p+Vector3(-s*.027,-.001,.007),p+Vector3(-s*.050,-.001,.033),p+Vector3(-s*.056,-.01,.061)],[.017,.015,.008],"#c58f68",9)

func _build_face() -> void:
	_begin()
	# Individual jaw, cheek, brow and temple cross sections; forward offsets shape her profile.
	_profile(Vector3.ZERO,[[-.066,.009,.015,.052],[-.05,.073,.069,.044],[-.026,.112,.095,.03],[.025,.143,.12,.021],[.094,.171,.143,.012],[.153,.181,.155,.006],[.218,.176,.151,.002],[.273,.17,.142,-.001],[.323,.154,.131,-.013],[.362,.107,.10,-.016],[.381,.008,.016,-.018]],"#c88e68",32)
	for s:float in [-1,1]:
		var asym:=.004 if s<0 else -.003
		# Outer pinna, concha and hand-hammered gold hoops.
		_oval(Vector3(s*.173,.108,.005),Vector3(.034,.053,.033),"#bd805b",14)
		_oval(Vector3(s*.184,.114,.034),Vector3(.012,.026,.007),"#905b47",10)
		var hoop:Array=[]; var widths:Array=[]
		for j in 13:
			var t:=TAU*j/12.
			hoop.append(Vector3(s*(.178+.011*sin(t)),.066+.018*cos(t),.037)); widths.append(.0035)
		_stroke(hoop,widths,"#d5ab64",6)
		# Almond eye, upper waterline, separate lower lids and irises; inset distances
		# follow the cheek curvature rather than sticking eyes on the sides of the skull.
		var ex:=s*.075; var ey:=.164+asym; var ez:=.147
		_oval(Vector3(ex,ey,ez),Vector3(.037,.013,.013),"#d9bda0",16)
		_oval(Vector3(ex-.002,ey+.001,ez+.012),Vector3(.011,.011,.0035),"#43342d",12)
		_oval(Vector3(ex-.003,ey+.004,ez+.015),Vector3(.0026,.0026,.0016),"#f5ddb0",8,4)
		_stroke([Vector3(s*.033,ey+.000,.157),Vector3(s*.055,ey+.012,.163),Vector3(s*.077,ey+.015,.16),Vector3(s*.095,ey+.013,.153),Vector3(s*.115,ey+.005,.134)],[.0016,.0035,.0042,.0037,.0015],"#614439",7)
		_stroke([Vector3(s*.043,ey-.003,.155),Vector3(s*.069,ey-.011,.161),Vector3(s*.087,ey-.011,.153),Vector3(s*.111,ey+.001,.137)],[.001,.0027,.0025,.001],"#a76d50")
		_stroke([Vector3(s*.033,ey+.039,.152),Vector3(s*.057,ey+.046,.153),Vector3(s*.083,ey+.045,.143),Vector3(s*.106,ey+.04,.132),Vector3(s*.124,ey+.033,.116)],[.003,.007,.007,.004,.001],"#544238",8)
		_stroke([Vector3(s*.064,ey-.028,.153),Vector3(s*.087,ey-.03,.148),Vector3(s*.111,ey-.023,.134)],[.0013,.0020,.0008],"#ac785a",6)
		_stroke([Vector3(s*.113,ey+.005,.135),Vector3(s*.128,ey+.013,.124),Vector3(s*.139,ey+.015,.112)],[.001,.0016,.0007],"#9c6a51",5)
		_stroke([Vector3(s*.038,.081,.151),Vector3(s*.054,.065,.148),Vector3(s*.061,.045,.141)],[.001,.0025,.001],"#ad7758",5)
	# Sculpted nasal bridge, domed tip, asymmetric wings & nostril crescents.
	_profile(Vector3.ZERO,[[.082,.011,.013,.157],[.086,.024,.018,.161],[.097,.027,.023,.167],[.111,.026,.026,.17],[.136,.017,.02,.163],[.173,.013,.012,.153],[.193,.009,.006,.149]],"#c88e66",16)
	for s:float in [-1,1]:
		_oval(Vector3(s*.022,.098,.163),Vector3(.014,.012,.014),"#c18762",12)
		_stroke([Vector3(s*.012,.088,.174),Vector3(s*.02,.091,.177),Vector3(s*.026,.09,.172)],[.0014,.0028,.0011],"#79503c")
	_stroke([Vector3(-.053,.043,.135),Vector3(-.033,.044,.147),Vector3(-.011,.048,.151),Vector3(.001,.046,.152),Vector3(.012,.049,.152),Vector3(.034,.046,.146),Vector3(.051,.05,.135)],[.001,.004,.005,.004,.005,.0038,.001],"#926153",7)
	_stroke([Vector3(-.043,.043,.142),Vector3(-.02,.039,.151),Vector3(.004,.037,.153),Vector3(.023,.04,.15),Vector3(.044,.046,.139)],[.001,.0046,.005,.004,.001],"#bd8070",7)
	_oval(Vector3(-.102,.084,.129),Vector3(.004,.0035,.002),"#82533c",8,4)
	# Side-parted hair: fitted swept sections, side wisps and an actual low knotted bun.
	_profile(Vector3.ZERO,[[.211,.114,.082,-.061],[.243,.169,.124,-.03],[.277,.177,.150,-.012],[.32,.167,.139,-.016],[.363,.141,.12,-.019],[.391,.092,.081,-.023],[.403,.006,.006,-.025]],"#494642",26)
	for s:float in [-1,1]:
		_stroke([Vector3(s*.158,.291,.026),Vector3(s*.17,.239,.032),Vector3(s*.171,.2,.035),Vector3(s*.168,.159,.039)],[.027,.028,.017,.003],"#4a4944",9)
	for i in 14:
		var t:=i/13.
		var strand:String=["#666261","#73706a","#555653","#858078","#55534e"][i%5]
		_stroke([Vector3(-.055+.041*t,.377+.009*t,.037),Vector3(-.018+.06*t,.35+.02*t,.091),Vector3(.045+.052*t,.303+.038*t,.125-.017*t),Vector3(.103+.038*t,.278+.029*t,.103-.019*t),Vector3(.153+.012*t,.251+.026*t,.066-.018*t)],[.002,.006,.007,.005,.0015],strand,6)
		_stroke([Vector3(-.052+.02*t,.375-.004*t,.038),Vector3(-.103-.022*t,.327+.015*t,.087),Vector3(-.144-.018*t,.279+.021*t,.081-.02*t),Vector3(-.165-.006*t,.229+.023*t,.043-.009*t)],[.002,.005,.005,.001],strand,6)
	# Broad silvered waves traverse the crown (tips taper, roots overlap at the part).
	for i in 8:
		var t:=i/7.
		_stroke([Vector3(-.051+.009*t,.384+.005*t,.051),Vector3(-.022+.015*t,.372+.005*t,.098),Vector3(.019+.03*t,.348+.008*t,.13),Vector3(.058+.044*t,.32+.011*t,.145-.015*t),Vector3(.097+.037*t,.29+.014*t,.122-.017*t),Vector3(.143+.013*t,.259+.009*t,.082-.013*t)],[.002,.006,.006,.007,.004,.001],["#8a8477","#625e55","#706d62","#57554e"][i%4],6)
		_stroke([Vector3(-.051,.384,.054),Vector3(-.083-.014*t,.365+.007*t,.089),Vector3(-.111-.019*t,.334+.009*t,.109),Vector3(-.141-.013*t,.298+.013*t,.098),Vector3(-.161-.005*t,.267,.073)],[.002,.005,.006,.004,.001],["#827e70","#5d5a51","#736f63","#5d5b52"][i%4],6)
	_oval(Vector3(-.019,.249,-.163),Vector3(.125,.105,.109),"#504d48",18)
	for i in 7:
		var a:=i*TAU/7.
		_stroke([Vector3(cos(a)*.086,.248+sin(a)*.075,-.205),Vector3(cos(a+.45)*.091,.248+sin(a+.45)*.079,-.243),Vector3(cos(a+.86)*.058,.248+sin(a+.86)*.053,-.261)],[.006,.008,.002],"#77746d")
	_line(Vector3(-.151,.228,-.169),Vector3(.118,.31,-.172),.009,"#a78053",8)
	_end(_head,"PortraitMali")

func greet() -> void:
	_hello = 0

func _process(delta: float) -> void:
	_t += delta
	_chest.position.y = 1.12 + sin(_t*1.65)*.005
	_chest.rotation.z=sin(_t*.69)*.007
	_head.rotation.y=sin(_t*.49)*.072
	_head.rotation.x=.014+sin(_t*.91)*.009
	if _hello >= 0:
		_hello += delta
		var phase:=clampf(_hello/1.25,0,1)
		var arc:=sin(PI*phase)
		_wrist.rotation.z=-arc*(1.66+.13*sin(phase*TAU*2))
		_head.rotation.x+=arc*.095
		if phase>=1:
			_hello=-1
			_wrist.rotation.z=0
