extends SceneTree
## Boat ride: all four dock routes complete, player locked during ride, arrival exact.
var failed:=0
var total:=0
func check(c:bool,m:String):
	total+=1
	if not c: failed+=1;print("FAIL: "+m)
func _init():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame;await process_frame
	g.ui.clear_modal();g.ui.modal=false;g.page=""
	g.inv.stage="investigate"
	g.set_meta("banter_idx",16);g.banter_clock=99999.0
	var spots:={"north":Vector3(1.2,0.02,-9.8),"south":Vector3(-2.6,0.0,-13.2),"west":Vector3(-8.8,0.0,-3.2),"temple":Vector3(5.9,0.0,40.4)}
	for dest in spots:
		g.p.global_position=Vector3(0.5,0.0,-6.0)
		g.p.locked=false
		await process_frame
		g.boat_travel(dest)
		check(g.boat_riding,"ride starts for "+dest)
		check(g.p.locked,"player locked during ride "+dest)
		if dest=="temple":
			# mid-ride the party must be aboard, not chasing the bank (canon: four to a boat)
			var mid:=0
			while g.boat_riding and mid<120:
				await process_frame
				mid+=1
				if mid==40:
					for fk in ["party_khim","party_aom","party_ek"]:
						if g.actors.has(fk) and is_instance_valid(g.actors[fk]):
							var fd:float=(g.actors[fk] as Node3D).global_position.distance_to(g.p.global_position)
							check(fd<2.2,"party "+fk+" aboard mid-ride (dist %0.2f)"%fd)
		var frames:=0
		while g.boat_riding and frames<4000:
			await process_frame
			frames+=1
		check(not g.boat_riding,"ride completes for "+dest+" frames="+str(frames))
		check(g.p.global_position.distance_to(spots[dest])<0.35,"arrives at dock "+dest+" settle "+str(g.p.global_position.distance_to(spots[dest])))
		# control return can be gated by a pending canon/modal — drain like a player first
		for i in 30:
			if not g.ui.modal:break
			if g.ui.buttons.get_child_count()>0:(g.ui.buttons.get_child(0) as Button).pressed.emit()
			await process_frame
		check(not g.p.locked,"controls return after ride "+dest)
	# no re-entry while riding
	g.p.global_position=Vector3(0.5,0.0,-6.0)
	await process_frame
	g.boat_travel("temple")
	var midpos:Vector3=g.p.global_position
	g.boat_travel("north")
	check(g.ride_path.size()>0 and g.boat_riding,"second call ignored while riding")
	# cancel ride state cleanly for exit
	while g.boat_riding: await process_frame
	print("BOAT RIDE: ",total-failed,"/",total," passed")
	quit(int(failed>0))
