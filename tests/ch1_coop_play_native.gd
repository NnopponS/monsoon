extends SceneTree
## Run via tests/ch1_coop_play_native.py (two separate Godot processes, real WS).
var g
var lead:=false
var shared:String
var step:=""
var beats:={}
var checks:=0
var publish:=false
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->void:
	assert(ok,label)
	checks+=1;print("OK ",label)
func wait_for(test:Callable,label:String,seconds:=8.)->void:
	var end:=Time.get_ticks_msec()+roundi(seconds*(4000. if OS.get_environment("MONSOON_SHOT")!="" else 1000.))
	while not test.call() and Time.get_ticks_msec()<end:
		await process_frame
	if not test.call():
		printerr("FAIL ",label," ",step," ",g.page," ",g.inv.stage," ",g.coop_play.latest," ",g.p.global_position);quit(1)
		await process_frame
	check(true,label)
func touch(path:String):
	var f:=FileAccess.open(shared+"/"+path,FileAccess.WRITE);f.store_string("ready");f.close()
func exists(path:String)->bool:return FileAccess.file_exists(shared+"/"+path)
func observe(_dt):
	if is_instance_valid(g) and g.opening:beats[g.opening.beat]=true
	return false
func _process(dt):return observe(dt)
func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func mark(k:String)->Vector2:return xz(g.world.find_child(k,true,false).global_position)
func walk(dest:Vector2):
	var start:=Time.get_ticks_msec()
	for i in 600:
		var pos:Vector3=g.p.global_position
		if dest.distance_to(xz(pos))<.18:break
		g.p.face(Vector3(dest.x,pos.y,dest.y))
		g.p.stick=Vector2(0,-1)
		await physics_frame
		if Time.get_ticks_msec()-start>9000:break
	g.p.stick=Vector2.ZERO
	for i in 12:await physics_frame
	check(dest.distance_to(xz(g.p.global_position))<.39,"walked terrain to "+str(dest))
func open(k:String,panel:String):
	var mark_node:Node3D=g.world.find_child(k+"_sight" if k in ["ledger","mali"] else k,true,false)
	g.p.face(mark_node.global_position)
	await create_timer(.25).timeout
	check(g.nearest_to_player()==k,"real eye/feet target "+k)
	g.interact()
	await wait_for(func():return g.page==panel,"guest opened "+panel)
func action(code:String,new_page:String):
	await create_timer(.18).timeout
	g.act(code)
	await wait_for(func():return g.page==new_page,"host validated "+code)
func aisle(inward:bool):
	var door:=mark("mali_door")
	var path:Array=[Vector2(0,door.y),Vector2(-5.5,door.y),door]
	if not inward:path.reverse()
	for d in path:await walk(d)
func dock_route():
	if lead:
		await walk(Vector2(0.,4.5));await walk(Vector2(0.,-9.));await walk(Vector2(0.,-13.));await walk(Vector2(-5.,-13.5))
		await wait_for(func():return exists("at_pier"),"guest reaches the shared pier")
		g.p.face(g.marks.ghost.global_position);g.interact()
		await wait_for(func():return exists("tuning"),"guest sees tune cutaway and recorder")
		for band in ["band2","band1","band3"]:
			g.act(band);await create_timer(.27).timeout
		await walk(Vector2(-3.3,-13.3));g.p.face(g.marks.dock.global_position)
		await wait_for(func():return exists("at_bell"),"guest physically reaches bell post")
		g.interact()
		check(g.inv.stage=="fight","host starts live M05 encounter from dock")
		await walk(Vector2(-3.15,-12.22))
		await wait_for(func():return g.boatman.interrupts==1,"guest calls first successful bell from beside post",15.)
		await wait_for(func():return g.boatman.phase=="recovery","second bell window opens",10.)
		g.combat_action("bell")
		await wait_for(func():return g.page=="boatman_rope","actual two-player bell interrupts unlock rope decision")
		await wait_for(func():return exists("rope"),"guest sees shared rope cutscene")
		g.act("take_rope" if publish else "copy_rope");await create_timer(.3).timeout
		await walk(Vector2(-3.3,-13.3));g.p.face(g.marks.dock.global_position);g.interact()
		check(g.inv.result==("broadcast" if publish else "witness"),"host reaches actual Chapter 1 "+g.inv.result+" ending")
		await wait_for(func():return exists("ending"),"ending reached on both processes")
	else:
		await aisle(false);await walk(Vector2(0.,-13.));touch("at_pier")
		await wait_for(func():return g.page=="tune","host opens ghost recorder; guest sees cutaway",20.)
		check(g.recorder_view.drawn,"recorder raised in guest player's view")
		touch("tuning")
		await wait_for(func():return g.inv.stage=="rally","three host-authoritative tune groups completed")
		await walk(Vector2(-3.15,-12.20))
		touch("at_bell")
		await wait_for(func():return g.inv.stage=="fight" and g.boatman.phase=="recovery","remote combat phase reaches recovery",15.)
		g.combat_action("bell")
		await wait_for(func():return g.boatman.interrupts==1,"first guest bell echoed authoritatively")
		await wait_for(func():return g.page=="boatman_rope","rope unlock mirrored",15.)
		touch("rope")
		await wait_for(func():return g.page=="done","guest sees completed chapter",15.)
		check(g.inv.result==("broadcast" if publish else "witness") and g.inv.rope_choice==("take_rope" if publish else "copy_rope") and g.inv.anchor_damage==(1 if publish else 0),"exact ending and rope consequences replicated")
		var knot=g.boatman_view.get_node("SlipBellPost/KnottedMarkedEvidence")
		check(knot.is_visible_in_tree()==(not publish),"real displayed rope matches authoritative take/copy")
		touch("ending")
func extra_route():
	var a=g.inv
	if lead:
		await wait_for(func():return a.stage=="decide","three physical guest document choices and evidence comparison replicated",90.)
		check(a.facts==a.CORRECT,"three exact evidence records replicated")
		await wait_for(func():return exists("host_choice"),"guest verified trust decision cannot be made by guest")
		g.act("publish" if publish else "copy")
		await wait_for(func():return exists("guest_consequence"),"guest observed host-only consequential choice")
	else:
		await walk(Vector2(0.,4.5));await aisle(true);await walk(mark("mali_approach"))
		await open("mali","talk");await action("ask","ask");await action("meet","")
		check(a.stage=="investigate","host and guest reached investigation")
		await walk(mark("ledger_approach"));await open("ledger","ledger");await action("last_truck","")
		await aisle(false);await walk(Vector2(0.,-9.));await open("notice","notice");await action("upper_only","")
		await walk(Vector2(0.,-13.));await walk(Vector2(-3.6,-13.));await open("crate","crate");await action("lower_three","")
		check(a.facts==a.CORRECT and a.stage=="compare","all three evidence objects independently found and marked")
		await walk(Vector2(0.,-13.));await aisle(true);await walk(mark("mali_approach"))
		await open("mali","compare");await action("received_after","decide")
		g.act("publish");await create_timer(.3).timeout
		check(a.choice=="" and a.stage=="decide","guest cannot choose publish or change trust")
		touch("host_choice")
		await wait_for(func():return a.stage=="listen","host choice drives guest forward")
		check(a.choice==("publish" if publish else "copy") and a.trust==(0 if publish else 1),"trust consequence replicated")
		touch("guest_consequence")
func run():
	lead=OS.get_environment("MONSOON_TEST_ROLE")=="host"
	publish=OS.get_environment("MONSOON_TEST_ENDING")=="broadcast"
	shared=OS.get_environment("MONSOON_TEST_DIR")
	g=load("res://main.tscn").instantiate();root.add_child(g);current_scene=g
	await process_frame
	g.open_online_lobby()
	var c=g.room_client
	check(c.configure(OS.get_environment("MONSOON_TEST_URL")),"loopback relay configured")
	if lead:
		check(c.create_room("ขิม"),"create room")
		await wait_for(func():return c.room_code!="","received real room code")
		var f:=FileAccess.open(shared+"/room",FileAccess.WRITE);f.store_string(c.room_code);f.close()
		await wait_for(func():return c.players.size()==2,"two real players")
		check(c.start_game(),"host starts")
	else:
		await wait_for(func():return exists("room"),"wait for host")
		check(c.join_room(FileAccess.get_file_as_string(shared+"/room"),"อ้อม"),"join room")
	await wait_for(func():return g.page=="p00" and g.coop_play.active,"synchronized opening")
	await wait_for(func():return g.coop_play.peers.size()==1,"remote model exists only for other player")
	var peer:Node3D=g.coop_play.peers.values()[0]
	check(peer.find_children("*","Skeleton3D",true,false).size()>0,"real skinned GLB, not placeholder")
	if lead:
		await wait_for(func():return exists("at_opening"),"guest viewing opening")
		for beat in ["package","phone","fon","unsigned","doubt","departure"]:
			if beat=="unsigned":await wait_for(func():return g.opening.clue_finished,"unsigned tape timed cue")
			check(g.opening.beat==beat,"host opening "+beat)
			await create_timer(1.2 if OS.get_environment("MONSOON_SHOT")!="" else .34).timeout
			g.act("p00_next")
		await wait_for(func():return g.page=="shutter","guest physically targets and opens shared latch sheet")
		await wait_for(func():return g.inv.stage=="meet" and g.world.gate_is_passable(),"guest slides bolt; host gate collider releases")
		await wait_for(func():return exists("finished"),"guest verified open shutter and objective")
	else:
		g.act("p00_next")
		check(g.opening.beat=="package","guest cannot skip host beat")
		touch("at_opening")
		await wait_for(func():return g.page=="","host departs; guest market camera and movement restored",15.)
		check(beats.size()==6,"all six story beats mirrored")
		check(not g.p.locked and g.p.cam.current and peer.is_visible_in_tree(),"guest has own first-person camera, visible companion")
		check(g.p.global_position.distance_to(peer.global_position)>.44,"independent spawn positions")
		g.p.face(g.marks.barrier.global_position)
		check(g.nearest_to_player()=="barrier","actual market shutter targeted in range")
		g.interact()
		await wait_for(func():return g.page=="shutter","host-authorized guest inspection mirrored")
		check(not g.ui.buttons.get_child(0).disabled,"guest has active shared latch choice")
		g.act("lift")
		await wait_for(func():return g.inv.stage=="meet" and g.world.gate_is_passable(),"actual market gate passable and quest mirrored")
		check(g.ui.quest.text.contains("มะลิ") or g.ui.quest.text.contains("Mali"),"shared objective is visible")
		touch("finished")
	if OS.get_environment("MONSOON_SHOT")!="":
		if lead:
			await walk(Vector2(.45,8.05))
			g.p.face(Vector3(-.86,0,11.9))
			touch("posed")
			await wait_for(func():return exists("photo"),"guest captured live frame",25.)
		else:
			await wait_for(func():return exists("posed"),"host walked inside the gate")
			g.p.face(peer.global_position)
			g.p.look_delta(Vector2(0,60))
			for i in 6:await RenderingServer.frame_post_draw
			var image:Image=root.get_texture().get_image()
			check(image.save_png(OS.get_environment("MONSOON_SHOT"))==OK,"real guest framebuffer saved")
			touch("photo")
	if OS.get_environment("MONSOON_TEST_ROUTE")=="extended":await extra_route()
	if OS.get_environment("MONSOON_TEST_ROUTE")=="extended":await dock_route()
	if not lead:await create_timer(.3).timeout
	print("PASS INTEGRATED COOP ",OS.get_environment("MONSOON_TEST_ROLE")," ",checks)
	if is_instance_valid(g):
		g.coop_play.stop_session()
		g.room_client.leave_room()
	quit(0)
