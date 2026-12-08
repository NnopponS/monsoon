extends Skeleton3D
## Godot skin for fabric and articulated rigid attachments for boots, gloves and
## equipment. The rig is visual only: no collision or movement authority.
const FABRIC_TEXTURES:Dictionary={
	"cloth": [preload("res://assets/avatar-field-cloth-diffuse.png"), preload("res://assets/avatar-field-cloth-grain.png")],
	"canvas": [preload("res://assets/avatar-canvas-diffuse.png"), preload("res://assets/avatar-canvas-grain.png")]
}
const SIDES: Array[String]=["L","R"]
const OUTFITS: Dictionary={
	"listener":{"stature":1.00,"width":1.00,"skin":"#b97959","hair":"#272326","cloth":"#344940","dark":"#253130","leather":"#58412b","jaw":.985,"face":1.0,"nose":1.05,"pattern":0.,"cut":.01,"hem":-.025},
	"keeper":{"stature":.96,"width":.93,"skin":"#bf896b","hair":"#302329","cloth":"#5b3d4c","dark":"#38323a","leather":"#58402f","jaw":.89,"face":.964,"nose":.83,"pattern":1.,"cut":-.015,"hem":-.079},
	"warden":{"stature":1.06,"width":1.13,"skin":"#a76e4f","hair":"#2e2521","cloth":"#584a34","dark":"#302d2a","leather":"#59402d","jaw":1.09,"face":.994,"nose":1.14,"pattern":2.,"cut":.03,"hem":-.018},
	"runner":{"stature":.99,"width":.91,"skin":"#99674e","hair":"#332824","cloth":"#435238","dark":"#2d382b","leather":"#4c412e","jaw":.93,"face":1.04,"nose":.95,"pattern":3.,"cut":-.025,"hem":-.054},
}
var bones:Dictionary={}
var attachments:Dictionary={}
var role:="listener"
var _skin:Skin
var _stride:=0.0
var _pace:=0.0
var _clock:=0.0
var _signal_time:=.65
var _materials:Dictionary={}

func assemble(role_id:String,col:Color)->void:
	role=role_id if OUTFITS.has(role_id) else "listener"
	var fit:Dictionary=OUTFITS[role]
	scale=Vector3(float(fit.width),float(fit.stature),1.)
	_bone("pelvis",-1,Vector3(0,.91,0))
	_bone("spine",bones.pelvis,Vector3(0,.14,0))
	_bone("chest",bones.spine,Vector3(0,.24,0))
	_bone("neck",bones.chest,Vector3(0,.19,0))
	_bone("head",bones.neck,Vector3(0,.12,0))
	for i in range(2):
		var s:=SIDES[i]
		var sign_x:=float(i*2-1)
		_bone("clavicle_"+s,bones.chest,Vector3(sign_x*.14,.055,0))
		_bone("arm_"+s,bones["clavicle_"+s],Vector3(sign_x*.145,0,0))
		_bone("elbow_"+s,bones["arm_"+s],Vector3(sign_x*.033,-.295,0))
		_bone("wrist_"+s,bones["elbow_"+s],Vector3(sign_x*.008,-.26,-.006))
		_bone("thigh_"+s,bones.pelvis,Vector3(sign_x*.125,-.04,0))
		_bone("knee_"+s,bones["thigh_"+s],Vector3(0,-.392,0))
		_bone("ankle_"+s,bones["knee_"+s],Vector3(0,-.378,.005))
	reset_bone_poses()
	_skin=create_skin_from_rest_transforms()
	_weave_outfit(fit,col)
	_batch_equipment()

func _bone(id:String,parent:int,loc:Vector3)->void:
	var idx:=add_bone(id)
	if parent>=0:set_bone_parent(idx,parent)
	set_bone_rest(idx,Transform3D(Basis.IDENTITY,loc))
	bones[id]=idx

func _mount(id:String)->BoneAttachment3D:
	if not attachments.has(id):
		var socket:=BoneAttachment3D.new()
		socket.name=id.capitalize().replace(" ","")
		socket.bone_name=id
		add_child(socket)
		attachments[id]=socket
	return attachments[id]

func _material(col:Color,metal:=0.0,detail:="")->StandardMaterial3D:
	var key:=str(col)+str(metal)+detail
	if not _materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=col
		m.roughness=lerpf(.9,.43,metal)
		m.metallic=metal
		if FABRIC_TEXTURES.has(detail):
			var maps:Array=FABRIC_TEXTURES[detail]
			m.albedo_texture=maps[0]
			m.texture_repeat=true
			m.roughness_texture=maps[0]
			m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.normal_enabled=true
			m.normal_texture=maps[1]
			m.normal_scale=.43 if detail=="cloth" else .58
		_materials[key]=m
	return _materials[key]

func _instance(parent:Node3D,m:Mesh,at:Vector3,mat:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=m;n.position=at;n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _box(p:Node3D,at:Vector3,span:Vector3,mat:Material)->MeshInstance3D:
	var m:=BoxMesh.new();m.size=span
	return _instance(p,m,at,mat)

func _cylinder(p:Node3D,at:Vector3,top:float,bottom:float,h:float,mat:Material)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=top;m.bottom_radius=bottom;m.height=h;m.radial_segments=9;m.rings=0
	return _instance(p,m,at,mat)

func _oval(p:Node3D,at:Vector3,span:Vector3,mat:Material)->MeshInstance3D:
	var m:=SphereMesh.new();m.radius=1.;m.height=2.;m.radial_segments=18;m.rings=9
	var n:=_instance(p,m,at,mat);n.scale=span
	return n

func _seam(p:Node3D,a:Vector3,b:Vector3,w:float,mat:Material)->void:
	var axis:=b-a
	var stroke:=_cylinder(p,(a+b)*.5,w,w,axis.length(),mat)
	stroke.quaternion=Quaternion(Vector3.UP,axis.normalized())

# Each ring stores local height, horizontal radii, an X centre offset and its
# distal-bone weight. Blended rings at each joint bend smoothly with the bones.
func _cloth(title:String,b0:String,b1:String,rings:Array,mat:Material,segments:int=14)->void:
	# The tube's front-face winding assumes ascending local Y.
	if float(rings[0][0])>float(rings.back()[0]):
		rings=rings.duplicate();rings.reverse()
	var index0:int=bones[b0]
	var index1:int=bones[b1]
	var origin:=get_bone_global_rest(index0).origin
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slopes:Array[Vector2]=[]
	for r in range(rings.size()):
		var prev:Array=rings[maxi(0,r-1)]
		var after:Array=rings[mini(rings.size()-1,r+1)]
		var span:=float(after[0])-float(prev[0])
		slopes.append(Vector2(float(after[1])-float(prev[1]),float(after[2])-float(prev[2]))/span if absf(span)>.00001 else Vector2.ZERO)
	for r in range(rings.size()-1):
		for side in range(segments):
			_cloth_v(st,origin,rings[r],r,side,segments,index0,index1,slopes[r])
			_cloth_v(st,origin,rings[r+1],r+1,side+1,segments,index0,index1,slopes[r+1])
			_cloth_v(st,origin,rings[r+1],r+1,side,segments,index0,index1,slopes[r+1])
			_cloth_v(st,origin,rings[r],r,side,segments,index0,index1,slopes[r])
			_cloth_v(st,origin,rings[r],r,side+1,segments,index0,index1,slopes[r])
			_cloth_v(st,origin,rings[r+1],r+1,side+1,segments,index0,index1,slopes[r+1])
	st.index()
	st.generate_tangents()
	var n:=_instance(self,st.commit(),Vector3.ZERO,mat)
	n.name=title
	n.skin=_skin;n.skeleton=NodePath("..")

func _cloth_v(st:SurfaceTool,origin:Vector3,r:Array,row:int,side:int,segments:int,a:int,b:int,slope:Vector2)->void:
	var turn:=TAU*float(side)/float(segments)
	var t:=float(r[4])
	var radial_x:=cos(turn)/maxf(.012,float(r[1]))
	var radial_z:=sin(turn)/maxf(.012,float(r[2]))
	var rising:=-radial_x*cos(turn)*slope.x-radial_z*sin(turn)*slope.y
	var normal:=Vector3(radial_x,rising,radial_z).normalized()
	st.set_normal(normal)
	st.set_uv(Vector2(float(side)/float(segments),float(row)*.18))
	st.set_bones(PackedInt32Array([a,b,0,0]))
	st.set_weights(PackedFloat32Array([1.-t,t,0.,0.]))
	st.add_vertex(origin+Vector3(float(r[3])+cos(turn)*float(r[1]),float(r[0]),sin(turn)*float(r[2])))

# Sculpted head: a single shaded skin instead of overlapping basic primitives.
# A few face forms displace the forward third of the profile; the silhouette at
# ear and jaw remains stable when the head turns in gameplay.
const SKULL_RINGS:Array=[
	[-.056,.017,.037,.004],[-.039,.049,.076,.002],[-.010,.080,.096,.002],
	[.022,.097,.108,.004],[.054,.110,.111,.008],[.082,.120,.116,.010],
	[.112,.126,.118,.013],[.140,.129,.115,.014],[.168,.129,.110,.017],
	[.190,.122,.106,.018],[.213,.106,.100,.019],[.237,.080,.082,.018],
	[.251,.051,.055,.017],[.259,.025,.029,.015],[.263,.006,.009,.015]
]

func _bump(a:float,b:float,sx:float,sy:float)->float:
	return exp(-((a*a)/(sx*sx)+(b*b)/(sy*sy)))

func _sculpt_face(pos:Vector3,fit:Dictionary)->Vector3:
	var p:=pos
	var frontal:=smoothstep(.040,.096,-(.015+p.z))
	var x:=p.x
	var y:=p.y
	var nose_mult:=float(fit.nose)
	var bone_up:=.0065*_bump(x,y-.143,.025,.051)
	var soft_tip:=.024*nose_mult*_bump(x,y-.093,.019,.034)
	var wings:=.008*nose_mult*_bump(absf(x)-.019,y-.076,.012,.014)
	var cheek:=.009*_bump(absf(x)-.067,y-.079,.027,.039)
	var upper_lip:=.008*_bump(x,y-.059,.036,.016)
	var chin:=.009*_bump(x,y-.015,.048,.027)
	var orbit:=.011*_bump(absf(x)-.052,y-.131,.029,.020)
	p.z-=frontal*(bone_up+soft_tip+wings+cheek+upper_lip+chin-orbit)
	return p

func _head_vertex(fit:Dictionary,r:int,side:int,count:int)->Vector3:
	var row:Array=SKULL_RINGS[r]
	var turn:=TAU*float(side)/float(count)
	var jaw_margin:=lerpf(float(fit.jaw),1.,smoothstep(.046,.142,float(row[0])))
	return _sculpt_face(Vector3(cos(turn)*float(row[1])*jaw_margin,float(row[0])*float(fit.face),sin(turn)*float(row[2])+float(row[3])),fit)

func _face_v(st:SurfaceTool,fit:Dictionary,r:int,side:int,count:int,head:int,origin:Vector3)->void:
	var local:=_head_vertex(fit,r,side,count)
	var span:=_head_vertex(fit,r,side+1,count)-_head_vertex(fit,r,side-1,count)
	var rise:=_head_vertex(fit,mini(SKULL_RINGS.size()-1,r+1),side,count)-_head_vertex(fit,maxi(0,r-1),side,count)
	var norm:=rise.cross(span).normalized()
	st.set_normal(norm)
	st.set_uv(Vector2(float(side)/count,float(r)/(SKULL_RINGS.size()-1)))
	var warmth:=_bump(absf(local.x)-.066,local.y-.079,.041,.05)*smoothstep(.048,.098,-local.z)
	var shade:=.90+.09*smoothstep(-.04,.2,local.y)
	st.set_color(Color(shade+.055*warmth,shade-.018*warmth,shade-.052*warmth))
	st.set_bones(PackedInt32Array([head,0,0,0]))
	st.set_weights(PackedFloat32Array([1.,0.,0.,0.]))
	st.add_vertex(origin+local)

func _face_mesh(fit:Dictionary,skin:StandardMaterial3D)->void:
	var idx:=int(bones.head)
	var root_pos:=get_bone_global_rest(idx).origin
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const R:=44
	for row in range(SKULL_RINGS.size()-1):
		for side in range(R):
			_face_v(st,fit,row,side,R,idx,root_pos)
			_face_v(st,fit,row+1,side+1,R,idx,root_pos)
			_face_v(st,fit,row+1,side,R,idx,root_pos)
			_face_v(st,fit,row,side,R,idx,root_pos)
			_face_v(st,fit,row,side+1,R,idx,root_pos)
			_face_v(st,fit,row+1,side+1,R,idx,root_pos)
	st.index()
	var complexion:StandardMaterial3D=skin.duplicate()
	complexion.vertex_color_use_as_albedo=true
	complexion.roughness=.78
	var surface:=_instance(self,st.commit(),Vector3.ZERO,complexion)
	surface.name="SculptedFace"
	surface.skin=_skin;surface.skeleton=NodePath("..")

func _eye_pos(fit:Dictionary,x:float,y:float)->Vector3:
	var k:=0
	var sy:=y/float(fit.face)
	while k<SKULL_RINGS.size()-2 and float(SKULL_RINGS[k+1][0])<sy:k+=1
	var u0:Array=SKULL_RINGS[k]
	var u1:Array=SKULL_RINGS[k+1]
	var w:=clampf(inverse_lerp(float(u0[0]),float(u1[0]),sy),0.,1.)
	var rx:=lerpf(float(u0[1]),float(u1[1]),w)*lerpf(float(fit.jaw),1.,smoothstep(.046,.142,sy))
	var rz:=lerpf(float(u0[2]),float(u1[2]),w)
	var center_z:=lerpf(float(u0[3]),float(u1[3]),w)
	var frontal_shape:=sqrt(maxf(.0001,1.-pow(x/maxf(.02,rx),2.)))
	return _sculpt_face(Vector3(x,y,center_z-rz*frontal_shape),fit)

func _face_detail(socket:Node3D,fit:Dictionary,skin:StandardMaterial3D,hair:Material,inset:Material,ink:Material,trim:Material)->void:
	for side:float in [-1.,1.]:
		var ear:=_oval(socket,Vector3(side*.122,.098,.003),Vector3(.028,.044,.022),skin)
		ear.rotation.z=side*.17
		_oval(socket,Vector3(side*.141,.099,-.011),Vector3(.008,.025,.008),inset)
		var y:=.133*float(fit.face)
		var eye:=_eye_pos(fit,side*.048,y)+Vector3(0,0,-.003)
		var almond:=_oval(socket,eye,Vector3(.026,.0097,.009),trim)
		almond.rotation.z=side*(.07+float(fit.pattern)*.018)
		_oval(socket,eye+Vector3(-side*.004,.0008,-.008),Vector3(.012,.010,.0037),ink)
		_oval(socket,eye+Vector3(-side*.007,.004,-.0107),Vector3(.003,.003,.0012),trim)
		var brow_a:=_eye_pos(fit,side*.024,y+.028)+Vector3(0,0,-.004)
		var brow_b:=_eye_pos(fit,side*.053,y+.035)+Vector3(0,0,-.005)
		var brow_c:=_eye_pos(fit,side*.077,y+.025)+Vector3(0,0,-.004)
		_seam(socket,brow_a,brow_b,.0041,hair)
		_seam(socket,brow_b,brow_c,.003,hair)
		_seam(socket,eye+Vector3(-.023,.003,0),eye+Vector3(0,.009,-.003),.0026,inset)
		_seam(socket,eye+Vector3(0,.009,-.003),eye+Vector3(.023,.003,0),.0026,inset)
		var nostril:=_eye_pos(fit,side*.013,.075)+Vector3(0,-.001,-.002)
		_oval(socket,nostril,Vector3(.0048,.0036,.0019),inset)
	var expression:=.003 if role=="keeper" else (-.001 if role=="warden" else .001)
	var upper:=_eye_pos(fit,0,.040)+Vector3(0,0,-.004)
	for sx:float in [-1.,1.]:
		var end:=_eye_pos(fit,sx*.026,.039+expression)+Vector3(0,0,-.004)
		_seam(socket,upper,end,.0029,inset)
	_oval(socket,_eye_pos(fit,0,.034)+Vector3(0,0,-.003),Vector3(.019,.0048,.003),skin)

func _soft_foot(socket:Node3D,offset:float,leather:Material,ink:Material,trim:Material)->void:
	# Lozenge-shaped last with high heel, low tapered toe and non-box sole.
	var sole:=_oval(socket,Vector3(0,-.039,-.063+offset),Vector3(.084,.022,.148),ink)
	sole.rotation.x=-.018
	var upper:=_oval(socket,Vector3(0,-.001,-.064+offset),Vector3(.081,.052,.139),leather)
	upper.rotation.x=-.115
	_oval(socket,Vector3(0,.049,-.019+offset),Vector3(.069,.075,.080),leather)
	_oval(socket,Vector3(0,-.009,-.133+offset),Vector3(.074,.046,.062),leather)
	for l in range(3):
		var level:=.056-float(l)*.008
		var fore:=-.056-offset-float(l)*.018
		_seam(socket,Vector3(-.035,level-.008,fore),Vector3(.031,level,fore-.009),.0037,trim)
		_seam(socket,Vector3(-.030,level,fore-.016),Vector3(.034,level-.008,fore),.0032,trim)
	for side:float in [-1.,1.]:
		_seam(socket,Vector3(side*.072,-.014,-.025+offset),Vector3(side*.073,-.017,-.126+offset),.0035,trim)

# A thin strip draped against the tailored shell, rather than a round bar
# floating on top. Points are in attachment-local space with front along -Z.
## Field-kit hand, baked into the existing equipment batch. A relaxed left
## hand hangs open and the right tool hand turns its fingers toward the grip.
func _field_hand(socket:Node3D,s:float,closed:bool,mat:Material)->void:
	var g:=preload("res://src/systems/grip_detail.gd").new()
	g.sweep([Vector3(0,.024,0),Vector3(0,.006,-.003),Vector3(0,-.019,-.009),Vector3(s*.002,-.045,-.014),Vector3(s*.003,-.058,-.017)],[.029,.033,.043,.045,.036],[.024,.029,.027,.024,.015],Color.WHITE,Vector3.RIGHT,16)
	for i in 4:
		var x:=s*(-.027+.017*i)
		var length:float=[.050,.054,.049,.039][i]
		var curl:=.027 if closed else .009
		g.sweep([Vector3(x,-.044,-.012),Vector3(x,-.057,-.014),Vector3(x,-.061-length*.27,-.012-curl*.23),Vector3(x-s*.001,-.060-length*.62,-.011-curl*.56),Vector3(x-s*.004,-.057-length*.81,-.013-curl*.85),Vector3(x-s*.005,-.055-length*.83,-.016-curl)],[.006,.009,.0092,.0082,.0068,.0035],[.005,.008,.0081,.0077,.006,.003],Color.WHITE)
	g.sweep([Vector3(-s*.028,-.000,-.014),Vector3(-s*.038,-.018,-.025),Vector3(-s*.041,-.033,-.035),Vector3(-s*.035,-.042,-.046),Vector3(-s*.027,-.045,-.050)],[.011,.015,.012,.010,.005],[.010,.013,.011,.009,.004],Color.WHITE)
	g.skin_mesh(socket,"FieldHand",mat)

func _webbing(parent:Node3D,path:Array[Vector3],widths:Array[float],mat:Material)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(path.size()-1):
		var from:=path[i]
		var to:=path[i+1]
		var vector:Vector3=(to-from).normalized()
		var axis:=Vector3(-vector.y,vector.x,0).normalized()
		var a:=from-axis*widths[i]
		var b:=to-axis*widths[i+1]
		var c:=to+axis*widths[i+1]
		var d:=from+axis*widths[i]
		for n in [0,1,2,0,2,3]:
			st.set_normal(Vector3.FORWARD)
			st.set_uv([Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)][n])
			st.add_vertex([a,b,c,d][n])
	st.index()
	_instance(parent,st.commit(),Vector3.ZERO,mat)

func _brass_loop(p:Node3D,where:Vector3,r:float,mat:Material)->void:
	var m:=TorusMesh.new()
	m.inner_radius=r*.68;m.outer_radius=r
	m.rings=14;m.ring_segments=6
	_instance(p,m,where,mat).rotation.x=PI*.5

func _weave_outfit(fit:Dictionary,col:Color)->void:
	var uniform:=Color(str(fit.cloth)).lerp(col,.15)
	var cut:=float(fit.cut)
	var hem:=float(fit.hem)
	var coat:=_material(uniform,0.,"cloth")
	var shade:=_material(uniform.darkened(.19),0.,"cloth")
	var dark:=_material(Color(str(fit.dark)),0.,"cloth")
	var leather:=_material(Color(str(fit.leather)),0.,"canvas")
	var dye:=_material(col.darkened(.21))
	var skin_tone:=Color(str(fit.skin))
	var skin:=_material(skin_tone)
	var inset:=_material(skin_tone.darkened(.20))
	var hair:=_material(Color(str(fit.hair)))
	var trim:=_material(Color("#b9aa7a"),.21)
	var steel:=_material(Color("#6b7c74"),.55)
	var ink:=_material(Color("#202625"))
	var chest:=_mount("chest")
	# Fabric silhouette is fitted at the waist and shoulder, with separate seam,
	# welt pockets, throat wrap, canvas kit, trim and weathered metal fittings.
	_cloth("JacketWovenSkin","pelvis","chest",[
		[hem,.196+cut*.36,.131,0,0.],[hem+.038,.225+cut*.28,.153,0,0.],
		[.092,.206+cut*.55,.145,0,.06],[.153,.194+cut*.32,.143,0,.18],
		[.218,.209+cut*.55,.155,0,.35],[.293,.244+cut*.55,.158,0,.67],
		[.355,.259+cut,.178,0,.87],[.425,.262+cut*.67,.153,0,1.],
		[.467,.250+cut*.63,.134,0,1.],[.509,.180,.094,0,1.],
		[.546,.086,.073,0,1.]],coat,26)
	_cloth("TrouserYoke","pelvis","spine",[
		[-.087,.145,.060,0,0.],[-.071,.204,.104,0,0.],
		[-.043,.221,.125,0,0.],[.020,.209,.142,0,0.],[.052,.182,.12,0,0.]],dark,22)
	_cloth("RoundedFieldBelt","pelvis","spine",[
		[-.014,.202,.148,0,0.],[.009,.218,.158,0,0.],
		[.042,.227,.171,0,0.],[.057,.222,.165,0,0.]],leather,18)
	_brass_loop(_mount("pelvis"),Vector3(.043,.028,-.171),.040,trim)
	_seam(_mount("pelvis"),Vector3(.019,.029,-.194),Vector3(.064,.032,-.196),.006,leather)
	_oval(_mount("neck"),Vector3(0,.040,.006),Vector3(.063,.092,.066),skin)
	var collar_tone:=dye if role=="keeper" else shade
	_oval(_mount("neck"),Vector3(0,-.012,.005),Vector3(.100,.052,.085),coat)
	_oval(_mount("neck"),Vector3(0,-.013,-.005),Vector3(.085,.032,.080),collar_tone)
	_webbing(chest,[Vector3(.015,.021,-.174),Vector3(.009,-.127,-.179),Vector3(.009,-.253,-.155)],[.012,.012,.008],leather)
	for stitch in range(6):
		var at:=float(stitch)*.023-.173
		_oval(chest,Vector3(.030,at,-.170),Vector3(.0045,.006,.003),trim)
	# Field roles use different placement and material for their actual pocket.
	for sign_x:float in [-1.,1.]:
		if role=="keeper" and sign_x>0.:continue
		var high:=(-.075 if sign_x<0. else -.100)+(0.017 if role=="warden" else 0.)
		var lo:=high-(.097 if role=="warden" else .080)
		_webbing(chest,[Vector3(sign_x*.116,high,-.158),Vector3(sign_x*.119,(high+lo)*.5,-.174),Vector3(sign_x*.115,lo,-.157)],[.055,.047,.036],shade)
		_webbing(chest,[Vector3(sign_x*.117,high+.010,-.160),Vector3(sign_x*.116,high-.019,-.168)],[.058,.047],dye if role=="listener" else leather)
		_oval(chest,Vector3(sign_x*.118,high-.019,-.175),Vector3(.0065,.0065,.004),trim)
		_webbing(chest,[Vector3(sign_x*.191,-.263,-.107),Vector3(sign_x*.207,-.136,-.135)],[.006,.007],shade)
	_webbing(chest,[Vector3(-.174,.127,-.109),Vector3(-.135,.067,-.164),Vector3(-.027,-.092,-.189),Vector3(.158,-.257,-.162)],[.024,.021,.018,.024],leather)
	_brass_loop(chest,Vector3(-.125,.056,-.178),.032,trim)
	_seam(chest,Vector3(-.147,.078,-.188),Vector3(-.102,.035,-.192),.008,leather)
	for i in range(2):
		var s:=SIDES[i];var sign_x:=float(i*2-1)
		_cloth("Sleeve"+s,"arm_"+s,"elbow_"+s,[
			[.078,.052,.041,-sign_x*.049,0.],[.057,.083,.073,-sign_x*.039,0.],
			[.027,.104,.096,-sign_x*.019,0.],[-.04,.104,.098,0,0.],[-.15,.084,.081,sign_x*.013,0.],
			[-.252,.075,.074,sign_x*.03,.22],[-.303,.075,.074,sign_x*.033,.50],
			[-.359,.070,.069,sign_x*.034,.81],[-.46,.056,.061,sign_x*.039,1.],
			[-.526,.055,.054,sign_x*.038,1.]],coat)
		_cloth("Trouser"+s,"thigh_"+s,"knee_"+s,[
			[.021,.112,.129,0,0.],[-.08,.105,.125,0,0.],[-.21,.095,.113,0,0.],
			[-.35,.087,.09,0,.25],[-.399,.087,.091,0,.56],[-.462,.078,.079,0,.86],
			[-.61,.072,.079,0,1.],[-.709,.068,.072,0,1.]],dark)
		var wrist:=_mount("wrist_"+s)
		_cylinder(wrist,Vector3(0,.032,0),.060,.058,.054,leather)
		_field_hand(wrist,sign_x,s=="R",skin)
		var foot:=_mount("ankle_"+s)
		_soft_foot(foot,float(fit.pattern)*.004,leather,ink,trim)
		var sleeve:=_mount("arm_"+s)
		_seam(sleeve,Vector3(sign_x*.063,.018,-.048),Vector3(sign_x*.084,-.116,-.040),.005,shade)

	var face:=_mount("head")
	_face_mesh(fit,skin)
	_face_detail(face,fit,skin,hair,inset,ink,trim)
	_oval(face,Vector3(0,.196,.024),Vector3(.127,.083,.112),hair)
	_oval(face,Vector3(0,.112,.078),Vector3(.120,.102,.07),hair)
	for curl in range(5):
		var flank:=float(curl)*.039-.078
		var fringe:=_oval(face,Vector3(flank,.209-.013*absf(flank)/.08,-.058),Vector3(.055,.047,.035),hair)
		fringe.rotation.z=-.26+float(curl)*.06

	var kit:=_mount("wrist_R")
	match role:
		"listener":
			# Tape recorder, copper pick-ups, canvas aerial cable and earphones.
			_box(kit,Vector3(-.030,-.029,-.083),Vector3(.120,.163,.084),dark)
			_box(kit,Vector3(-.028,-.004,-.134),Vector3(.09,.074,.012),steel)
			for reel in [-.022,.022]:
				_cylinder(kit,Vector3(-.026+reel,.002,-.144),.017,.017,.009,trim).rotation.x=PI*.5
			_seam(kit,Vector3(-.074,.047,-.083),Vector3(-.098,.205,-.086),.006,steel)
			for sign_x:float in [-1.,1.]:
				_cylinder(face,Vector3(sign_x*.144,.094,.01),.044,.044,.026,dark).rotation.z=PI*.5
			_seam(face,Vector3(-.116,.201,.03),Vector3(0,.275,.046),.012,leather)
			_seam(face,Vector3(0,.275,.046),Vector3(.116,.201,.03),.012,leather)
		"keeper":
			# Side bun and head scarf; strapped field lantern with a brass reflector.
			_oval(face,Vector3(.072,.135,.129),Vector3(.064,.074,.07),hair)
			var kerchief:=_oval(face,Vector3(-.053,.218,-.057),Vector3(.086,.027,.100),dye)
			kerchief.rotation.z=-.32
			var folded_silk:=_oval(_mount("neck"),Vector3(-.036,-.021,-.078),Vector3(.037,.039,.028),dye)
			folded_silk.rotation.z=-.50
			_box(chest,Vector3(.045,-.19,.176),Vector3(.28,.31,.17),leather)
			_oval(kit,Vector3(-.02,-.026,-.109),Vector3(.075,.077,.064),steel)
			for sx:float in [-1.,1.]:
				_seam(kit,Vector3(-.02+sx*.053,-.070,-.15),Vector3(-.02+sx*.055,.036,-.153),.011,trim)
			_cylinder(kit,Vector3(-.021,.042,-.108),.043,.057,.022,dark)
			_cylinder(kit,Vector3(-.02,-.012,-.16),.057,.055,.028,trim).rotation.x=PI*.5
			_cylinder(kit,Vector3(-.02,-.012,-.178),.042,.042,.012,dark).rotation.x=PI*.5
		"warden":
			# Stiff work collar, reinforced belt pouches and resonant bronze bell.
			_oval(face,Vector3(0,.216,.026),Vector3(.141,.066,.125),leather)
			_oval(face,Vector3(0,.200,-.077),Vector3(.137,.021,.133),shade)
			_seam(face,Vector3(-.100,.217,-.065),Vector3(.090,.221,-.070),.007,leather)
			_box(_mount("pelvis"),Vector3(-.2,.009,.109),Vector3(.137,.14,.112),leather)
			_oval(chest,Vector3(0,-.046,.194),Vector3(.133,.179,.105),leather)
			_webbing(chest,[Vector3(.13,.12,-.079),Vector3(.146,.027,-.166),Vector3(.135,-.159,-.170)],[.023,.022,.020],leather)
			_cylinder(kit,Vector3(-.01,-.136,-.07),.032,.080,.118,trim)
			_oval(kit,Vector3(-.01,-.196,-.07),Vector3(.012,.026,.012),steel)
			_seam(kit,Vector3(-.01,-.073,-.067),Vector3(-.01,.022,-.067),.014,leather)
		"runner":
			# Narrow rain shawl, woven cape straps, rolled rope and jade spool.
			_oval(face,Vector3(0,.197,.038),Vector3(.140,.080,.133),shade)
			_oval(face,Vector3(0,.217,-.007),Vector3(.129,.034,.090),dye)
			_seam(face,Vector3(-.104,.185,-.060),Vector3(.113,.204,-.067),.008,shade)
			_webbing(chest,[Vector3(.13,.133,-.093),Vector3(.061,.006,-.188),Vector3(-.168,-.219,-.158)],[.025,.044,.025],dye)
			_seam(chest,Vector3(.12,.15,.078),Vector3(-.196,-.11,.227),.022,dye)
			_seam(chest,Vector3(-.036,.12,.17),Vector3(.165,-.23,.232),.020,leather)
			for rope in range(3):
				_cylinder(chest,Vector3(.14,-.22,.228+rope*.028),.073,.073,.024,trim).rotation.x=PI*.5
			_cylinder(kit,Vector3(0,-.065,-.084),.045,.045,.095,dye).rotation.z=PI*.5
			for sign_x:float in [-1.,1.]:
				_cylinder(kit,Vector3(sign_x*.045,-.065,-.084),.071,.071,.016,leather).rotation.z=PI*.5
# The individual motif meshes are only construction pieces. Bake each material
# to one skinned surface (1.0 influence for its attachment) to keep a three-ally
# browser expedition from drawing scores of tiny accessories every frame.
func _batch_equipment()->void:
	var by_material:Dictionary={}
	for id:Variant in attachments:
		var bone:=int(bones[id])
		var rest:=get_bone_global_rest(bone)
		for n:Node in attachments[id].get_children():
			if not n is MeshInstance3D:continue
			var piece:=n as MeshInstance3D
			var mat:=piece.material_override
			if not by_material.has(mat):
				var tool:=SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_material[mat]=tool
			var tool:SurfaceTool=by_material[mat]
			var tf:=rest*piece.transform
			var normal_tf:=tf.basis.inverse().transposed()
			var bind:=PackedInt32Array([bone,0,0,0])
			for k in range(piece.mesh.get_surface_count()):
				var data:Array=piece.mesh.surface_get_arrays(k)
				var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
				var norms:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
				var uv_data:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
				var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
				for j in range(indices.size() if not indices.is_empty() else verts.size()):
					var x:=indices[j] if not indices.is_empty() else j
					tool.set_normal((normal_tf*norms[x]).normalized())
					tool.set_uv(uv_data[x] if x<uv_data.size() else Vector2.ZERO)
					tool.set_bones(bind)
					tool.set_weights(PackedFloat32Array([1.,0.,0.,0.]))
					tool.add_vertex(tf*verts[x])
			piece.get_parent().remove_child(piece)
			piece.queue_free()
	var combined:=ArrayMesh.new()
	for mat:Variant in by_material:
		var tool:SurfaceTool=by_material[mat]
		tool.set_material(mat)
		tool.index()
		if mat is StandardMaterial3D and mat.normal_enabled:tool.generate_tangents()
		tool.commit(combined)
	var finished:=_instance(self,combined,Vector3.ZERO,null)
	finished.name="FittedEquipment"
	finished.skin=_skin;finished.skeleton=NodePath("..")

func signal_gesture()->void:
	_signal_time=0.

func animate_gait(dt:float,speed:float,soft_motion:bool=false)->void:
	dt=clampf(dt,0.,.16)
	_clock+=dt
	_signal_time=minf(.65,_signal_time+dt)
	var signal_lift:=smoothstep(0.,.16,_signal_time)*(1.-smoothstep(.26,.64,_signal_time))
	_stride=lerpf(_stride,clampf(speed/4.8,0.,1.),1.-exp(-dt*9.))
	var stride:=_stride
	_pace=fposmod(_pace+dt*lerpf(4.4,10.5,stride)*clampf(speed/.55,0.,1.),TAU)
	var a:=sin(_pace)
	var b:=cos(_pace)
	var energy:=.64 if soft_motion else 1.
	var bob:=energy*(.019*stride*absf(b)+.004*sin(_clock*2.9)*(1.-stride))
	set_bone_pose_position(bones.pelvis,Vector3(.023*a*stride*energy,.91+bob,0.))
	_turn("pelvis",Vector3(.025*stride, .075*a*stride, .040*a*stride)*energy)
	_turn("spine",Vector3(.038*stride,-.103*a*stride,-.025*a*stride)*energy)
	_turn("neck",Vector3(-.040*stride,.042*a*stride,0)*energy)
	_turn("head",Vector3(.023*sin(_clock*1.12)*(1.-stride),.072*sin(_clock*.63)*(1.-stride),.018)*energy)
	for i in range(2):
		var s:=SIDES[i]
		var sign_x:=float(i*2-1)
		var wave:=a*sign_x
		var stride_curve:=b*sign_x
		var knee:=maxf(0.,wave+.15)
		var lift:=signal_lift*energy if s=="R" else 0.
		_turn("clavicle_"+s,Vector3(.13*lift,-.14*lift,sign_x*.048-.08*lift))
		_turn("arm_"+s,Vector3(-.31*wave*stride*energy*(1.-lift)-.035+.82*lift,.045*sign_x-.10*lift,-.025*sign_x+.19*lift))
		var carrying:=.20 if s=="R" else .03
		_turn("elbow_"+s,Vector3(-(.13+carrying+maxf(0.,-wave)*.25*stride*energy)+1.13*lift,0,.035*sign_x))
		_turn("wrist_"+s,Vector3(.08*stride_curve*stride*energy-.27*lift,0,.067*sign_x))
		_turn("thigh_"+s,Vector3(.60*wave*stride*energy,.008*sign_x,.035*sign_x))
		_turn("knee_"+s,Vector3(-(.075+.69*knee*stride*energy),0,0))
		_turn("ankle_"+s,Vector3((.24*wave+.22*knee)*stride*energy+.06,0,-.02*sign_x))

func _turn(id:String,r:Vector3)->void:
	set_bone_pose_rotation(bones[id],Quaternion.from_euler(r))
