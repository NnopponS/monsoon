extends SceneTree

## This test inspects the real mesh payload, not surrogate transform nodes.
var total:=0
var failures:=0

func _initialize()->void: run.call_deferred()

func check(ok:bool,n:String)->void:
	total+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",n)

func _skinned_point(source: Vector3, index: int, bones: PackedInt32Array, weights: PackedFloat32Array, rig: Skeleton3D, skin: Skin)->Vector3:
	var value:=Vector3.ZERO
	for slot in range(4):
		var cursor:=index*4+slot
		var bind:=bones[cursor]
		value+=(rig.get_bone_global_pose(skin.get_bind_bone(bind))*skin.get_bind_pose(bind)*source)*weights[cursor]
	return value

func run()->void:
	var npc=load("res://src/world/merchant.gd").new()
	root.add_child(npc)
	await process_frame
	npc.set_process(false)
	var rig:=npc.get_node_or_null("MaliSkeleton") as Skeleton3D
	var model:=npc.get_node_or_null("MaliSkinnedPortrait") as MeshInstance3D
	check(is_instance_valid(rig) and is_instance_valid(model),"NPC has actual Skeleton3D and skinned mesh")
	if not is_instance_valid(rig) or not is_instance_valid(model):
		quit(1);return
	check(model.get_node_or_null(model.skeleton)==rig and model.skin.get_bind_count()==16,"skin resolves all sixteen bones")
	check(rig.get_bone_parent(rig.find_bone("Hand.L"))==rig.find_bone("Forearm.L"),"native left arm joint chain")
	check(rig.get_bone_parent(rig.find_bone("Brow.R"))==rig.find_bone("Head"),"facial detail follows actual head joint")
	check(npc.has_node("TeakIceCounter") and not (npc.get_node("TeakIceCounter") as MeshInstance3D).skin,"stall geometry remains static")
	var a:=model.mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	check(positions.size()>4000 and positions.size()==colors.size(),"authored detailed colors and geometry retained")
	check(bones.size()==4*positions.size() and weights.size()==bones.size(),"real four-influence mesh payload")
	rig.reset_bone_poses()
	rig.force_update_all_bone_transforms()
	var all_valid:=true
	var blended:=0
	var exact:=true
	for i in positions.size():
		var sum_weights:=0.0
		var active_bones:=0
		for j in 4:
			var bit:=i*4+j
			var w:=weights[bit]
			sum_weights+=w
			active_bones+=1 if w>.012 else 0
			all_valid=all_valid and bones[bit]>=0 and bones[bit]<rig.get_bone_count() and w>=0.0 and w<=1.
		# ArrayMesh skin lanes are stored as UNORM16, which individually
		# quantizes each lane by up to 1/65535 even though authored weights sum to one.
		all_valid=all_valid and absf(sum_weights-1.)<.000066
		blended+=1 if active_bones>=2 else 0
		if i%16==0: exact=exact and _skinned_point(positions[i],i,bones,weights,rig,model.skin).distance_to(positions[i])<.0001
	check(all_valid and blended>200,"normalized multi-joint weights with distributed bends")
	check(exact,"inverse bind transforms reproduce original rest geometry")
	npc._t=1.64
	npc._process(0.0)
	var eye_open:=rig.get_bone_pose_scale(rig.find_bone("Eyes.L")).y
	check(eye_open<.20,"eyelids blink on their own bones")
	npc.greet()
	npc._process(1.1)
	rig.force_update_all_bone_transforms()
	var hand_bone:=rig.find_bone("Hand.L")
	var tip_index:=-1
	for i in positions.size():
		for j in 4:
			if bones[i*4+j]==hand_bone and weights[i*4+j]>.90:
				tip_index=i;break
		if tip_index>=0: break
	check(tip_index>=0 and _skinned_point(positions[maxi(0,tip_index)],maxi(0,tip_index),bones,weights,rig,model.skin).distance_to(positions[maxi(0,tip_index)])>.10,"greeting visibly deforms weighted hand geometry")
	check(absf(rig.get_bone_pose_rotation(rig.find_bone("Head")).x)>.012,"greeting turns actual head")
	npc._process(3.0)
	var settled:=rig.get_bone_pose_rotation(rig.find_bone("UpperArm.L")).get_angle()
	check(npc._hello<0. and settled<.025,"one-shot greeting settles into idle")
	check(npc.catalog("th").size()==5 and npc.catalog("en")[0].price==3,"existing shop stock survives rig changes")
	npc.queue_free();await process_frame
	print("MERCHANT RIG CHECKS ",total," FAILURES ",failures)
	quit(failures)
