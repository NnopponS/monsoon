extends SceneTree
## All five endings must play their full canon epilogue chains and land on the done page.
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func run():
	var packed=load("res://main.tscn")
	if not packed: quit(2);return
	for eid in ["end_E1","end_E2","end_E3","end_E4","end_E5"]:
		var game=packed.instantiate();root.add_child(game)
		await process_frame
		game.inv.stage="rally"
		game.inv.rope_choice="take_rope"
		game.inv.finish()
		game.play_ending(eid)
		ck(game.canon!=null,"%s canon chain started"%eid)
		var lines:=0
		var guard:=0
		while game.canon!=null and guard<400:
			guard+=1
			lines+=1
			game.act("canon_next")
			await process_frame
		ck(guard<400,"%s canon chain terminates"%eid)
		ck(lines>=10,"%s epilogue chain has substance (%d lines)"%[eid,lines])
		ck(game.inv.stage=="done" and game.page=="done","%s lands on done page"%eid)
		print(eid,": ",lines," lines, done=",game.page=="done")
		game.queue_free();await process_frame
	# ending pick offers all five canon endings
	var game2=packed.instantiate();root.add_child(game2)
	await process_frame
	game2.inv.stage="rally"
	game2.sheet("ending_pick")
	var offers:=0
	for b in game2.ui.buttons.get_children():
		if str(b.get_meta("choice","")).begins_with("end_E"): offers+=1
	ck(offers==4,"ending pick offers four endings without spirit care (%d)"%offers)
	game2.set_meta("offerings_placed",3)
	for q in ["sq_kites_done","sq_pots_done","sq_antenna_done","sq_battery_done","sluice_fixed"]: game2.set_meta(q,true)
	game2.sheet("ending_pick")
	offers=0
	for b in game2.ui.buttons.get_children():
		if str(b.get_meta("choice","")).begins_with("end_E"): offers+=1
	ck(offers==5,"ending pick offers all five endings once spirit care is ready (%d)"%offers)
	game2.queue_free();await process_frame
	print("Endings matrix: ",asserts," checks; ",errors.size()," failed.")
	quit(0 if errors.is_empty() else 1)
