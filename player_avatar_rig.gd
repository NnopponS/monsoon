extends Skeleton3D
## Godot skin for fabric and articulated rigid attachments for boots, gloves and
## equipment. The rig is visual only: no collision or movement authority.
const FABRIC_TEXTURES:Dictionary={
	"cloth": [preload("res://assets/avatar-field-cloth-diffuse.png"), preload("res://assets/avatar-field-cloth-grain.png")],
	"canvas": [preload("res://assets/avatar-canvas-diffuse.png"), preload("res://assets/avatar-canvas-grain.png")]
}
const SIDES: Array[String]=["L","R"]
const OUTFITS: Dictionary={
	"listener":{"stature":1.00,"width":1.00,"skin":"#b17a57","hair":"#302e30","cloth":"#374a46","dark":"#242f31","leather":"#6c5033"},
	"keeper":{"stature":.96,"width":.93,"skin":"#bd8764","hair":"#372c28","cloth":"#5c414d","dark":"#40363a","leather":"#60432d"},
	"warden":{"stature":1.06,"width":1.15,"skin":"#ad7757","hair":"#2b2724","cloth":"#615038","dark":"#383633","leather":"#655045"},
	"runner":{"stature":.99,"width":.91,"skin":"#98694c","hair":"#2e2926","cloth":"#4e573b","dark":"#303a2c","leather":"#665541"},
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

func _weave_outfit(fit:Dictionary,col:Color)->void:
	var uniform:=Color(str(fit.cloth)).lerp(col,.24)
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
		[-.035,.182,.124,0,0.],[.045,.226,.161,0,0.],
		[.14,.199,.146,0,.12],[.235,.224,.156,0,.38],
		[.355,.260,.175,0,.84],[.447,.244,.148,0,1.],
		[.498,.161,.104,0,1.],[.547,.089,.077,0,1.]],coat,18)
	_oval(_mount("pelvis"),Vector3(0,-.051,.060),Vector3(.221,.078,.134),dark)
	_cloth("RoundedFieldBelt","pelvis","spine",[
		[-.014,.202,.148,0,0.],[.009,.218,.158,0,0.],
		[.042,.227,.171,0,0.],[.057,.222,.165,0,0.]],leather,18)
	_box(_mount("pelvis"),Vector3(.048,.028,-.18),Vector3(.085,.06,.026),trim)
	_box(_mount("pelvis"),Vector3(.048,.028,-.196),Vector3(.048,.035,.012),dark)
	_cylinder(_mount("neck"),Vector3(0,.045,0),.059,.073,.19,skin)
	_oval(_mount("neck"),Vector3(0,-.016,0),Vector3(.098,.062,.086),coat)
	_cylinder(_mount("neck"),Vector3(0,.011,0),.085,.101,.116,shade)
	_seam(chest,Vector3(-.163,.127,-.083),Vector3(-.028,-.038,-.176),.014,dye)
	_seam(chest,Vector3(.166,.127,-.087),Vector3(.018,-.039,-.176),.014,dye)
	_seam(chest,Vector3(.018,-.038,-.177),Vector3(.014,-.232,-.15),.008,trim)
	for stitch in range(6):
		var at:=float(stitch)*.023-.173
		_box(chest,Vector3(.038,at,-.164),Vector3(.009,.013,.011),dye)
	for sign_x:float in [-1.,1.]:
		var jacket_line:Vector3=Vector3(sign_x*.183,-.271,-.11)
		_seam(chest,jacket_line,jacket_line+Vector3(sign_x*.023,.143,-.032),.008,shade)
	for sign_x:float in [-1.,1.]:
		var pocket:=_box(chest,Vector3(sign_x*.119,-.075,-.151),Vector3(.108,.102,.032),shade)
		pocket.rotation.z=sign_x*.12
		_box(chest,Vector3(sign_x*.116,-.035,-.17),Vector3(.112,.024,.02),dye)
		_box(chest,Vector3(sign_x*.12,-.042,-.186),Vector3(.017,.017,.008),trim)
	_seam(chest,Vector3(-.175,.12,-.117),Vector3(.162,-.25,-.162),.022,leather)
	_box(chest,Vector3(-.131,.057,-.169),Vector3(.057,.09,.026),trim)
	_box(chest,Vector3(-.131,.057,-.186),Vector3(.034,.052,.012),leather)
	for i in range(2):
		var s:=SIDES[i];var sign_x:=float(i*2-1)
		_cloth("Sleeve"+s,"arm_"+s,"elbow_"+s,[
			[.078,.032,.030,-sign_x*.022,0.],[.057,.068,.065,-sign_x*.018,0.],
			[.027,.098,.09,-sign_x*.006,0.],[-.04,.104,.098,0,0.],[-.15,.084,.081,sign_x*.013,0.],
			[-.252,.075,.074,sign_x*.03,.22],[-.303,.075,.074,sign_x*.033,.50],
			[-.359,.070,.069,sign_x*.034,.81],[-.46,.056,.061,sign_x*.039,1.],
			[-.526,.055,.054,sign_x*.038,1.]],coat)
		_cloth("Trouser"+s,"thigh_"+s,"knee_"+s,[
			[.021,.112,.129,0,0.],[-.08,.105,.125,0,0.],[-.21,.095,.113,0,0.],
			[-.35,.087,.09,0,.25],[-.399,.087,.091,0,.56],[-.462,.078,.079,0,.86],
			[-.61,.072,.079,0,1.],[-.709,.068,.072,0,1.]],dark)
		var wrist:=_mount("wrist_"+s)
		_cylinder(wrist,Vector3(0,.032,0),.060,.058,.054,leather)
		_oval(wrist,Vector3(0,-.031,-.014),Vector3(.045,.067,.04),skin)
		_oval(wrist,Vector3(-sign_x*.027,-.012,-.044),Vector3(.024,.038,.019),inset)
		for finger in range(4):
			var spread:=float(finger)*.017-.0255
			var dip:=.023-absf(float(finger)-1.5)*.004
			_oval(wrist,Vector3(spread,-.074,-.021),Vector3(.012,dip,.017),skin)
		var foot:=_mount("ankle_"+s)
		_cylinder(foot,Vector3(0,.083,-.004),.068,.085,.167,leather)
		_oval(foot,Vector3(0,.005,-.066),Vector3(.089,.07,.157),dark)
		_oval(foot,Vector3(0,-.042,-.063),Vector3(.087,.024,.142),ink)
		for lace in range(3): _box(foot,Vector3(0,.052-float(lace)*.004,-.072-float(lace)*.02),Vector3(.088,.009,.009),trim)
		var sleeve:=_mount("arm_"+s)
		_oval(sleeve,Vector3(-sign_x*.055,.001,-.008),Vector3(.112,.083,.102),coat)
		_seam(sleeve,Vector3(sign_x*.075,-.011,-.047),Vector3(sign_x*.083,-.104,-.037),.008,dye)

	var face:=_mount("head")
	var jaw:float={"listener":1.0,"keeper":.94,"warden":1.078,"runner":.96}[role]
	_cloth("ContinuousFace","head","head",[
		[-.064,.012,.025,0,0.],[-.047,.048*jaw,.073,0,0.],
		[-.014,.084*jaw,.093,0,0.],[.035,.111*jaw,.120,0,0.],
		[.083,.129*jaw,.122,0,0.],[.125,.134*jaw,.119,0,0.],
		[.177,.132*jaw,.111,0,0.],[.222,.101*jaw,.095,0,0.],
		[.259,.062*jaw,.059,0,0.],[.274,.014,.016,0,0.]],skin,24)
	_oval(face,Vector3(0,.203,.015),Vector3(.134,.092,.126),hair)
	_oval(face,Vector3(0,.12,.084),Vector3(.127,.116,.070),hair)
	for sign_x:float in [-1.,1.]:
		_oval(face,Vector3(sign_x*.127,.084,-.005),Vector3(.024,.042,.029),skin)
		_oval(face,Vector3(sign_x*.050,.12,-.121),Vector3(.022,.010,.009),ink)
		var brow:=_box(face,Vector3(sign_x*.051,.144,-.117),Vector3(.049,.014,.012),hair)
		brow.rotation.z=sign_x*.13
	_oval(face,Vector3(0,.089,-.124),Vector3(.018,.030,.021),skin)
	_oval(face,Vector3(0,.073,-.132),Vector3(.021,.013,.018),inset)
	_seam(face,Vector3(-.026,.037,-.122),Vector3(.024,.038,-.122),.005,inset)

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
			_oval(face,Vector3(.074,.118,.153),Vector3(.084,.089,.08),hair)
			_oval(face,Vector3(-.056,.227,-.05),Vector3(.104,.048,.106),dye)
			_box(chest,Vector3(.045,-.19,.176),Vector3(.28,.31,.17),leather)
			_oval(kit,Vector3(-.02,-.026,-.109),Vector3(.075,.077,.064),steel)
			for sx:float in [-1.,1.]:
				_seam(kit,Vector3(-.02+sx*.053,-.070,-.15),Vector3(-.02+sx*.055,.036,-.153),.011,trim)
			_cylinder(kit,Vector3(-.021,.042,-.108),.043,.057,.022,dark)
			_cylinder(kit,Vector3(-.02,-.012,-.16),.057,.055,.028,trim).rotation.x=PI*.5
			_cylinder(kit,Vector3(-.02,-.012,-.178),.042,.042,.012,dark).rotation.x=PI*.5
		"warden":
			# Stiff work collar, reinforced belt pouches and resonant bronze bell.
			_cylinder(face,Vector3(0,.214,.025),.104,.137,.105,leather)
			_oval(face,Vector3(0,.199,-.086),Vector3(.143,.022,.114),shade)
			_box(_mount("pelvis"),Vector3(-.2,.009,.109),Vector3(.137,.14,.112),leather)
			_box(chest,Vector3(0,-.046,.206),Vector3(.26,.36,.194),shade)
			_cylinder(kit,Vector3(-.01,-.136,-.07),.032,.080,.118,trim)
			_oval(kit,Vector3(-.01,-.196,-.07),Vector3(.012,.026,.012),steel)
			_seam(kit,Vector3(-.01,-.073,-.067),Vector3(-.01,.022,-.067),.014,leather)
		"runner":
			# Narrow rain shawl, woven cape straps, rolled rope and jade spool.
			_oval(face,Vector3(0,.207,-.039),Vector3(.135,.042,.125),dye)
			_seam(chest,Vector3(.12,.15,.078),Vector3(-.196,-.11,.227),.022,dye)
			_seam(chest,Vector3(-.036,.12,.17),Vector3(.165,-.23,.232),.020,leather)
			for rope in range(3):
				_cylinder(chest,Vector3(.14,-.22,.228+rope*.028),.073,.073,.024,trim).rotation.x=PI*.5
			_cylinder(kit,Vector3(0,-.065,-.084),.045,.045,.095,dye).rotation.z=PI*.5
			for sign_x:float in [-1.,1.]:
				_cylinder(kit,Vector3(sign_x*.045,-.065,-.084),.071,.071,.016,leather).rotation.z=PI*.5

	var face_proportion:Vector3={
		"listener":Vector3(1.02,1.01,1.),
		"keeper":Vector3(.934,.976,.95),
		"warden":Vector3(1.109,.96,1.025),
		"runner":Vector3(.95,1.05,.92)
	}[role]
	for item:Node in face.get_children():
		if item is Node3D:
			item.scale*=face_proportion
			item.position*=face_proportion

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
