extends SceneTree
## Native checks on the animated asset actually used by the Chapter 1 dock.
var checks:=0
var bad:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:bad+=1;printerr("FAIL ",label)
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate();root.add_child(g);current_scene=g
	await physics_frame;await physics_frame
	g.inv.stage="listen";g.sheet("tune")
	await process_frame;await process_frame
	var ghost:Node3D=g.actors.ghost
	ck(ghost.is_visible_in_tree(),"real pier target visible")
	var anim:=ghost.find_children("*","AnimationPlayer",true,false).front() as AnimationPlayer
	var anim_name:StringName=anim.get_animation_list()[0]
	var clip:=anim.get_animation(anim_name)
	ck(anim_name=="Presence" and clip.get_track_count()==5,"original Presence and all five channels")
	for data in [
		["Arm trailing behind",Vector3(-.162,-.57,-.100),[Vector3(-.2028,-.6199,-.1086),Vector3(-.1876,-.6404,-.1162),Vector3(-.1607,-.6423,-.1185),Vector3(-.1311,-.6292,-.1186),Vector3(-.1911,-.5483,-.1146)]],
		["Offered boat ticket",Vector3(.253,-.160,.384),[Vector3(.303,-.1535,.41190),Vector3(.269,-.165,.409),Vector3(.250,-.190,.440),Vector3(.231,-.206,.439),Vector3(.313,-.153,.42430)]]
	]:
		var m:=ghost.find_child(data[0],true,false) as MeshInstance3D
		ck(m!=null,"source arm animated node: "+data[0])
		if not m:continue
		var arrays:=m.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		ck(vertices.size()>1150,"continuous palm plus sculpted fingers: "+data[0])
		for tip:Vector3 in data[2]:
			var nearest:=INF
			for point:Vector3 in vertices:nearest=minf(nearest,tip.distance_to(point))
			ck(nearest<=.008,"anatomical finger pad near expected fingertip: "+data[0]+" "+str(tip))
		for at:float in [0.,clip.length*.25,clip.length*.5,clip.length*.75]:
			anim.seek(at,true)
			var mid:Vector3=m.to_global(data[1])
			var cam:Camera3D=g.view_cam
			var pixel:Vector2=cam.unproject_position(mid)
			var viewport:=cam.get_viewport().get_visible_rect()
			ck(cam.is_position_in_frustum(mid) and viewport.has_point(pixel),"hand in real listening camera: "+data[0])
			var local:Vector2=pixel/viewport.size
			if at==0.:print(data[0]," projected center ",local," verts ",vertices.size())
	g.queue_free();await process_frame
	print("Chapter 1 river spirit hands, animated dock framing: ",checks," checks; ",bad," failed")
	quit(int(bad>0))
