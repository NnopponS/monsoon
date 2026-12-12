extends SceneTree
func _initialize():
	var main=load("res://src/main.gd").new()
	root.add_child(main)
	await process_frame;await process_frame;await process_frame
	main.inv.stage="act3"
	for q in ["chamber_hatch","chamber_valve","chamber_bundles","chamber_tapes","chamber_exit"]:
		if not main.marks.has(q):
			print(q," MISSING from marks");continue
		var pos:Vector3=(main.marks[q] as Node3D).global_position
		main.p.global_position=pos+Vector3(0.3,0.1,0.3)
		main.p.face(pos)
		await process_frame;await process_frame
		var near:String=main.nearest_to_player()
		print(q," -> ","OK" if near==q else "BLOCKED by "+str(near))
	quit(0)
