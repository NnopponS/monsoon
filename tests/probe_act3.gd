extends SceneTree
func _initialize():
	var main=load("res://src/main.gd").new()
	root.add_child(main)
	for i in 4: await process_frame
	main.inv.stage="act3"
	# simulate: hatch -> bundles -> valve
	for step in ["chamber_hatch","chamber_bundles","chamber_valve"]:
		var mk=main.marks[step]
		main.p.global_position=mk.global_position+Vector3(0,0.01,0.45)
		main.p.face(mk.global_position)
		await process_frame;await process_frame
		var near:String=main.nearest_to_player()
		print(step," near=",near)
		main.interact()
		# drain canon
		for i in 60:
			if main.page!="canon":break
			var cb=main.ui.buttons.get_child(0)
			if cb.get_meta("choice")!="canon_next":break
			cb.pressed.emit()
			await process_frame
		for i in 6: await process_frame
		print("  after: page=",main.page," A305=",main.has_meta("canon_A305")," A4=",main.has_meta("canon_A4_done")," stage=",main.inv.stage)
	quit(0)
