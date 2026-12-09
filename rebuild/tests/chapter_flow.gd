extends SceneTree
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func run():
	var packed=load("res://main.tscn")
	if not packed:
		quit(2);return
	for branch in ["copy","publish"]:
		var game=packed.instantiate();root.add_child(game)
		await process_frame
		ck(game.marks.size()==10,"ten interaction and cast marks")
		ck(game.actors.size()==5,"all five on-scene cast GLBs instantiated")
		ck(game.ui.modal and game.page=="cover","cover opened")
		ck(game.ui.buttons.get_child_count()==2,"entry button and language")
		api_button(game,"lang");ck(not game.ui.th,"English selectable")
		api_button(game,"begin");ck(not game.p.locked,"player can walk")
		ck(not game.inv.finish(),"no premature ending")
		reach(game,"barrier");api_button(game,"lift");ck(game.inv.stage=="meet","shutter")
		reach(game,"mali");api_button(game,"ask");api_button(game,"meet")
		reach(game,"notice");api_button(game,"no_boats");ck(game.inv.facts.is_empty() and game.inv.attempts==1,"bad reading is rejected without marking")
		api_button(game,"upper_only");reach(game,"crate");api_button(game,"lower_three")
		reach(game,"ledger");api_button(game,"last_truck");ck(game.inv.stage=="compare" and game.inv.facts.size()==3,"three independent records")
		reach(game,"mali");api_button(game,"same_person");ck(game.inv.stage=="compare","unsupported name rejected")
		api_button(game,"received_after");api_button(game,branch);ck(game.inv.stage=="listen","branch enters encounter")
		reach(game,"ghost");api_button(game,"band3");ck(game.inv.pulse_index==0,"bad signal resets")
		for code in ["band2","band1","band3"]:api_button(game,code)
		ck(game.inv.stage=="rally","figure heard and released")
		await process_frame
		ck(game.cast_rallied,"companions move to rendezvous")
		reach(game,"dock");ck(game.inv.stage=="done" and game.page=="done","actual ending UI")
		ck(game.inv.result==("witness" if branch=="copy" else "broadcast"),"distinct ending at shop decision")
		ck(game.ui.buttons.get_child_count()==2,"restart/language offered")
		game.queue_free();await process_frame
	print("MONSOON V2 actual scene, both branches: ",asserts," checks; ",errors.size()," failed.")
	quit(0 if errors.is_empty() else 1)
func reach(game,k:String):
	if not game.marks.has(k):ck(false,"missing "+k);return
	game.p.global_position=game.marks[k].global_position+Vector3(0,0.01,0.45)
	game.p.face(game.marks[k].global_position)
	ck(game.nearest_to_player()==k,"context pick "+k)
	game.interact()
func api_button(game,code:String):
	var options:Array=game.ui.buttons.get_children()
	var i:=0
	match code:
		"lang":
			for index in options.size():
				if options[index].text in ["English","ภาษาไทย"]:i=index
		"upper_only","publish","received_after","band2":i=1
		"band3","same_person":i=2
	if options.size()<=i:
		ck(false,"button missing "+code);return
	options[i].pressed.emit()
