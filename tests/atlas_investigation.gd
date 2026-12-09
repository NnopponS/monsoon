extends SceneTree
## Cross-check a playable route against the physics world and the exact nearby interaction.
var game
var n:=0
var bad:=0
func _initialize()->void:check.call_deferred()
func test(condition:bool,message:String)->void:
	n+=1
	if not condition:bad+=1;printerr("FAIL: ",message)
func frames(k:=4)->void:
	for i in k:await physics_frame
func press(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		root.push_input(e,true)
func click_button(branch:Node,meta:String,expected:String)->bool:
	if not is_instance_valid(branch):return false
	for b:Button in branch.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and b.get_meta(meta,"")==expected:
			b.pressed.emit()
			return true
	return false
func pin(id:String)->Dictionary:
	for m:Dictionary in game.ui.status["markers"]:
		if m.id==id:return m
	return {}
func aim(point:Vector3)->void:
	var at:Vector3=game.player.position
	var dv:Vector3=(at+Vector3.UP*1.61).direction_to(point)
	game.player.yaw=atan2(-dv.x,-dv.z);game.player.pitch=asin(dv.y)
	game.player.rotation.y=game.player.yaw;game.player.camera.rotation.x=game.player.pitch
	await frames()
func follow(path:Array)->bool:
	game.player.position=Vector3(0,.05,16)
	game.player.yaw=0.;game.player.rotation.y=0.
	game.player.set_physics_process(true)
	for stop:Vector2 in path:
		var reached:=false
		for i in 190:
			var pos:=Vector2(game.player.position.x,game.player.position.z)
			if pos.distance_to(stop)<.30:reached=true;break
			game.player.touch_move=(stop-pos).limit_length(1.)
			await physics_frame
		if not reached:
			game.player.touch_move=Vector2.ZERO
			game.player.set_physics_process(false)
			return false
	game.player.touch_move=Vector2.ZERO
	await frames(12);game.player.set_physics_process(false)
	return true
func pin_current(page:Object,u:float,v:float)->void:
	while page.zoom<1.9:page.adjust_zoom(1.25)
	var size:Vector2=page.PAPER_SIZES[page.document_id]
	var target:=Vector2((u-.5)*size.x,(v-.5)*size.y)
	page.pan_page(target-page.pan)
	page.turn("mark")
func compare_cross_pair()->bool:
	var book=game.market_ledger
	var view:Dictionary=book.DEDUCTION.view(book.deduction_snapshot(),book.locale)
	var first:Dictionary={}
	var second:Dictionary={}
	for row:Dictionary in view.pins:
		if first.is_empty():first=row
		elif str(row.get("document",""))!=str(first.get("document","")):
			second=row
			break
	if first.is_empty() or second.is_empty():return false
	if not click_button(book.panel,"playtest_arg","pin:"+str(first.id)):return false
	if not click_button(book.panel,"playtest_arg","pin:"+str(second.id)):return false
	if not click_button(book.panel,"playtest_arg","compare_pins"):return false
	return bool(book.DEDUCTION.view(book.deduction_snapshot(),book.locale).comparison_satisfied)
func check()->void:
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate();root.add_child(game);await process_frame
	game.rpg.save_path="user://shop-atlas-"+str(OS.get_process_id())+".json"
	game._new(true);game.set_process(false);game.player.set_physics_process(false)
	game._action("language","en");await frames()
	press(KEY_M);await frames()
	test(game.screen=="map","M opens the field map")
	game._action("guide_pin","")
	test(str(game.ui.status.route_guidance.get("target","")).begins_with(game.loc("market")),"shop is optional; default route still starts with the main investigation")
	var counter:=pin("mali")
	test(counter.get("title")=="Mali’s shop" and counter.get("service",false),"the chart identifies a real shop without pre-revealing evidence")
	test(pin("market-note-0").is_empty(),"unread quest evidence is never marked")
	var chart:Control=game.ui.live_map
	var base:Vector2=chart.gallery.get_center()
	chart.pin_pixels.clear();chart.pin_pixels.hub=base
	var display:Vector2=chart._ink_badge(base+Vector2(6,0))
	test(display.distance_to(base)>=14. and chart.gallery.has_point(display),"adjacent service gets a clickable annotation instead of covering the hub")
	game._action("guide_pin","mali")
	var route:Dictionary=game.ui.status.route_guidance
	test(route.get("pin")=="mali" and (route.get("available",false) or route.get("arrival",false)),"Mali's physical standing point can be routed or reached")
	var approach:Vector3=counter.get("position",Vector3.ZERO)
	var path:Array=game.route_card.path(Vector2(0,16),Vector2(approach.x,approach.z))
	test(not path.is_empty(),"actual ground route to the approach from the main village path")
	var last:=Vector2(0,16)
	for stage:Vector2 in path:
		test(game.route_card.walkable(last,stage),"every step of counter route clears collision")
		last=stage
	game._action("resume","")
	test(await follow(path),"the real player body follows all mapped curves from the village road")
	var t:Vector3=game.merchant.to_global(Vector3(.1,1.57,.72))
	await aim(t)
	test(game._interaction_focus().get("id")=="mali","arrival admits the same physical talk target, not the wall behind it")
	press(KEY_E);await frames()
	test(game.screen=="shop","actual E from atlas destination opens Mali dialogue")
	var opened:=click_button(game.ui.overlay,"playtest_action","inspect_market_ledger")
	test(opened,"Mali offers the visible receipt inspection action when evidence is unread")
	await frames()
	test(game.screen=="ledger","visible Mali action enters the actual paper inspection")
	if game.screen=="ledger":
		press(KEY_E);await frames()
		press(KEY_E);await frames()
		test(game.market_ledger.stage==2,"physical desk exposes three documents only after moving the token and paper")
		for command:String in ["inspect:bus_strip","turn","turn","compare"]:
			test(click_button(game.market_ledger.panel,"playtest_arg",command),"visible evidence command: "+command)
			if command=="inspect:bus_strip":pin_current(game.market_ledger,.5,.5)
			elif command=="turn":
				if game.market_ledger.document_id=="ferry_notice":pin_current(game.market_ledger,.5,.55)
				elif game.market_ledger.document_id=="ice_receipt":
					pin_current(game.market_ledger,.5,.58)
					pin_current(game.market_ledger,.5,.22)
			await frames()
		test(compare_cross_pair(),"player explicitly compares two pinned records before deduction choices")
		await frames()
		test(not game.progress.market.read.has("market-note-0"),"inspection and comparison alone grant no quest reward")
		test(click_button(game.market_ledger.panel,"playtest_arg","choose:none_crossed"),"player can try the incorrect no-delivery claim")
		await frames()
		test(game.market_ledger.stage==3 and not game.progress.market.read.has("market-note-0"),"wrong inference is retriable with no ledger reward")
		test(click_button(game.market_ledger.panel,"playtest_arg","choose:lower_supply"),"accept only the supported delivery")
		await frames()
		test(game.market_ledger.stage==3 and game.market_ledger.deduction_snapshot().verdict.is_empty(),"selection alone does not silently verify or file evidence")
		test(click_button(game.market_ledger.panel,"playtest_arg","confirm"),"player explicitly confirms the supported delivery")
		await frames()
		test(game.market_ledger.deduction_snapshot().verdict=="lower_supply" and game.market_ledger.stage==3,"verified conclusion waits for player continuation")
		test(click_button(game.market_ledger.panel,"playtest_arg","continue"),"player continues from verified feedback")
		await frames()
		test(game.market_ledger.stage==4 and not game.progress.market.read.has("market-note-0"),"verified conclusion waits for filing")
		test(click_button(game.market_ledger.panel,"playtest_arg","file:route_only"),"file the verified route without exposing the original")
		await frames()
	test(game.progress.market.read.has("market-note-0"),"active investigation records the original clue ID")
	test(game.screen=="shop","inspection returns to the same Aunt Mali conversation")
	game._action("resume","");game._action("language","th");press(KEY_M);await frames()
	test(pin("mali").get("title")=="ร้านป้ามะลิ","Thai shop marker is naturally localized")
	var filed:=pin("market-note-0")
	var matches:bool=false
	for node:Dictionary in game.nodes:
		if node.id=="market-note-0":matches=filed.get("position",Vector3.INF)==node.position
	test(filed.get("clue",false) and filed.get("title")=="ใบรับข้าว · ท่าล่าง" and matches,"filed evidence maps to physical far-market copy without leaking the entry")
	test(str(filed.get("detail","")).contains("เรือโดยสารเที่ยวสุดท้ายงด") and str(filed.get("detail","")).contains("ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก") and not str(filed.get("detail","")).contains("รอยนิ้วมือ"),"localized atlas caption separates canceled service from verified delivery without a private fingerprint")
	test(pin("interior-ticket").get("clue",false)==false,"independent ferry book remains unread")
	game._action("guide_pin","market")
	# Explicit completion state to test the routing transition, not a full chapter playthrough.
	game.progress.market.done=true
	game._status()
	route=game.ui.status.route_guidance
	test(route.get("pin")=="" and str(route.get("target","")).begins_with(game.loc("school")),"a restored main pin clears and guides to the next open story destination")
	test(pin("market").get("done",false),"restored market remains visible as a completed survey landmark")
	test(pin("market-note-0").get("clue",false),"restoration preserves the filed evidence")
	game._action("guide_pin","mali");game._write();game._title();game._continue();await frames();press(KEY_M);await frames()
	test(game.route_card.enabled and game.route_card.target_id=="mali","Continue restores the actual optional vendor route")
	test(pin("market-note-0").get("clue",false),"filed ledger persists through the actual save system")
	var save_path:String=game.rpg.save_path
	game.queue_free();await process_frame;await process_frame
	if FileAccess.file_exists(save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("ATLAS INVESTIGATION CHECKS ",n," FAILURES ",bad)
	quit(1 if bad else 0)
