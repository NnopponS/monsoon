extends SceneTree
## Actual imported skin and Idle_Breathe, sampled inside the modifier signal when
## rendered bone transforms exist. A second identical rig supplies the untouched idle.
const GESTURE=preload("res://src/ch1_mali_gesture.gd")
var errs:=0
var checks:=0
var actor:Node3D
var reference:Node3D
var sk:Skeleton3D
var original:Skeleton3D
var base_pose:Transform3D
var target:Node3D
var cue
var peak_turn:=0.0
var reach_gain:=0.0
var snapshot:={}
var hand_side:String
var max_length_error:=0.0
var max_fararm_delta:=0.0
var min_side_clearance:=1.0

func ok(cond:bool,label:String):
	checks+=1
	if not cond:
		errs+=1;printerr("FAIL: ",label)
func _initialize():call_deferred("run")
func bone(sk_:Skeleton3D,id:String)->Transform3D:
	return sk_.global_transform*sk_.get_bone_global_pose(sk_.find_bone(id))
func sample():
	var h:=bone(sk,"head")
	var orig:=bone(original,"head")
	var actual:= -h.basis.z.normalized()
	var idle:= -orig.basis.z.normalized()
	var towards:Vector3=(target.global_position-h.origin).normalized()
	var hand:=bone(sk,"wrist"+hand_side).origin
	var rest_hand:=bone(original,"wrist"+hand_side).origin
	var shoulder:=bone(sk,"arm"+hand_side).origin
	var elbow:=bone(sk,"elbow"+hand_side).origin
	var ref_shoulder:=bone(original,"arm"+hand_side).origin
	var ref_elbow:=bone(original,"elbow"+hand_side).origin
	var upper:=elbow-shoulder
	var fore:=hand-elbow
	var other:="_L" if hand_side=="_R" else "_R"
	var opposite:=bone(sk,"wrist"+other).origin.distance_to(bone(original,"wrist"+other).origin)
	var center:=bone(sk,"chest").origin
	var out_axis:=sk.global_basis.x.normalized()*(1.0 if hand_side=="_R" else -1.0)
	var clearance:=out_axis.dot(elbow-center)
	max_length_error=maxf(max_length_error,maxf(absf(upper.length()-ref_shoulder.distance_to(ref_elbow)),absf(fore.length()-rest_hand.distance_to(ref_elbow))))
	max_fararm_delta=maxf(max_fararm_delta,opposite)
	min_side_clearance=minf(min_side_clearance,clearance)
	snapshot={"upper_m":upper.length(),"fore_m":fore.length(),"elbow_flex_deg":rad_to_deg(upper.angle_to(fore)),
		"elbow_sweep_m":elbow.distance_to(ref_elbow),"hand_y":hand.y,"wrist_to_shoulder":hand.distance_to(shoulder),
		"turn":rad_to_deg(actual.angle_to(idle)),
		"improvement":rad_to_deg(idle.angle_to(towards)-actual.angle_to(towards)),
		"hand":hand.distance_to(rest_hand),
		"towards_book":rest_hand.distance_to(target.global_position)-hand.distance_to(target.global_position)}
	peak_turn=maxf(peak_turn,snapshot.turn)
	reach_gain=maxf(reach_gain,snapshot.towards_book)
func run():
	if OS.has_environment("MALI_GESTURE_SHOTS"):
		await check_integration()
		print("Mali native render: ",checks-errs,"/",checks)
		quit(int(errs>0));return
	var world=load("res://src/khlong_tan.gd").new();root.add_child(world);world.setup()
	var model:=load("res://assets/models/characters/mali.glb") as PackedScene
	target=world.get_node("ledger")
	var anchor:Node3D=world.get_node("mali")
	var seat:=anchor.global_position
	var eye:Vector3=world.get_node("mali_camera").global_position
	for i in 2:
		var a:Node3D=model.instantiate()
		anchor.add_child(a)
		a.look_at(Vector3(eye.x,seat.y,eye.z),Vector3.UP)
		var ap:=a.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		for clip in ap.get_animation_list():
			if "idle" in clip.to_lower():ap.play(clip);break
		if i==0:actor=a
		else:reference=a;a.hide()
	sk=actor.find_children("*","Skeleton3D",true,false)[0]
	original=reference.find_children("*","Skeleton3D",true,false)[0]
	hand_side="_L" if sk.to_local(target.global_position).x<0.0 else "_R"
	cue=GESTURE.attach_to(actor,target)
	ok(cue!=null,"real rig binds")
	if not cue:quit(1);return
	cue.modification_processed.connect(sample)
	base_pose=actor.global_transform
	for i in 5:await process_frame
	cue.play()
	for i in 76:await process_frame
	ok(not snapshot.is_empty(),"Godot emitted a real modifier deformation")
	if snapshot.is_empty():quit(1);return
	ok(snapshot.turn>14.0,"head rotated (>14 degrees)")
	ok(snapshot.improvement>12.0,"face now aimed closer to actual ledger")
	ok(snapshot.towards_book>.10,"near wrist moves at least 10 cm closer to document")
	ok(snapshot.elbow_flex_deg>72 and snapshot.elbow_flex_deg<108,"cozy bent elbow, not full-arm reach")
	ok(snapshot.elbow_sweep_m<.085,"elbow stays near her ribcage (<8.5 cm travel)")
	ok(snapshot.wrist_to_shoulder<.33,"wrist stays in personal space (<33 cm from shoulder)")
	ok(snapshot.hand_y>target.global_position.y+.055,"indicating wrist clears the physical ledger top")
	print("Peak midpoint ",snapshot," bone=",hand_side)
	for i in 130:await process_frame
	ok(not cue.active,"one-shot finished")
	sample()
	ok(snapshot.turn<.15 and snapshot.hand<.002,"returns to actual breathing pose")
	ok(actor.global_transform.is_equal_approx(base_pose),"actor root never moves")
	cue.play(true)
	for i in 70:await process_frame
	ok(snapshot.turn<peak_turn*.8 and snapshot.turn>4.0,"reduced setting uses gentler gaze")
	ok(snapshot.hand<.002,"reduced setting disables arm cue")
	cue.cancel()
	for i in 3:await process_frame
	sample()
	ok(snapshot.turn<.15 and snapshot.hand<.002,"cancel immediately restores breathing")
	cue.play()
	for i in 25:await process_frame
	cue.cancel()
	for i in 3:await process_frame
	sample()
	ok(snapshot.turn<.15 and snapshot.hand<.002,"rapid exit clears pose")
	ok(max_length_error<.00005,"upper and lower arm bone lengths invariant across the entire action")
	ok(max_fararm_delta<.002,"opposite hand remains in original breathing animation")
	ok(min_side_clearance>.13,"near elbow never crosses in front of her apron center")
	print("invariants max length change=",max_length_error,"m, far wrist change=",max_fararm_delta,"m, min lateral elbow=",min_side_clearance,"m")
	world.queue_free()
	await process_frame
	await process_frame
	await check_integration()
	print("Mali real rig: ",checks-errs,"/",checks," max head ° ",peak_turn," distance gain m ",reach_gain)
	quit(int(errs>0))


func check_integration():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in 6:await process_frame
	ok(g.mali_gesture!=null and not g.mali_gesture.active,"registered in actual game, inactive at menu")
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	g.sheet("shutter")
	g.act("lift")
	for i in 72:await process_frame
	g.p.global_position=g.shop_marks.mali_approach.global_position
	g.p.face(g.shop_marks.mali_sight.global_position)
	g.interact()
	ok(g.page=="talk","physical shop interaction opens actual conversation")
	g.act("ask")
	ok(g.page=="ask" and g.mali_gesture.active,"asking activates gesture")
	var folder:=OS.get_environment("MALI_GESTURE_SHOTS")
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("01-ask-start.png"))
	for i in 65:await process_frame
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("02-ask-ledger-glance.png"))
	g.act("meet")
	ok(g.inv.stage=="investigate" and not g.mali_gesture.active and not g.ui.modal,"choosing to examine records restores player control and idle")
	g.queue_free()
	await process_frame
