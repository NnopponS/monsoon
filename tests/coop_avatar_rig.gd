extends SceneTree
## No game/network dependency; verifies all four real models and the runtime skin.
const ROLE=preload("res://src/systems/classes.gd")
const AV=preload("res://src/systems/coop_avatar.gd")
var failures:=0
var checks:=0
var party:Array[Node3D]=[]

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1;printerr("FAIL: "+what)

func run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	for i in range(4):
		var id:String=["listener","keeper","warden","runner"][i]
		var spec:=ROLE.get_role(id)
		var a:Node3D=AV.new()
		stage.add_child(a)
		a.position=Vector3(float(i)*1.36-2.04,0,0)
		a.build("p"+str(i+1),Color(spec.color),String(spec.en),id)
		a.set_process(false)
		party.append(a)
	await process_frame
	for a:Node3D in party:
		var skin_rig:Skeleton3D=a.body
		var id:=String(skin_rig.get("role"))
		check(skin_rig.get_bone_count()==19,id+" 19 mapped bones")
		for side in ["L","R"]:
			for joints in [["thigh_","knee_"],["knee_","ankle_"],["arm_","elbow_"],["elbow_","wrist_"]]:
				var parent:=skin_rig.find_bone(joints[0]+side)
				var child:=skin_rig.find_bone(joints[1]+side)
				check(parent>=0 and child>=0 and skin_rig.get_bone_parent(child)==parent,id+" parent joint "+joints[1]+side)
		var sleeve:MeshInstance3D=skin_rig.get_node("SleeveR")
		var links:PackedFloat32Array=sleeve.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
		check(sleeve.skin.get_bind_count()==19 and sleeve.get_node(sleeve.skeleton)==skin_rig,id+" real skin bound to rig")
		var blended:=false
		for w:float in links:
			if w>.45 and w<.55: blended=true;break
		check(blended,id+" elbow mesh includes blended bone weights")
		var face:MeshInstance3D=skin_rig.get_node("SculptedFace")
		var face_arrays:Array=face.mesh.surface_get_arrays(0)
		check(face.skin.get_bind_count()==19 and face.get_node(face.skeleton)==skin_rig,id+" face is genuinely rigged")
		check(face_arrays[Mesh.ARRAY_VERTEX].size() in range(500,850) and not face_arrays[Mesh.ARRAY_COLOR].is_empty(),id+" bounded sculpt and painted complexion")
		check(skin_rig.has_node("TrouserYoke"),id+" fitted pants join the waist")
		var gear:MeshInstance3D=skin_rig.get_node("FittedEquipment")
		check(gear.mesh.get_surface_count()<=12 and gear.skin.get_bind_count()==19,id+" accessories use bounded material batches and real skin")
		for mesh_name in ["SleeveR","TrouserL"]:
			var garment:MeshInstance3D=skin_rig.get_node(mesh_name)
			var data:Array=garment.mesh.surface_get_arrays(0)
			var i:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var facing:Vector3=(v[i[1]]-v[i[0]]).cross(v[i[2]]-v[i[0]])
			check(facing.dot(n[i[0]]+n[i[1]]+n[i[2]])<0.,id+" "+mesh_name+" uses the verified clockwise front winding")
		var knee:=skin_rig.find_bone("knee_L")
		var hand:=skin_rig.find_bone("wrist_R")
		var old_arm:=skin_rig.get_bone_global_pose(hand)
		var old_knee:=skin_rig.get_bone_pose_rotation(knee)
		for tick in range(25):skin_rig.animate_gait(.016,5.8+float(party.find(a))*.35)
		skin_rig.force_update_all_bone_transforms()
		var new_knee:=skin_rig.get_bone_pose_rotation(knee)
		var new_arm:=skin_rig.get_bone_global_pose(hand)
		check(not is_equal_approx(absf(old_knee.dot(new_knee)),1.),id+" knees rotate during gait")
		check(not is_equal_approx(old_arm.origin.distance_to(new_arm.origin),0.),id+" gear-hand joint moves during gait")
		var waist:=skin_rig.get_bone_global_pose(0).origin
		check(waist.y>.88 and waist.y<.98,id+" cosmetic gait does not displace network root")
		for tick in range(15):skin_rig.animate_gait(.032,0.)
		var idle_arm:=skin_rig.get_bone_pose_rotation(skin_rig.find_bone("arm_R"))
		a.play_signal()
		skin_rig.animate_gait(.16,0.)
		var ready_arm:=skin_rig.get_bone_pose_rotation(skin_rig.find_bone("arm_R"))
		check(idle_arm.angle_to(ready_arm)>.65,id+" verified signal lifts the tool arm")
		for tick in range(8):skin_rig.animate_gait(.10,0.)
		check(idle_arm.angle_to(skin_rig.get_bone_pose_rotation(skin_rig.find_bone("arm_R")))<.1,id+" gesture relaxes back to idle")
	for a:Node3D in party:
		var arms:Skeleton3D=a.body
		for tick in range(15+5*party.find(a)):arms.animate_gait(.024,7.8)
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name()!="headless":
		await capture(stage)
	var first:Node3D=party[0]
	var last:=ROLE.get_role("runner")
	var here:=first.position
	first.set_role("runner",Color(last.color),String(last.en))
	check(first.body.role=="runner" and first.position==here,"role correction preserves net position")
	first.move_to(here+Vector3(0,0,2),.5)
	first._process(.1)
	check(first.position.z>here.z and is_equal_approx(first.target_yaw,.5),"remote movement remains interpolated with same contract")
	print("Avatar rig: "+str(checks)+" checks, "+str(failures)+" failed")
	quit(1 if failures else 0)

func capture(stage:Node3D)->void:
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.position=Vector3(1.4,2.55,-7.2)
	cam.look_at(Vector3(0,.94,0))
	cam.fov=43.0;cam.current=true
	var light:=DirectionalLight3D.new()
	stage.add_child(light)
	light.rotation_degrees=Vector3(-40,143,0)
	light.light_color=Color("#fff0d5");light.light_energy=1.23
	var bounce:=OmniLight3D.new()
	stage.add_child(bounce)
	bounce.position=Vector3(-3,2,-2)
	bounce.light_color=Color("#a2dbdb");bounce.light_energy=2.4;bounce.omni_range=11.
	var floor:=MeshInstance3D.new();var plane:=PlaneMesh.new()
	plane.size=Vector2(26,26);floor.mesh=plane;floor.position.y=-.04
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color("#253134");surface.roughness=.91;floor.material_override=surface;stage.add_child(floor)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var capture_image:=root.get_texture().get_image()
	check(capture_image.save_png("/tmp/monsoon-avatar-party.png")==OK,"native camera captures the four assembled rigs")
