extends SceneTree
const V:=preload("res://src/world/village_npcs.gd")
const WORLD:=preload("res://src/core/world.gd")
const A:=preload("res://src/story/narrative_props.gd")
var checks:=0
var fail:=0
func c(ok:bool,key:String)->void:
	checks+=1
	if not ok:
		fail+=1
		printerr("FAIL ",key)
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var terrain:=WORLD.new()
	root.add_child(terrain)
	terrain.build_world()
	var village:=V.new()
	root.add_child(village);village.build();village.build()
	c(village.get_child_count()==3,"build is idempotent")
	c(village.actor("yaem").visible and village.actor("rit").visible and not village.actor("fon").visible,"Fon is absent before the story gate")
	c(village.display_name("yaem","en")=="Teacher Yaem" and village.display_name("fon","th")=="ฝน","bilingual stable role names")
	c(village.actor("none")==null,"unknown id is not a villager")
	await physics_frame
	await physics_frame
	var coll:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.28;capsule.height=1.70
	coll.shape=capsule;coll.collision_mask=1
	var state:=village.get_world_3d().direct_space_state
	for id:String in V.ORDER:
		var candidate:=village.actor(id)
		var at:Vector3=candidate.position
		c(at.is_equal_approx(V.POSITIONS[id]),"deterministic coordinates "+id)
		c(candidate.find_children("*","CollisionObject3D",true,false).is_empty(),"nonblocking actor "+id)
		coll.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.904)
		c(state.intersect_shape(coll,1).is_empty(),"center not inside world geometry "+id)
		var floor:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.53,at+Vector3.DOWN*.21,1)
		c(not state.intersect_ray(floor).is_empty(),"walkable floor "+id)
		var good:=0
		for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			coll.transform=Transform3D(Basis.IDENTITY,at+d*3.2+Vector3.UP*.905)
			coll.motion=-d*3.2
			var frac:=state.cast_motion(coll)
			if frac.size()==2 and frac[0]>.999:good+=1
		c(good>=2,"approachable from multiple street sides "+id)
		for p:Vector3 in A.POSITIONS.values():
			c(at.distance_to(p)>5.3,"no overlap with authored evidence "+id)
		var figure:=candidate.get_node("HandmadeFigure") as MeshInstance3D
		var skeleton:=figure.get_node(figure.skeleton) as Skeleton3D
		c(figure.mesh.get_surface_count()==1 and figure.skin.get_bind_count()==skeleton.get_bone_count(),"real one-draw weighted figure "+id)
		var verts:Array=figure.mesh.surface_get_arrays(0)
		var triangle_count:=int(float(verts[Mesh.ARRAY_INDEX].size())/3.0)
		c(triangle_count>1500 and triangle_count<=29000,"character detail mesh budget")
		c(verts[Mesh.ARRAY_BONES].size()==verts[Mesh.ARRAY_VERTEX].size()*4,"weights on all real geometry")
		var leg_bones:=0
		var weighted_leg_bones:=0
		for side:String in ["L","R"]:
			for part:String in ["Thigh","Knee","Ankle"]:
				var bone_index:=skeleton.find_bone(part+side)
				if bone_index>=0:
					leg_bones+=1
					if verts[Mesh.ARRAY_BONES].count(bone_index)>0: weighted_leg_bones+=1
		c(leg_bones==6,"villager rig has articulated legs "+id)
		c(weighted_leg_bones==6,"villager lower mesh is weighted to articulated legs "+id)
		print(id,": ",triangle_count," triangles / ",skeleton.get_bone_count()," bones")
		if not candidate.visible: continue
		var head:=skeleton.find_bone("Head")
		var before:=skeleton.get_bone_pose_rotation(head)
		village.greet(id,candidate.global_position+Vector3.RIGHT*2.+Vector3.BACK*2.)
		village._animate(id,.15,false)
		c(not skeleton.get_bone_pose_rotation(head).is_equal_approx(before),"living in-world response "+id)
	village.set_fon_visible(true)
	c(village.actor("fon").visible,"show Fon after restoration")
	village.set_fon_visible(false)
	c(not village.actor("fon").visible,"reset/leave clears conditional resident")
	village.queue_free();terrain.queue_free()
	await process_frame
	print("Village figures: ",checks," checks; ",fail," failures")
	quit(fail)
