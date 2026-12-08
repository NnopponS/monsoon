extends SceneTree
func _initialize()->void:
	check_scene.call_deferred()
func check_scene()->void:
	var hands=preload("res://src/systems/recorder_hands.gd").new()
	root.add_child(hands)
	await process_frame
	var ok:bool=hands.rig.get_bone_count()==12 and hands.rig.get_child_count()==12
	var poses:Array[Transform3D]=[]
	for socket in hands.rig.get_children():
		ok=ok and socket is BoneAttachment3D and socket.get_child_count()>0
		poses.append(socket.global_transform)
	hands.pose(1.,1.,.75,false)
	hands.rig.force_update_all_bone_transforms()
	await process_frame
	var changed:=0
	for i in hands.rig.get_child_count():
		if not hands.rig.get_child(i).global_transform.is_equal_approx(poses[i]):changed+=1
	ok=ok and changed==12
	print("RECORDER GRIP ",hands.rig.get_bone_count()," bones, ",changed," moving render attachments, ",("PASS" if ok else "FAIL"))
	quit(int(not ok))
