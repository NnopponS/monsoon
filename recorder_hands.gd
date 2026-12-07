extends Node3D
## Rigid articulated first-person foley rig. A wrist carries the palm and
## fabric cuff; the thumb and four independent fingers articulate at the grip.
var rig := Skeleton3D.new()
var wrists: Array[int] = []
var digits: Array[int] = []
var tint := Color("#32474a")

func _ready()->void:
	rig.name="RecorderGrip"
	add_child(rig)
	var skin:=_paint(Color("#b5815d"))
	var knuckle:=_paint(Color("#a47054"))
	var cloth:=_paint(tint)
	var seam:=_paint(Color("#516971"))
	cloth.albedo_texture=load("res://assets/characters/grip-workwear.png")
	cloth.uv1_scale=Vector3(1.8,1.8,1.)
	for side:float in [-1.,1.]:
		var wrist:=_bone("WristLeft" if side<0 else "WristRight",-1,Vector3(side*.133,-.107,.018))
		wrists.append(wrist)
		var hand:=_socket(wrist)
		_ellipse(hand,Vector3(side*.012,-.007,.011),Vector3(.058,.065,.061),skin)
		var sleeve:=_ellipse(hand,Vector3(side*.043,-.079,.087),Vector3(.083,.164,.076),cloth)
		sleeve.rotation=Vector3(-.64,0,side*.35)
		var edge:=_ellipse(hand,Vector3(side*.024,-.041,.064),Vector3(.068,.058,.065),seam)
		edge.rotation=Vector3(-.44,0,side*.26)
		for f in 4:
			var x:=side*(.000+.013*f)
			var y:=.014-.004*f
			var finger:=_bone(("Left" if side<0 else "Right")+"Finger"+str(f),wrist,Vector3(x,y,.022-.005*f))
			var joint:=_socket(finger)
			var phalanx:=_ellipse(joint,Vector3(-side*.009,.014,0),Vector3(.019,.045-.002*f,.017),skin)
			phalanx.rotation.z=side*.41
			digits.append(finger)
		var thumb:=_bone("LeftThumb" if side<0 else "RightThumb",wrist,Vector3(side*.028,.010,-.018))
		var ts:=_socket(thumb)
		var tip:=_ellipse(ts,Vector3(-side*.008,.017,.006),Vector3(.024,.051,.022),knuckle)
		tip.rotation.z=side*.56
		digits.append(thumb)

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

func _ellipse(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
	var m:=SphereMesh.new()
	m.radial_segments=16;m.rings=9;m.radius=.5;m.height=1.
	var mesh:=MeshInstance3D.new()
	mesh.mesh=m
	mesh.position=at
	mesh.scale=size
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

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
