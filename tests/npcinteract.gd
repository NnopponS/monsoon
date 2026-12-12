extends SceneTree

func _init():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	await process_frame
	# simulate real free-roam: close cover modal, reach investigate
	game.ui.clear_modal()
	game.ui.modal=false
	game.page=""
	game.inv.stage="investigate"
	var fon=null
	for k in game.marks:
		if k=="npc_fon": fon=game.marks[k];break
	if fon==null:
		for k in game.marks:
			if k.begins_with("npc_"): fon=game.marks[k];break
	print("npc found: ",fon!=null)
	game.p.global_position=fon.global_position+Vector3(0.4,0,0.4)
	game.p.face(fon.global_position)
	await process_frame
	print("nearest: ",game.nearest_to_player())
	print("modal: ",game.ui.modal)
	game.field_prompt()
	print("banter lines: ",game.banter_lines.size())
	for i in 20:
		game._process(0.1)
	print("caption: '",game.ui.caption.text.left(70),"' visible: ",game.ui.caption.visible)
	quit()
