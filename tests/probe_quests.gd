extends SceneTree

func _initialize():
	var main=load("res://src/main.gd").new()
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame
	# force free-roam stage so quest targets are live
	main.inv.stage="investigate"
	var qs:Array=[]
	for k in main.marks.keys():
		if str(k).begins_with("q_"): qs.append(k)
	qs.sort()
	var bad:Array=[]
	for q in qs:
		var pos:Vector3=(main.marks[q] as Node3D).global_position
		main.p.global_position=pos+Vector3(0.4,0.1,0.4)
		main.p.face(pos)
		await process_frame
		await process_frame
		var near:String=main.nearest_to_player()
		var status:="OK" if near==q else "BLOCKED("+near+")"
		if near!=q: bad.append(q)
		print(q," at ",pos," -> ",status)
	print("RESULT: ",qs.size()-bad.size(),"/",qs.size()," reachable; bad: ",bad)
	quit(0)
