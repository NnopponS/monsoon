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

# The kiosk stays a single static mesh. Mali's hand-painted vertices are emitted
# unchanged in the bind pose, but share one four-weight Skeleton3D mesh.
var _brush: StandardMaterial3D
var _skin_brush: ShaderMaterial
var _tool: SurfaceTool
enum {TORSO, ARM_LEFT, ARM_RIGHT, FACE, EYE_LEFT, EYE_RIGHT, BROW_LEFT, BROW_RIGHT, IRIS_LEFT, IRIS_RIGHT}
const COTTON_MAT:=preload("res://assets/merchant/mali_cloth.gdshader")
const WOVEN_SAMPLE:=preload("res://assets/merchant/mali_weave.png")
const CHEST_AT := Vector3(0.,1.12,-.12)
const HEAD_AT := Vector3(0.,.36,0.)
const LEFT_AT := Vector3(-.223,.185,.018)
const RIGHT_AT := Vector3(.23,.169,-.013)
const LEFT_CUFF := Vector3(-.123,-.143,.069)
const LEFT_HAND := Vector3(-.172,-.193,.192)
const RIGHT_CUFF := Vector3(.084,-.179,.135)
const RIGHT_HAND := Vector3(.044,-.266,.297)
var _rig: Skeleton3D
var _bones: Dictionary = {}
var _skinning := false
var _skin_group := TORSO
var _skin_origin := Vector3.ZERO
var _cloth_mask := 0.0
var _reduced := false
var _gaze := 0.0
var _t := 0.0
var _hello := -1.0
var _inks := {}
var _slip_fold:Node3D
var _pending_reply:=""
var _reply:=""
var _reply_elapsed:=-1.
var _welcome_after:=""
var _activity_mix:=0.
var _listen_after_proof:=false
var _proof_line:=""
var _proof_nod:=false
var _notice_elapsed:=-1.
var _regard_depth:=0.
var _regard_side:=0.
var _regard_lid:=0.
var _conversation:=false
var _counter_move:Tween
var _counter_camera:Camera3D
var _counter_port:Viewport
var _counter_kind:=""
var _counter_compact:=false
var _counter_reduced:=false
var _counter_reframe_queued:=false
const COUNTER_FACE := Vector3(0.,1.64,.039)
const COUNTER_LEDGER := Vector3(.44,1.033,.50)


func _ready() -> void:
	_brush = StandardMaterial3D.new()
	_brush.vertex_color_use_as_albedo = true
	_brush.vertex_color_is_srgb = true
	_brush.roughness = .96
	_brush.metallic_specular = .18
	_skin_brush=ShaderMaterial.new()
	_skin_brush.shader=COTTON_MAT
	_skin_brush.set_shader_parameter("woven_cotton",WOVEN_SAMPLE)
	_build_kiosk()
	_make_rig()
	_build_mali()
	_make_receipt()
	if OS.has_feature("web"):
		var browser=JavaScriptBridge.get_interface("window")
		if browser!=null: _reduced=bool(browser.matchMedia("(prefers-reduced-motion: reduce)").matches)

func _bone(label: String, parent: String, at: Vector3) -> void:
	var index:=_rig.get_bone_count()
	_rig.add_bone(label)
	if not parent.is_empty(): _rig.set_bone_parent(index,int(_bones[parent]))
	_rig.set_bone_rest(index,Transform3D(Basis.IDENTITY,at))
	_bones[label]=index

func _make_rig() -> void:
	_rig=Skeleton3D.new()
	_rig.name="MaliSkeleton"
	add_child(_rig)
	_bone("Hips","",CHEST_AT-Vector3.UP*.34)
	_bone("Chest","Hips",Vector3.UP*.34)
	_bone("Head","Chest",HEAD_AT)
	_bone("Jaw","Head",Vector3(0.,.070,.107))
	_bone("UpperArm.L","Chest",LEFT_AT)
	_bone("Forearm.L","UpperArm.L",LEFT_CUFF)
	_bone("Hand.L","Forearm.L",LEFT_HAND-LEFT_CUFF)
	_bone("UpperArm.R","Chest",RIGHT_AT)
	_bone("Forearm.R","UpperArm.R",RIGHT_CUFF)
	_bone("Hand.R","Forearm.R",RIGHT_HAND-RIGHT_CUFF)
	_bone("Eyes.L","Head",Vector3(-.075,.168,.147))
	_bone("Eyes.R","Head",Vector3(.075,.161,.147))
	_bone("Iris.L","Eyes.L",Vector3(0.,0.,.011))
	_bone("Iris.R","Eyes.R",Vector3(0.,0.,.011))
	_bone("Brow.L","Head",Vector3(-.075,.211,.150))
	_bone("Brow.R","Head",Vector3(.075,.206,.150))
	_rig.reset_bone_poses()

func _group(group: int, origin: Vector3) -> void:
	_skin_group=group
	_skin_origin=origin

func _bind4(a: String,b: String,c: String,d: String,wa: float,wb: float,wc: float,wd: float) -> void:
	_tool.set_bones(PackedInt32Array([_bones[a],_bones[b],_bones[c],_bones[d]]))
	_tool.set_weights(PackedFloat32Array([wa,wb,wc,wd]))

func _bind2(a: String,b: String,amount: float) -> void:
	_bind4(a,b,a,a,1.-amount,amount,0.,0.)

func _bind_arm(point: Vector3,left: bool) -> void:
	var cuff:=LEFT_CUFF if left else RIGHT_CUFF
	var hand:=LEFT_HAND if left else RIGHT_HAND
	var p:=point if left else point-RIGHT_AT
	var axis:Vector3=(hand-cuff).normalized()
	var above_shoulder:=smoothstep(-.026,.083,p.dot(cuff.normalized()))
	var past_cuff:=smoothstep(-.049,.064,(p-cuff).dot(axis))
	var past_wrist:=smoothstep(-.046,.052,(p-hand).dot(axis))
	var suffix:=".L" if left else ".R"
	_bind4("Chest","UpperArm"+suffix,"Forearm"+suffix,"Hand"+suffix,
		1.-above_shoulder,above_shoulder*(1.-past_cuff),
		above_shoulder*past_cuff*(1.-past_wrist),above_shoulder*past_cuff*past_wrist)

func _bind_vertex(p: Vector3) -> void:
	match _skin_group:
		TORSO: _bind2("Hips","Chest",smoothstep(-.34,-.03,p.y))
		ARM_LEFT: _bind_arm(p,true)
		ARM_RIGHT: _bind_arm(p,false)
		FACE:
			var chin:float=(1.-smoothstep(.036,.092,p.y))*smoothstep(.066,.128,p.z)
			_bind2("Head","Jaw",chin)
		EYE_LEFT: _bind2("Head","Eyes.L",1.)
		EYE_RIGHT: _bind2("Head","Eyes.R",1.)
		BROW_LEFT: _bind2("Head","Brow.L",1.)
		BROW_RIGHT: _bind2("Head","Brow.R",1.)
		IRIS_LEFT: _bind2("Head","Iris.L",1.)
		IRIS_RIGHT: _bind2("Head","Iris.R",1.)

func _finish_mali() -> void:
	var skin:=Skin.new()
	for i in _rig.get_bone_count():
		var inverse_rest:=_rig.get_bone_global_rest(i).affine_inverse()
		skin.add_bind(i,inverse_rest)
	_tool.index()
	var n:=MeshInstance3D.new()
	n.name="MaliSkinnedPortrait"
	n.mesh=_tool.commit()
	n.skin=skin
	add_child(n)
	n.skeleton=n.get_path_to(_rig)
	# The greeting extends beyond the rest mesh; keep it in frustum at the edges.
	n.extra_cull_margin=.38
	_skinning=false

func _begin(with_skin: bool=false) -> void:
	_tool = SurfaceTool.new()
	if with_skin: _tool.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_material(_skin_brush if with_skin else _brush)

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
	_tool.set_normal(normal)
	_tool.set_color(ink)
	if _skinning:
		_bind_vertex(point)
		var p:=point+_skin_origin
		_tool.set_uv(Vector2(p.x+p.z*.20,p.y+p.z*.15)*12.4)
		_tool.set_uv2(Vector2(_cloth_mask,0.))
		_tool.add_vertex(p)
	else:
		_tool.add_vertex(point)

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
func _profile(origin: Vector3, rows: Array, ink: String, seg:int=18, tone_domain: String="") -> void:
	var verts:Array=[]; var normals:Array=[]; var tones:Array=[]; var col:=_ink(ink)
	for i in rows.size():
		var row:Array=rows[i]; var lo:Array=rows[maxi(0,i-1)]; var hi:Array=rows[mini(rows.size()-1,i+1)]
		var ring:Array=[]; var norm:Array=[]; var colors:Array=[]
		for j in seg:
			var ang:=TAU*j/seg
			var sn:=sin(ang); var cs:=cos(ang)
			var cox:=float(row[4]) if row.size()>4 else 0.
			var local:=Vector3(cox+float(row[1])*sn,row[0],float(row[3])+float(row[2])*cs)
			ring.append(origin+local)
			colors.append(_portrait_tone(local,col,tone_domain))
			var dh:=maxf(.0001,float(hi[0])-float(lo[0]))
			var tangent:=Vector3(float(row[1])*cs,0,-float(row[2])*sn)
			var dx:float=(float(hi[4]) if hi.size()>4 else 0.)-(float(lo[4]) if lo.size()>4 else 0.)
			var slope:=Vector3((float(hi[1])-float(lo[1]))*sn+dx,dh,(float(hi[2])-float(lo[2]))*cs+float(hi[3])-float(lo[3]))
			norm.append(tangent.cross(slope).normalized())
		verts.append(ring); normals.append(norm); tones.append(colors)
	for i in rows.size()-1:
		for j in seg:
			var k:=(j+1)%seg
			_v(verts[i][j],normals[i][j],tones[i][j]); _v(verts[i+1][k],normals[i+1][k],tones[i+1][k]); _v(verts[i][k],normals[i][k],tones[i][k])
			_v(verts[i][j],normals[i][j],tones[i][j]); _v(verts[i+1][j],normals[i+1][j],tones[i+1][j]); _v(verts[i+1][k],normals[i+1][k],tones[i+1][k])

func _portrait_tone(point: Vector3, base: Color, domain: String) -> Color:
	if domain=="face":
		# Transparent-looking hand-painted glaze over the cheek volume, not flat makeup stamps.
		var warmth:=exp(-pow((absf(point.x)-.103)/.061,2.)-pow((point.y-.099)/.064,2.))*smoothstep(.044,.147,point.z)
		var jaw:=1.-smoothstep(-.057,.069,point.y)
		return base.lerp(Color("#bd795f"),warmth*.40).lerp(Color("#a97057"),jaw*.18)
	if domain=="blouse":
		var crease:=pow(absf(sin(point.x*13.+point.y*3.2)),4.)
		return base.lerp(Color("#783a46"),crease*.13).lerp(Color("#b76667"),smoothstep(.035,.223,point.y)*.21)
	return base

func _limited_slope(x: float,y: float) -> float:
	# Monotone Hermite interpolation preserves the likeness landmarks and
	# never creates an extra chin/sleeve bulge between hand-authored rows.
	if x*y<=0.: return 0.
	return 2.*x*y/(x+y)

func _silhouette_spline(origin: Vector3, rows: Array, ink: String, seg: int, subdivisions: int, domain: String="") -> void:
	var dense:Array=[]
	for i in range(rows.size()-1):
		var a:Array=rows[i];var b:Array=rows[i+1]
		var prev:Array=rows[maxi(0,i-1)];var next:Array=rows[mini(rows.size()-1,i+2)]
		var span:float=float(b[0])-float(a[0])
		for n in subdivisions:
			var u:=float(n)/float(subdivisions);var u2:=u*u;var u3:=u2*u
			var row:Array=[lerpf(float(a[0]),float(b[0]),u)]
			for k in range(1,5):
				var fa:=float(a[k]) if a.size()>k else 0.
				var fb:=float(b[k]) if b.size()>k else 0.
				var fp:=float(prev[k]) if prev.size()>k else 0.
				var fn:=float(next[k]) if next.size()>k else 0.
				var middle:float=(fb-fa)/maxf(span,.0001)
				var left:float=(fa-fp)/maxf(float(a[0])-float(prev[0]),.0001)
				var right:float=(fn-fb)/maxf(float(next[0])-float(b[0]),.0001)
				var m0:=middle if i==0 else _limited_slope(left,middle)
				var m1:=middle if i==rows.size()-2 else _limited_slope(middle,right)
				var smooth:float=(2.*u3-3.*u2+1.)*fa+(u3-2.*u2+u)*m0*span+(-2.*u3+3.*u2)*fb+(u3-u2)*m1*span
				row.append(maxf(smooth,.0001) if k<=2 else smooth)
			dense.append(row)
	dense.append(rows[-1])
	_profile(origin,dense,ink,seg,domain)

func _soft_tube(anchors: Array, radii: Array, ink: String, sides: int=20, sub: int=4, pleats: float=0.) -> void:
	var path:=PackedVector3Array()
	var radius:=PackedFloat32Array()
	for i in range(anchors.size()-1):
		var a:Vector3=anchors[i];var b:Vector3=anchors[i+1]
		var prev:Vector3=anchors[maxi(0,i-1)];var next:Vector3=anchors[mini(anchors.size()-1,i+2)]
		for j in sub:
			var u:=float(j)/sub
			path.append(a.cubic_interpolate(b,prev,next,u))
			var wa:=float(radii[i]);var wb:=float(radii[i+1])
			radius.append(lerpf(wa,wb,smoothstep(0.,1.,u)))
	path.append(anchors[-1]);radius.append(radii[-1])
	var rings:Array=[]
	var x:=Vector3.ZERO
	for i in path.size():
		var t:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var next_x:Vector3=x-t*x.dot(t)
		if next_x.length_squared()<.20: next_x=t.cross(Vector3.UP if absf(t.y)<.91 else Vector3.FORWARD)
		x=next_x.normalized()
		var y:=t.cross(x).normalized()
		var ring:PackedVector3Array=[]
		for j in sides:
			var a:=TAU*j/sides
			var cuff_fold:=sin(a*4. +float(i)*.18)*pleats*sin(PI*float(i)/float(path.size()-1))
			ring.append(path[i]+(x*cos(a)+y*sin(a)*.88)*(radius[i]+cuff_fold))
		rings.append(ring)
	var normals:Array=[]
	for i in rings.size():
		var n:PackedVector3Array=[]
		var ring:PackedVector3Array=rings[i]
		for j in sides:
			var around:=ring[(j+1)%sides]-ring[(j-1+sides)%sides]
			var down:Vector3=rings[mini(i+1,rings.size()-1)][j]-rings[maxi(i-1,0)][j]
			n.append(around.cross(down).normalized())
		normals.append(n)
	var col:=_ink(ink)
	for i in range(rings.size()-1):
		for j in sides:
			var q:=(j+1)%sides
			_v(rings[i][j],normals[i][j],col);_v(rings[i+1][q],normals[i+1][q],col);_v(rings[i][q],normals[i][q],col)
			_v(rings[i][j],normals[i][j],col);_v(rings[i+1][j],normals[i+1][j],col);_v(rings[i+1][q],normals[i+1][q],col)

func _bib_sample(u: float, v: float) -> Vector3:
	var spread:=lerpf(.189,.144,smoothstep(0.,1.,v))
	var x:=spread*u
	var y:=lerpf(-.260,.173,v)+.006*(1.-u*u)*v
	var z:=.194-.039*u*u+lerpf(-.022,.005,v)
	z+=.0035*sin(u*11.+v*6.)*sin(v*PI)*sin((u+1.)*PI*.5)
	return Vector3(x,y,z)

func _bib_vertex(u: float,v: float) -> void:
	var du:=_bib_sample(u+.001,v)-_bib_sample(u-.001,v)
	var dv:=_bib_sample(u,v+.001)-_bib_sample(u,v-.001)
	var nap:=.5+.5*sin(u*16.+v*4.4)
	var dye:=Color("#2f4d55").lerp(Color("#3d5b5e"),nap*.25+.15*v)
	_v(_bib_sample(u,v),du.cross(dv).normalized(),dye)

func _draped_apron() -> void:
	for i in 18:
		var u:float=-1.+2.*i/18.;var q:float=-1.+2.*(i+1)/18.
		for j in 16:
			var v:=float(j)/16.;var w:=float(j+1)/16.
			_bib_vertex(u,v);_bib_vertex(q,w);_bib_vertex(q,v)
			_bib_vertex(u,v);_bib_vertex(u,w);_bib_vertex(q,w)
	for sign_x:float in [-1.,1.]:
		var selvedge:Array=[];var widths:Array=[]
		for j in range(11):
			var p:=_bib_sample(sign_x*.979,float(j)/10.)
			selvedge.append(p+Vector3(0.,0.,.0025));widths.append(.0035)
		_stroke(selvedge,widths,"#759180",8)
		for needle in 18:
			var u0:=float(needle)/18.
			var a:=_bib_sample(sign_x*.942,u0)+Vector3(0.,0.,.0029)
			var b:=_bib_sample(sign_x*.918,u0+.028)+Vector3(0.,0.,.0029)
			_line(a,b,.00145,"#a7a38a",6)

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
	_begin(true)
	_skinning=true
	_cloth_mask=1.0
	_group(TORSO,CHEST_AT)
	# Fitted blouse with rounded shoulders rather than a sphere and painted-on arms.
	_silhouette_spline(Vector3.ZERO,[[-.35,.204,.133,0],[-.19,.234,.158,-.006],[-.055,.217,.155,0],[.062,.246,.181,.008],[.141,.256,.175,.007],[.185,.250,.156,.002],[.223,.216,.128,-.003],[.250,.129,.098,.009],[.267,.070,.059,.012]],"#994f53",40,3,"blouse")
	_cloth_mask=.35
	_silhouette_spline(Vector3(0,.225,0),[[0,.082,.075,.023],[.033,.080,.072,.021],[.069,.086,.070,.017],[.107,.093,.078,.010],[.146,.103,.091,0]],"#ad7655",28,3)
	_cloth_mask=1.0
	# Curved neckline at the base of her throat, with a tiny pearl closure on one side.
	_stroke([Vector3(-.139,.221,.10),Vector3(-.094,.216,.129),Vector3(-.038,.192,.153),Vector3(.021,.184,.161),Vector3(.067,.197,.15),Vector3(.106,.218,.122)],[.006,.006,.007,.007,.006,.004],"#be7870",8)
	_oval(Vector3(.055,.194,.157),Vector3(.008,.008,.004),"#e9c495",8,4)
	# Rounded fabric drape with a fine edge binding in the same indigo apron.
	_draped_apron()
	for s:float in [-1,1]:
		_stroke([Vector3(s*.156,-.24,.159),Vector3(s*.145,-.046,.183),Vector3(s*.128,.167,.169),Vector3(s*.146,.218,.11),Vector3(s*.15,.237,.041),Vector3(s*.148,.228,-.046)],[.009,.009,.012,.014,.015,.013],"#bf9678",7)
		_stroke([Vector3(s*.04,.221,.111),Vector3(s*.096,.19,.122),Vector3(s*.126,.221,.084)],[.004,.006,.002],"#c58076")
		# Draw the batik motif as wax-resist leaves, not generic noise or a checker pattern.
		for j in 3:
			var yy:float=.033+j*.045
			var xx:float=s*(.177+j%2*.015)
			_stroke([Vector3(xx,yy,.127),Vector3(xx+s*.016,yy+.02,.126),Vector3(xx+s*.024,yy+.025,.127)],[.002,.007,.001],"#d78d80",5)
	_market_towel()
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
	for j in 14:
		var u:float=float(j)/14.;var v:float=float(j+1)/14.
		var x:=lerpf(-.100,.105,u);var q:=lerpf(-.100,.105,v)
		var b0:=.006*sin(PI*u);var b1:=.006*sin(PI*v)
		_quad(Vector3(x,-.102+.015*u,.193+b0),Vector3(q,-.102+.015*v,.193+b1),Vector3(q,-.017+.013*v,.207+b1),Vector3(x,-.017+.013*u,.207+b0),"#45646a")
	_soft_tube([Vector3(-.100,-.017,.207),Vector3(-.05,-.015,.213),Vector3(0,-.011,.214),Vector3(.055,-.007,.212),Vector3(.105,-.004,.207)],[.0033,.0036,.0035,.0035,.0033],"#bda884",10,3)
	for i in 9:
		var x:=i*.020-.084
		_line(Vector3(x,-.035,.205),Vector3(x+.006,-.029,.206),.0018,"#d6ba8a",4)
	_group(ARM_RIGHT,CHEST_AT)
	_soft_tube([Vector3(.224,.174,-.020),Vector3(.261,.146,.015),Vector3(.282,.120,.037),Vector3(.305,.067,.072),Vector3(.31,.024,.097),Vector3(.311,-.013,.120)],[.059,.084,.092,.090,.080,.067],"#995054",24,4,.0035)
	_soft_tube([Vector3(.310,.006,.107),Vector3(.313,-.003,.116),Vector3(.315,-.014,.125),Vector3(.316,-.023,.133)],[.071,.073,.070,.065],"#b66c68",24,3,.0016)
	_cloth_mask=.35
	_soft_tube([Vector3(.315,-.012,.126),Vector3(.322,-.044,.149),Vector3(.320,-.072,.178),Vector3(.301,-.090,.220),Vector3(.277,-.096,.279)],[.059,.057,.052,.043,.035],"#b7805f",24,4)
	_hand(Vector3(.274,-.097,.284),1)
	_group(ARM_LEFT,CHEST_AT+LEFT_AT)
	_cloth_mask=1.0
	_soft_tube([Vector3(.012,.015,-.012),Vector3(-.032,-.012,.009),Vector3(-.067,-.053,.023),Vector3(-.095,-.094,.039),Vector3(-.114,-.128,.056),Vector3(-.123,-.153,.069)],[.056,.075,.090,.092,.083,.070],"#995054",24,4,.004)
	_soft_tube([Vector3(-.112,-.127,.055),Vector3(-.119,-.138,.061),Vector3(-.124,-.150,.068),Vector3(-.126,-.161,.074)],[.073,.076,.073,.067],"#b66c68",24,3,.0016)
	_cloth_mask=.35
	_soft_tube([Vector3(-.123,-.143,.069),Vector3(-.136,-.172,.083),Vector3(-.155,-.192,.108),Vector3(-.170,-.198,.144),Vector3(-.173,-.193,.185)],[.057,.055,.051,.044,.035],"#ba815f",24,4)
	_hand(Vector3(-.172,-.193,.192),-1)
	_build_face()
	_finish_mali()

## A checked market towel loops over Mali's shoulder. The warp and weft
## are cut into the same skinned surface; no decal layers or transparent passes.
func _market_towel()->void:
	var path:=[Vector3(-.173,.142,-.150),Vector3(-.170,.193,-.134),Vector3(-.168,.234,-.081),Vector3(-.169,.251,-.010),Vector3(-.180,.233,.061),Vector3(-.187,.198,.119),Vector3(-.182,.133,.165),Vector3(-.177,.066,.189),Vector3(-.162,-.010,.197),Vector3(-.153,-.074,.209),Vector3(-.147,-.120,.201)]
	var widths:=[.045,.046,.048,.051,.053,.052,.056,.058,.058,.057,.056]
	var cols:=[]
	for j in path.size():
		var row:=[]
		for i in 11:
			var u:=i/10.
			var centre:Vector3=path[j];centre.x=absf(centre.x)
			var q:Vector3=centre+Vector3((u-.5)*2.*float(widths[j]),-.007*sin(u*PI),.006*sin(3.8*PI*u+j*.24))
			if j==path.size()-1:q.y+=.009*cos(u*PI*2.)
			row.append(q)
		cols.append(row)
	for j in range(path.size()-1):
		for i in 10:
			var ink:bool=i in [1,4,5,8]
			var band:bool=j in [2,6,9]
			var dye:="#704432" if ink and band else ("#b26a4e" if ink else ("#bda27a" if band else "#e1c89d"))
			_quad(cols[j][i],cols[j+1][i],cols[j+1][i+1],cols[j][i+1],dye)
	for i in 11:
		var tip:Vector3=cols[-1][i]
		_line(tip,tip+Vector3(.001*(i%3-1),-.018-.004*(i%2),.0015),.0018,"#d5bc92",5)

func _hand(p:Vector3,s:float) -> void:
	_oval(p+Vector3(0,0,.029),Vector3(.042,.027,.052),"#c18b66",22,10)
	for i in 4:
		var x:=s*(-.026+i*.018)
		var length:float=[.049,.057,.052,.042][i]
		var endp:=p+Vector3(x+s*(i-1.5)*.002,-.015,.064+length)
		_stroke([p+Vector3(x,.003,.055),p+Vector3(x,.002,.067),p+Vector3(x,-.007,.06+length*.66),endp],[.011,.011,.009,.0055],"#c58f68",14)
		_oval(endp+Vector3(0,.004,-.004),Vector3(.0046,.002,.006),"#dba281",8,4)
	_stroke([p+Vector3(-s*.027,-.001,.007),p+Vector3(-s*.050,-.001,.033),p+Vector3(-s*.056,-.01,.061)],[.017,.015,.008],"#c58f68",9)

func _build_face() -> void:
	_cloth_mask=.35
	_group(FACE,CHEST_AT+HEAD_AT)
	# Individual jaw, cheek, brow and temple cross sections; forward offsets shape her profile.
	_silhouette_spline(Vector3.ZERO,[[-.066,.009,.014,.053],[-.058,.043,.043,.049],[-.046,.079,.071,.041],[-.022,.113,.098,.030],[.014,.138,.115,.021],[.061,.159,.133,.016],[.109,.173,.146,.011],[.154,.180,.154,.006],[.208,.177,.151,.002],[.273,.170,.142,-.001],[.323,.154,.131,-.013],[.362,.107,.10,-.016],[.381,.008,.016,-.018]],"#cb916c",52,4,"face")
	for s:float in [-1,1]:
		var asym:=.004 if s<0 else -.003
		_group(FACE,CHEST_AT+HEAD_AT)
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
		_group(EYE_LEFT if s<0 else EYE_RIGHT,CHEST_AT+HEAD_AT)
		_oval(Vector3(ex,ey,ez),Vector3(.037,.013,.013),"#d9bda0",16)
		_group(IRIS_LEFT if s<0 else IRIS_RIGHT,CHEST_AT+HEAD_AT)
		_oval(Vector3(ex-.002,ey+.001,ez+.012),Vector3(.011,.011,.0035),"#43342d",12)
		_oval(Vector3(ex-.003,ey+.004,ez+.015),Vector3(.0026,.0026,.0016),"#f5ddb0",8,4)
		_group(EYE_LEFT if s<0 else EYE_RIGHT,CHEST_AT+HEAD_AT)
		_stroke([Vector3(s*.033,ey+.000,.157),Vector3(s*.055,ey+.012,.163),Vector3(s*.077,ey+.015,.16),Vector3(s*.095,ey+.013,.153),Vector3(s*.115,ey+.005,.134)],[.0016,.0035,.0042,.0037,.0015],"#614439",7)
		_stroke([Vector3(s*.043,ey-.003,.155),Vector3(s*.069,ey-.011,.161),Vector3(s*.087,ey-.011,.153),Vector3(s*.111,ey+.001,.137)],[.001,.0027,.0025,.001],"#a76d50")
		_group(BROW_LEFT if s<0 else BROW_RIGHT,CHEST_AT+HEAD_AT)
		_stroke([Vector3(s*.033,ey+.039,.152),Vector3(s*.057,ey+.046,.153),Vector3(s*.083,ey+.045,.143),Vector3(s*.106,ey+.04,.132),Vector3(s*.124,ey+.033,.116)],[.003,.007,.007,.004,.001],"#544238",8)
		_group(FACE,CHEST_AT+HEAD_AT)
		_stroke([Vector3(s*.064,ey-.028,.153),Vector3(s*.087,ey-.03,.148),Vector3(s*.111,ey-.023,.134)],[.0013,.0020,.0008],"#ac785a",6)
		_stroke([Vector3(s*.113,ey+.005,.135),Vector3(s*.128,ey+.013,.124),Vector3(s*.139,ey+.015,.112)],[.001,.0016,.0007],"#9c6a51",5)
		_stroke([Vector3(s*.038,.081,.151),Vector3(s*.054,.065,.148),Vector3(s*.061,.045,.141)],[.001,.0025,.001],"#ad7758",5)
	# Sculpted nasal bridge, domed tip, asymmetric wings & nostril crescents.
	_silhouette_spline(Vector3.ZERO,[[.082,.011,.011,.156],[.087,.023,.018,.160],[.098,.026,.022,.165],[.109,.024,.024,.168],[.135,.018,.019,.161],[.168,.014,.013,.152],[.193,.009,.008,.148]],"#cb916a",28,3)
	for s:float in [-1,1]:
		_oval(Vector3(s*.022,.098,.163),Vector3(.014,.012,.014),"#c18762",12)
		_stroke([Vector3(s*.012,.088,.174),Vector3(s*.02,.091,.177),Vector3(s*.026,.09,.172)],[.0014,.0028,.0011],"#79503c")
	_stroke([Vector3(-.053,.043,.135),Vector3(-.033,.044,.147),Vector3(-.011,.048,.151),Vector3(.001,.046,.152),Vector3(.012,.049,.152),Vector3(.034,.046,.146),Vector3(.051,.05,.135)],[.001,.004,.005,.004,.005,.0038,.001],"#926153",7)
	_stroke([Vector3(-.043,.043,.142),Vector3(-.02,.039,.151),Vector3(.004,.037,.153),Vector3(.023,.04,.15),Vector3(.044,.046,.139)],[.001,.0046,.005,.004,.001],"#bd8070",7)
	_oval(Vector3(-.102,.084,.129),Vector3(.004,.0035,.002),"#82533c",8,4)
	_cloth_mask=0.
	# Side-parted hair: fitted swept sections, side wisps and an actual low knotted bun.
	_silhouette_spline(Vector3.ZERO,[[.211,.114,.082,-.061],[.235,.157,.116,-.042],[.251,.171,.134,-.028],[.277,.179,.151,-.014],[.32,.168,.143,-.016],[.361,.143,.123,-.019],[.388,.100,.086,-.023],[.403,.008,.009,-.025]],"#4c4945",48,3)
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

# Two thin, scuffed paper halves meet at a real transverse crease. The
# thumb grips one end; the second leaf opens and closes around that crease.
func _paper_corner(x:float,z:float)->Vector3:
	return Vector3(x,.002*cos(x*56.)-.08*x+.012*z,z)
func _paper_sheet(parent:Node3D,folded_half:bool)->void:
	_begin()
	for i in 4:
		var x0:float=-.061+.122*i/4.;var x1:float=x0+.122/4.
		var a:=_paper_corner(x0,0.);var b:=_paper_corner(x1,0.)
		var c:=_paper_corner(x1,.065);var d:=_paper_corner(x0,.065)
		_quad(a,d,c,b,"#c9bb92" if folded_half else "#e8d9b3")
		_quad(b,c,d,a,"#b8ac89")
	# Stamp dots and ledger ruling are actual ink on the paper; no floating label.
	for i in 3:
		var z:=.018+.013*i
		var a:=_paper_corner(-.043,z)+Vector3.UP*.002
		var b:=_paper_corner(.035,z)+Vector3.UP*.002
		_quad(a,a+Vector3.BACK*.0018,b+Vector3.BACK*.0018,b,"#5b7772")
	if folded_half:
		var a:=_paper_corner(-.047,.039)+Vector3.UP*.003
		_quad(a,a+Vector3.BACK*.015,a+Vector3(.015,0,.015),a+Vector3.RIGHT*.015,"#a16154")
	_end(parent,"RicePaper")
func _make_receipt()->void:
	var grip:=BoneAttachment3D.new()
	grip.name="ReceiptGrip"
	_rig.add_child(grip);grip.bone_name="Hand.R"
	var pad:=Node3D.new();pad.name="FoldedSupplierSlip";grip.add_child(pad)
	pad.position=Vector3(-.011,.012,.044);pad.rotation.z=-.13
	_paper_sheet(pad,false)
	_slip_fold=Node3D.new();_slip_fold.name="Crease";pad.add_child(_slip_fold)
	_slip_fold.position=Vector3(0.,0.,.065)
	_paper_sheet(_slip_fold,true)

# Confirmed story choices only. Don't let shopping menus consume the
# acknowledgement before the player can see her again.
func remember_reply(id:String)->void:
	if id not in ["listen","preserve"]:return
	_pending_reply=id;_welcome_after=id

# Safe family of moving placements across one open stall aisle. Stay on the
# continuous lens when the player asks a question; the ledger cut gets its own
# insert that starts on the actual object and returns toward Mali's eyes.
func stage_counter_shot(camera:Camera3D, closer:bool, reduced:bool=false) -> void:
	if not is_instance_valid(camera):return
	var was_current:=is_instance_valid(_counter_camera) and camera==_counter_camera and camera.current
	var next_kind:= "proof" if _listen_after_proof else ("question" if closer else "counter")
	var use_reduced:=reduced or _reduced
	if was_current and _counter_kind==next_kind and use_reduced==_counter_reduced:return
	_drop_counter_camera()
	_counter_camera=camera
	_counter_port=camera.get_viewport()
	_counter_kind=next_kind
	_counter_reduced=use_reduced
	var size0:=_counter_port.get_visible_rect().size
	_counter_compact=size0.x<480. or size0.x/maxf(1.,size0.y)<1.35
	_counter_port.size_changed.connect(_on_counter_viewport)
	_build_counter_rail(was_current)

func _on_counter_viewport() ->void:
	if not is_inside_tree() or _counter_reframe_queued:return
	_counter_reframe_queued=true
	_refit_counter.call_deferred()

func _refit_counter()->void:
	_counter_reframe_queued=false
	if not is_inside_tree() or not is_instance_valid(_counter_camera) or not _counter_camera.is_inside_tree():return
	var size0:=_counter_port.get_visible_rect().size
	_counter_compact=size0.x<480. or size0.x/maxf(1.,size0.y)<1.35
	# Reframe immediately; orientation changes should not replay discovery.
	if _counter_move and _counter_move.is_valid():_counter_move.kill()
	var pos:=_counter_finish()
	_apply_counter_lens(1.,pos,pos,Vector3.ZERO)

func _counter_finish()->Vector3:
	match _counter_kind:
		"question": return Vector3(.65,1.64,.85)
		"proof":return Vector3(.81,1.67,1.05)
		_:return Vector3(1.,1.66,1.40)

func _counter_focus(pos:Vector3)->Vector3:
	# Keep the right rail open on wide layouts. On portrait the face sits in
	# the top third so multiline captions and four 48px replies never cover it.
	var size0:=_counter_port.get_visible_rect().size
	var anchor:=Vector2(.49,.27) if _counter_compact else Vector2(.44,.35)
	var forward:=pos.direction_to(COUNTER_FACE)
	var right:=forward.cross(Vector3.UP).normalized()
	var up:=right.cross(forward).normalized()
	var half_y:=pos.distance_to(COUNTER_FACE)*tan(deg_to_rad(_counter_camera.fov*.5))
	var half_x:=half_y*size0.x/maxf(1.,size0.y)
	return COUNTER_FACE - right*(2.*anchor.x-1.)*half_x - up*(1.-2.*anchor.y)*half_y

func _build_counter_rail(continuous:bool)->void:
	var finish:=_counter_finish()
	var start:=finish+Vector3(.041,.019,.085)
	var old_aim_offset:=Vector3.ZERO
	_counter_camera.keep_aspect=Camera3D.KEEP_HEIGHT
	_counter_camera.fov=54.
	if continuous:
		var prior:=_counter_camera.global_transform
		start=to_local(prior.origin)
		var range0:=start.distance_to(COUNTER_FACE)
		old_aim_offset=to_local(prior.origin-prior.basis.z*range0)-_counter_focus(start)
	elif _counter_kind=="proof":
		old_aim_offset=(COUNTER_LEDGER-COUNTER_FACE)*.18
	if _counter_reduced:
		_apply_counter_lens(1.,finish,finish,Vector3.ZERO)
	elif not continuous:
		_apply_counter_lens(0.,start,finish,old_aim_offset)
	_counter_camera.make_current()
	if _counter_reduced:return
	_counter_move=_counter_camera.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var shot_time:=1.20 if _counter_kind=="proof" else (.74 if continuous else 1.34)
	_counter_move.tween_method(_apply_counter_lens.bind(start,finish,old_aim_offset),0.,1.,shot_time)

func _apply_counter_lens(blend:float,start:Vector3,finish:Vector3,aim_offset:Vector3)->void:
	if not is_inside_tree() or not is_instance_valid(_counter_camera) or not _counter_camera.is_inside_tree():return
	var pos:=start.lerp(finish,blend)
	_counter_camera.global_position=to_global(pos)
	_counter_camera.look_at(to_global(_counter_focus(pos)+aim_offset*(1.-blend)),Vector3.UP)

func _exit_tree()->void:
	_drop_counter_camera()

func _drop_counter_camera()->void:
	if _counter_move and _counter_move.is_valid():_counter_move.kill()
	if is_instance_valid(_counter_port) and _counter_port.size_changed.is_connected(_on_counter_viewport):
		_counter_port.size_changed.disconnect(_on_counter_viewport)
	_counter_camera=null;_counter_port=null;_counter_kind=""

func converse(active:bool)->void:
	_conversation=active
	if not active:_drop_counter_camera()

func notice_evidence(testimony:String="",reaction:String="recognize")->void:
	_listen_after_proof=true
	_proof_line=testimony
	_proof_nod=reaction=="acknowledge"
	_notice_elapsed=0.
	_hello=-1.

func reset_performance()->void:
	_pending_reply="";_welcome_after="";_reply="";_reply_elapsed=-1.;_hello=-1.
	_notice_elapsed=-1.;_listen_after_proof=false;_proof_line="";_proof_nod=false;converse(false)

func leave_counter()->void:
	if _pending_reply.is_empty():return
	_reply=_pending_reply;_pending_reply="";_reply_elapsed=0.;_hello=-1.

func welcome(lang:String,done:int)->String:
	if _listen_after_proof:
		_listen_after_proof=false
		if not _proof_line.is_empty():
			var line:=_proof_line;_proof_line=""
			return line
		return "ตรานี้มาจากท่าฝั่งโน้น ขิม… ยังมีคนอยู่หลังรถเที่ยวสุดท้าย" if lang=="th" else "That stamp came from the far landing. Khim… someone was still there after the last bus."
	if _welcome_after.is_empty():return dialogue(lang,done)
	var reply:=_welcome_after;_welcome_after=""
	if reply=="listen":
		return "ได้ยินอะไรที่ปลายคลอง กลับมาเล่าให้ป้าฟังบ้างนะ" if lang=="th" else "When you get back from the far bank, tell me what you heard."
	return "เล่มนี้ป้าเว้นที่ไว้ให้แล้วนะขิม ไม่ต้องลงชื่อก็ได้" if lang=="th" else "I left a line in the ledger for you, Khim. No name needed."

func greet() -> void:
	_hello = 0.

func _pose(label: String, angles: Vector3, offset: Vector3=Vector3.ZERO, scale: Vector3=Vector3.ONE) -> void:
	var i:=int(_bones[label])
	_rig.set_bone_pose_rotation(i,Quaternion.from_euler(angles))
	_rig.set_bone_pose_position(i,_rig.get_bone_rest(i).origin+offset)
	_rig.set_bone_pose_scale(i,scale)

func _process(delta: float) -> void:
	_t+=delta
	if _notice_elapsed>=0.:
		_notice_elapsed+=delta
		if _notice_elapsed>=2.8:_notice_elapsed=-1.
	if _reply_elapsed>=0.:
		_reply_elapsed+=delta
		if _reply_elapsed>=2.6:_reply_elapsed=-1.;_reply=""
	if _hello>=0.0: _hello+=delta
	var camera:=get_viewport().get_camera_3d()
	var visitor:=Vector3.ZERO
	if is_instance_valid(camera):
		visitor=to_local(camera.global_position)
		if visitor.length_squared()>24.*24.: return
	var gaze_goal:=clampf(atan2(visitor.x,maxf(.1,visitor.z))*.37,-.18,.18) if visitor.z>.3 and visitor.length_squared()<38. else 0.
	_gaze=lerpf(_gaze,gaze_goal,1.-exp(-delta*3.5))
	var vigor:=.40 if _reduced else 1.0
	var breath:=sin(_t*1.62)*vigor
	var motion:=0.
	if _hello>=0.:
		var greet_phase:=clampf(_hello/2.4,0.,1.)
		motion=pow(maxf(0.,sin(PI*greet_phase)),1.75)*vigor
		if greet_phase>=1.: _hello=-1.
	# One compositor owns all bone writes. Customer gestures, gaze and the
	# existing greeting mask the much smaller repeated hand-fold motion.
	var reply_beat:=0. if _reply_elapsed<0. else smoothstep(0.,.58,_reply_elapsed)*(1.-smoothstep(1.46,2.6,_reply_elapsed))
	var listening:=reply_beat*vigor if _reply=="listen" else 0.
	var protecting:=reply_beat*vigor if _reply=="preserve" else 0.
	# A glance drops first to the receipt, then breaks into a small
	# recognition. Emotion is carried in eye direction and an uneven brow,
	# not in repeated lip motion (there is no voiced line).
	var proof_dip:=0. if _notice_elapsed<0. else smoothstep(0.,.34,_notice_elapsed)*(1.-smoothstep(.68,1.03,_notice_elapsed))
	var recognition:=0. if _notice_elapsed<0. else smoothstep(.66,1.19,_notice_elapsed)*(1.-smoothstep(1.82,2.78,_notice_elapsed))
	var nod:=0. if not _proof_nod or _notice_elapsed<0. else smoothstep(1.03,1.37,_notice_elapsed)*(1.-smoothstep(1.46,1.78,_notice_elapsed))*vigor
	var task_gate:=1.-maxf(motion,reply_beat)
	var work_target:=task_gate if not _conversation and _hello<0. and _reply_elapsed<0. and _notice_elapsed<0. else 0.
	_activity_mix=lerpf(_activity_mix,work_target,1.-exp(-delta*4.))
	var clock:=fposmod(_t,6.8)
	var crease:=smoothstep(.65,1.65,clock)*(1.-smoothstep(3.7,4.9,clock))*_activity_mix*vigor
	if is_instance_valid(_slip_fold):
		_slip_fold.rotation.x=-.15-crease*2.32-protecting*2.25
	var lid_phase:=absf(fposmod(_t+1.06,5.4)-2.70)
	var look_down:=clampf(crease*.85+proof_dip*.91,0.,1.)
	var ledger_turn:=proof_dip*signf(COUNTER_LEDGER.x)*.24
	var side_target:=clampf(atan2(visitor.x,maxf(.1,visitor.z))*.7-_gaze-listening*.60,-.55,.55) if visitor.z>.3 and visitor.length_squared()<38. else 0.
	side_target=lerpf(side_target,ledger_turn,proof_dip)
	var eye_speed:=1.-exp(-delta*13.)
	_regard_depth=lerpf(_regard_depth,look_down,eye_speed)
	_regard_side=lerpf(_regard_side,side_target,eye_speed)
	_regard_lid=lerpf(_regard_lid,clampf(recognition*.22-protecting*.14+listening*.045,-.18,.22),eye_speed)
	var open:=clampf(1.-.89*(1.-smoothstep(.018,.112,lid_phase))+_regard_lid*(1.-.5*look_down),.08,1.23)
	_pose("Chest",Vector3(.005*breath,0.,sin(_t*.63)*.006*vigor),Vector3(0.,.0045*breath,0.),Vector3(1.+.005*breath,1.,1.+.016*breath))
	_pose("Head",Vector3(.007*sin(_t*.85)+motion*.073-crease*.115+protecting*.09-proof_dip*.13+recognition*.068+nod*.125,_gaze+sin(_t*.46)*.041-listening*.27+ledger_turn*.30,-motion*.035+protecting*.073))
	_pose("UpperArm.L",Vector3(-motion*.10-listening*.19,-motion*.18+listening*.18,-motion*.77+breath*.010-listening*.36))
	_pose("Forearm.L",Vector3(-motion*.18,0.,-motion*.34))
	_pose("Hand.L",Vector3(-motion*.07,0.,sin(_hello*9.4)*motion*.13))
	_pose("UpperArm.R",Vector3(.002*breath-crease*.05+protecting*.18,.014*motion+crease*.15+protecting*.27,.008*breath+protecting*.11))
	_pose("Forearm.R",Vector3(-.009*breath-crease*.255+protecting*.57,crease*.08-protecting*.49,.009*motion+protecting*.22))
	_pose("Hand.R",Vector3(.016*motion+crease*.115-protecting*.10,crease*.135,crease*.16+protecting*.25))
	_pose("Eyes.L",Vector3.ZERO,Vector3.ZERO,Vector3(1.,open,1.))
	_pose("Eyes.R",Vector3.ZERO,Vector3.ZERO,Vector3(1.,open,1.))
	var iris:=Vector3(_regard_side*.021,-_regard_depth*.006,-absf(_regard_side)*.002)
	_pose("Iris.L",Vector3.ZERO,iris)
	_pose("Iris.R",Vector3.ZERO,iris)
	_pose("Brow.L",Vector3(0.,0.,recognition*.11+protecting*.04),Vector3(0.,.011*motion+.006*listening+.013*recognition,0.))
	_pose("Brow.R",Vector3(0.,0.,-recognition*.07-protecting*.05),Vector3(0.,.006*motion+.005*recognition-.003*protecting,0.))
	var exhale:=clampf(recognition*.76+motion*.18,0.,1.)
	_pose("Jaw",Vector3(.017*exhale,0.,0.),Vector3(0.,-.0037*exhale,0.))
