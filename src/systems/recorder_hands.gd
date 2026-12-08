extends Node3D
## Rigid articulated first-person foley rig. A wrist carries the palm and
## fabric cuff; the thumb and four independent fingers articulate at the grip.
const Grip = preload("res://src/systems/grip_detail.gd")
var rig := Skeleton3D.new()
var wrists: Array[int] = []
var digits: Array[int] = []
var tint := Color("#32474a")

func _ready()->void:
	rig.name="RecorderGrip"
	add_child(rig)
	var skin:=_paint(Color.WHITE)
	skin.vertex_color_use_as_albedo=true
	skin.emission=Color("#24150e")
	var cloth:=_paint(Color.WHITE)
	cloth.vertex_color_use_as_albedo=true
	cloth.emission=Color("#141d20")
	cloth.albedo_texture=load("res://assets/characters/grip-workwear.png")
	cloth.uv1_scale=Vector3(2.5,2.,1.)
	for side:float in [-1.,1.]:
		var wrist:=_bone("WristLeft" if side<0 else "WristRight",-1,Vector3(side*.145,-.087,.058))
		wrists.append(wrist)
		var hand:=_socket(wrist)
		_build_hand(hand,side,skin,cloth)
		for f in 4:
			var finger:=_bone(("Left" if side<0 else "Right")+"Finger"+str(f),wrist,Vector3(side*.012*f,.015-.003*f,.022-.005*f))
			_build_finger(_socket(finger),side,f,skin)
			digits.append(finger)
		var thumb:=_bone("LeftThumb" if side<0 else "RightThumb",wrist,Vector3(side*.028,.010,-.018))
		_build_finger(_socket(thumb),side,4,skin)
		digits.append(thumb)

func _build_finger(socket:Node3D,s:float,f:int,skin:Material)->void:
	var g:=Grip.new()
	var long:float=[1.,1.09,1.,.78,1.03][f]
	var broad:float=[1.,1.06,1.,.86,1.28][f]
	var z:=1. if f==4 else -1.
	var bent:float=.013 if f==4 else .011
	var path:=[Vector3(0,-.006,0),Vector3(0,.003,.001*z),Vector3(-s*.003,.013,.001*z),Vector3(-s*.006,.023,.004*z),Vector3(-s*.010,.029,.009*z),Vector3(-s*.014,.030,.014*z),Vector3(-s*bent*1.5,.027,.019*z)]
	for i in path.size():path[i]=Vector3(path[i].x,path[i].y*long,path[i].z*long)
	var radii:=[.006,.009,.0092,.0095,.0074,.0070,.0028]
	var thick:=[.005,.0086,.0087,.0084,.0068,.0061,.0025]
	for i in radii.size():radii[i]*=broad;thick[i]*=broad
	g.sweep(path,radii,thick,Color("#c68d69"),Vector3.RIGHT,14)
	# Convex nail follows the distal phalanx, not a texture facing the camera.
	var d:Vector3=(Vector3(path[6])-Vector3(path[4])).normalized()
	var axis:Vector3=(Vector3.UP-d*d.y).normalized()
	var tip:Vector3=Vector3(path[5])+axis*.0059*broad
	g.sweep([tip-d*.004,tip-d*.002,tip+d*.003,tip+d*.0045],[.001,.004*broad,.0038*broad,.0015],[.0007,.0012,.0012,.0008],Color("#dbab8b"),d.cross(axis).normalized(),10)
	g.skin_mesh(socket,"ThumbPad" if f==4 else "CurledPhalanx",skin)

func _build_hand(hand:Node3D,s:float,skin:Material,cloth:Material)->void:
	var palm:=Grip.new()
	palm.sweep([Vector3(s*.017,-.044,.050),Vector3(s*.014,-.028,.032),Vector3(s*.015,-.009,.017),Vector3(s*.016,.009,.010),Vector3(s*.018,.020,.006)],[.021,.027,.032,.031,.021],[.017,.019,.021,.016,.010],Color("#b9805f"),Vector3.RIGHT,22)
	palm.sweep([Vector3(s*.023,-.021,.025),Vector3(s*.031,-.008,.014),Vector3(s*.033,.005,.000),Vector3(s*.028,.013,-.017)],[.007,.014,.014,.007],[.006,.012,.013,.005],Color("#bb835f"),Vector3.RIGHT,16)
	palm.skin_mesh(hand,"PalmAndThenar",skin)
	var sleeve:=Grip.new()
	var route:=[Vector3(s*.061,-.146,.135),Vector3(s*.053,-.116,.113),Vector3(s*.052,-.099,.099),Vector3(s*.039,-.080,.088),Vector3(s*.033,-.068,.076),Vector3(s*.030,-.055,.066),Vector3(s*.024,-.043,.054)]
	sleeve.sweep(route,[.046,.049,.043,.049,.043,.038,.032],[.035,.042,.032,.040,.032,.031,.027],tint.lightened(.26),Vector3.RIGHT,22,true)
	var w:=Vector3(s*.023,-.045,.054);var e:=Vector3(s*.016,-.029,.037)
	sleeve.sweep([w,w.lerp(e,.18),w.lerp(e,.78),e],[.036,.037,.031,.030],[.030,.031,.026,.025],Color("#66736c"),Vector3.RIGHT,22,true)
	# Double-turned rolled hem; a faded contrast stitch stops at the cuff placket.
	sleeve.sweep([w.lerp(e,.77),w.lerp(e,.85),w.lerp(e,.96)],[.032,.032,.0308],[.0263,.027,.0258],Color("#ae9b70"),Vector3.RIGHT,22)
	sleeve.skin_mesh(hand,"StormCuff",cloth)

func _paint(c:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.emission_enabled=true
	m.emission=c*.19
	m.emission_energy_multiplier=.35
	m.roughness=.88
	return m

func _bone(name_for_bone:String,parent:int,position_at:Vector3)->int:
	rig.add_bone(name_for_bone)
	var id:=rig.get_bone_count()-1
	rig.set_bone_parent(id,parent)
	rig.set_bone_rest(id,Transform3D(Basis.IDENTITY,position_at))
	rig.reset_bone_pose(id)
	return id

func _socket(id:int)->BoneAttachment3D:
	var socket:=BoneAttachment3D.new()
	rig.add_child(socket)
	socket.bone_idx=id
	return socket

func pose(phase:float,walk:float,recoil:float,reduced:bool)->void:
	if reduced: return
	for i in wrists.size():
		var side:float=1. if i else -1.
		var turn:=Vector3(.02+sin(phase)*.045*walk-recoil*.14,side*.10,side*(.07-recoil*.04))
		rig.set_bone_pose_rotation(wrists[i],Quaternion.from_euler(turn))
	for d in digits.size():
		var thumb:=d%5==4
		var flex:float=(.26 if thumb else .12)+recoil*(.30 if thumb else .15)
		rig.set_bone_pose_rotation(digits[d],Quaternion(Vector3.RIGHT,flex))
