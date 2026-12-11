extends SkeletonModifier3D
## A single conversational beat. Positions come from the physical book on the counter.
## SkeletonModifier applies *after* Idle_Breathe and restores the source pose each frame.

var book:Node3D
var t:=-1.0
var reduced:=false
var ids:Dictionary={}
const LENGTH:=2.95

static func attach_to(actor:Node3D, ledger:Node3D):
	if not actor or not ledger:return null
	var skeletons:=actor.find_children("*","Skeleton3D",true,false)
	if skeletons.is_empty():return null
	var sk:=skeletons[0] as Skeleton3D
	var gesture=load("res://src/ch1_mali_gesture.gd").new()
	for id in ["neck","head","arm_L","elbow_L","wrist_L","arm_R","elbow_R","wrist_R"]:
		gesture.ids[id]=sk.find_bone(id)
		if gesture.ids[id]<0:
			gesture.free()
			return null
	gesture.name="MaliLedgerGlance"
	gesture.book=ledger
	sk.add_child(gesture)
	gesture.cancel()
	return gesture

func play(reduce_motion:bool=false):
	reduced=reduce_motion
	t=0.0
	active=true
	set_process(true)

func cancel():
	t=-1.0
	active=false
	set_process(false)

func _process(delta:float):
	if t<0:return
	t+=delta
	if t>=LENGTH:cancel()

func envelope(start:float,peak:float,hold:float,finish:float)->float:
	return smoothstep(start,peak,t)*(1.0-smoothstep(hold,finish,t))

func _process_modification_with_delta(_delta:float)->void:
	var sk:=get_skeleton()
	if t<0 or not sk or not is_instance_valid(book):return
	var local_book:=sk.to_local(book.global_position)
	var head:Transform3D=sk.get_bone_global_pose(ids.head)
	var dir:Vector3=(head.basis.orthonormalized().inverse()*(local_book-head.origin)).normalized()
	# The authored face looks along -Z. Do not twist her away from the listener
	# just to achieve an exact aim at a close, low object.
	var yaw:=clampf(atan2(-dir.x,-dir.z),deg_to_rad(-44),deg_to_rad(44))
	var pitch:=clampf(asin(clampf(dir.y,-1,1)),deg_to_rad(-23),deg_to_rad(13))
	var gaze:=envelope(.05,.63,1.79,2.82)*(.58 if reduced else 1.0)
	for key in ["neck","head"]:
		var bone:int=ids[key]
		var share:=.35 if key=="neck" else .65
		var offset:=Quaternion(Vector3.UP,yaw*share*gaze)*Quaternion(Vector3.RIGHT,pitch*share*gaze)
		sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*offset).normalized())
	if reduced:return
	# The counter is not within reach: keep the upper arm beside her ribs instead of
	# extending the whole chain. Lead briefly with the head, then lift the near
	# forearm in a bent-elbow indication. Only bone rotations change; the wrist
	# has no finger joints so the asset is not asked to point a nonexistent finger.
	var side:="_L" if dir.x<0 else "_R"
	var shoulder_amount:=envelope(.32,1.02,1.58,2.60)
	var forearm_amount:=envelope(.39,1.10,1.74,2.53)
	var elbow:int=ids["elbow"+side]
	_turn_link(sk,ids["arm"+side],elbow,local_book,deg_to_rad(16)*shoulder_amount)
	var elbow_at:=sk.get_bone_global_pose(elbow).origin
	var indicate:=local_book-elbow_at
	if indicate.length_squared()<.00001:return
	indicate=indicate.normalized()
	# A shallow rise at the forward edge of the gesture lets sleeve, forearm and
	# hand read as three different forms above the counter lip.
	indicate.y=clampf(indicate.y+.31,.18,.39)
	_turn_link(sk,elbow,ids["wrist"+side],elbow_at+indicate.normalized(),deg_to_rad(65)*forearm_amount)

func _turn_link(sk:Skeleton3D,bone:int,tip:int,target:Vector3,limit:float):
	if limit<.001:return
	var base:=sk.get_bone_global_pose(bone)
	var link:Vector3=sk.get_bone_global_pose(tip).origin-base.origin
	var dest:=target-base.origin
	if dest.length_squared()<.000001 or link.length_squared()<.000001:return
	var turn:=Quaternion(link.normalized(),dest.normalized())
	var ang:=turn.get_angle()
	if ang<.0001:return
	var step:=Quaternion.IDENTITY.slerp(turn,minf(1.0,limit/ang))
	var par:=sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone,(par.inverse()*step*par*sk.get_bone_pose_rotation(bone)).normalized())
