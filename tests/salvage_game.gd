extends SceneTree
const S = preload("res://src/systems/salvage.gd")
var count:=0
var failed:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,label:String)->void:
	count+=1
	if not ok:
		failed+=1
		printerr("FAIL: "+label)
func run()->void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://test-salvage-"+str(OS.get_process_id())+".json"
	g._new(true)
	var orig:int=g.rpg.fragments
	for item_id in ["stash-0","stash-2","stash-4"]:
		var o:Dictionary={}
		for node in g.nodes:
			if node.id==item_id:o=node;break
		check(o.has("case"),"physical case exists "+item_id)
		if o.is_empty():continue
		g.player.position=Vector3(o.position)+Vector3.UP
		g._interact()
		check(g.screen=="choice" and g.salvage_id==item_id,"normal interaction opens functional mechanism")
		check(not g.progress.records.has(item_id),"arrival does not give loot")
		var old:int=g.rpg.fragments
		match g.salvage_state.kind:
			"tuner":
				var meter:Control=g.ui.case_meter
				var model:Node3D=meter.model
				check(is_instance_valid(model) and model.get_viewport() is SubViewport,"case uses a genuinely isolated 3D viewport")
				var natural:Vector2=model.design_hit(Vector2(230,117))
				model.orbit(Vector2(100,25))
				model.object.rotation=model.target_rotation
				check(natural.distance_to(model.design_hit(Vector2(230,117)))>1.0,"case rotation changes pointer projection")
				g._action("choice","sal:check")
				check(g.ui.case_meter==meter and meter.model==model and model.target_rotation.length()>.1,"wrong answer keeps the same viewport and case angle")
				check(g.salvage_state.stage==0 and not g.salvage_state.feedback.is_empty(),"false signal does not open")
				g._action("choice","sal:right")
				g._action("choice","sal:right")
				g._action("choice","sal:check")
				check(g.salvage_state.stage==1 and g.rpg.fragments==old,"correct match still needs physical release")
				g._action("choice","sal:open")
			"jumper":
				g._action("choice","sal:send")
				check(g.salvage_state.stage==0 and g.rpg.fragments==old,"unsafe ordering does not pay")
				for key in ["cut","return","send"]:g._action("choice","sal:"+key)
			"latch":
				g._action("choice","sal:pull")
				check(g.salvage_state.stage==0 and g.rpg.fragments==old,"stuck latch resists pulling")
				for key in ["lift","slide","pull"]:g._action("choice","sal:"+key)
		check(g.screen=="play" and g.progress.records.has(item_id) and o.get("case").is_open,"completed case changes the physical world and records loot")
		check(g.rpg.fragments>old,"pays after action sequence")
		var earned:int=g.rpg.fragments
		g._interact()
		check(g.rpg.fragments==earned,"reopening cannot duplicate reward")
	g._screen("play")
	var loose:Dictionary={}
	for candidate in g.nodes:
		if candidate.id=="stash-1":loose=candidate;break
	g.player.position=Vector3(loose.position)+Vector3.UP
	g._interact()
	check(g.screen=="play" and g.progress.records.has("stash-1"),"ordinary loose fragments stay fast")
	check(g.rpg.fragments>orig,"normal inventory credited")
	for i in 12:
		check(S.sealed("stash-"+str(i))==(i%2==0),"only optional special loot gets a lock")
	g.queue_free()
	await process_frame
	print("SALVAGE ",count," checks ",failed," fails")
	quit(int(failed>0))
