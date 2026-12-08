extends SceneTree
var checks:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",why)
func run()->void:
	var g=load("res://main.tscn").instantiate();root.add_child(g)
	await process_frame
	g.rpg.save_path="user://pump-prime-trial-"+str(OS.get_process_id())+".json"
	g._new(true)
	var room:Node3D=g.world.get_node("StormPumpGallery")
	var state:=root.world_3d.direct_space_state
	await physics_frame;await physics_frame
	# Sweep the broken-open doorway all the way to the back of the real room.
	var capsule:=CapsuleShape3D.new();capsule.radius=.29;capsule.height=1.7
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.exclude=[g.player.get_rid()]
	for x:float in [-.62,0.,.62]:
		for i in range(29):
			var spot:=room.to_global(Vector3(x,1.02,9.3-.55*i))
			q.transform=Transform3D(Basis.IDENTITY,spot)
			ck(state.intersect_shape(q,1).is_empty(),"clear entrance/aisle "+str(spot))
	for local:Vector3 in [Vector3(-2.8,.94,2.08),Vector3(-2.8,.94,-4.2),Vector3(3.48,1.17,-3),Vector3(4.90,2.1,0),Vector3(-4.90,2.1,0)]:
		q.transform=Transform3D(Basis.IDENTITY,room.to_global(local))
		ck(not state.intersect_shape(q,1).is_empty(),"solid cover/shell "+str(local))
	for at:Vector3 in [Vector3(-99.8,1.1,77.3),Vector3(-90.5,1.1,80.5),Vector3(-93.5,1.1,85.5),Vector3(-96.5,1.1,85.5),Vector3(-100.6,1.1,79.5),Vector3(-89.4,1.1,82.)]:
		q.transform=Transform3D(Basis.IDENTITY,at)
		ck(state.intersect_shape(q,1).is_empty(),"outdoor optional trial spawn remains clear")
	var nodes:=room.find_children("*","MeshInstance3D",false,false)
	var tris:=0;var batches:=0
	for child:MeshInstance3D in nodes:
		if child.name.begins_with("GalleryBatch"):
			batches+=1;tris+=child.mesh.surface_get_array_index_len(0)/3
	ck(batches<=5 and tris<9000,"bounded draw and triangle count")
	var target:Vector3=room.to_global(room.CTRL)
	var floorpos:Vector3=target+Vector3(0,-1.10,1.10)
	g.player.position=floorpos;g.player.camera.look_at(target)
	ck(g._nearest().get("kind")=="pressure_bypass","real use prompt only within sight of bypass")
	var old:int=g.rpg.fragments;g._interact()
	ck(room.engaged and g.rpg.fragments==old+1 and g.progress.get("gallery_bypass",false),"E opens valve and grants one fragment")
	g._interact()
	ck(g.rpg.fragments==old+1,"repeat use cannot grant duplicates")
	g._write();g._title();g._continue();g.player.position=floorpos;g.player.camera.look_at(target);g._nearest()
	ck(room.engaged and g.progress.get("gallery_bypass",false) and g.rpg.fragments==old+1,"save restores successful pressure route")
	g._new(true);g.player.position=floorpos;g.player.camera.look_at(target);g._nearest()
	ck(not room.engaged and not g.progress.get("gallery_bypass",false),"new game resets optional switch")
	g.player.camera.look_at(g.player.camera.global_position+Vector3.BACK)
	ck(g._nearest().get("kind")!="pressure_bypass","not offered when looking away")
	g.queue_free();await process_frame
	print("PUMP GALLERY: ",checks," checks; ",failed," failures; batches ",batches,", triangles ",tris)
	quit(1 if failed else 0)
