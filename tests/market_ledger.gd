extends SceneTree
var g
var n:=0
var bad:=0
func ok(v:bool,label:String)->void:
	n+=1
	if not v:bad+=1;printerr("FAIL ",label)
func key(id:Key)->void:
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=id;e.physical_keycode=id;e.pressed=pressed
		root.push_input(e,true)
func settle()->void:
	for i in 3:await process_frame
func buy_key(name:String)->void:
	for node in g.market_ledger.panel.find_children("*","Button",true,false):
		if node is Button and str(node.get_meta("playtest_arg",""))==name:
			node.pressed.emit()
			return
func mouse_at(p:Vector2,pressed:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	e.position=p;e.global_position=p;e.pressed=pressed
	root.push_input(e,true)

func shoulder(pressed:bool)->void:
	var e:=InputEventJoypadMotion.new()
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=.84 if pressed else 0.
	e.device=4
	root.push_input(e,true)

func face_mali()->bool:
	var point:Vector3=g.merchant.to_global(Vector3(.1,1.57,.72))
	for local:Vector3 in [Vector3(.65,0,2.55),Vector3(1.2,0,2.28),Vector3(-.6,0,2.83),Vector3(.25,0,2.61)]:
		var feet:Vector3=g.merchant.to_global(local)
		var aim:Vector3=(feet+Vector3.UP*1.61).direction_to(point)
		g.player.position=feet
		g.player.yaw=atan2(-aim.x,-aim.z);g.player.pitch=asin(aim.y)
		g.player.rotation.y=g.player.yaw;g.player.camera.rotation.x=g.player.pitch
		await physics_frame
		if g._interaction_focus().get("id","")=="mali":return true
	return false

func pin_current(page,u:float,v:float)->void:
	while page.zoom<1.9:page.adjust_zoom(1.25)
	var size:Vector2=page.PAPER_SIZES[page.document_id]
	var target:=Vector2((u-.5)*size.x,(v-.5)*size.y)
	page.pan_page(target-page.pan)
	page.turn("mark")

func compare_cross_pair(page)->bool:
	var view:Dictionary=page.DEDUCTION.view(page.deduction_snapshot(),page.locale)
	var first:Dictionary={}
	var second:Dictionary={}
	for row:Dictionary in view.pins:
		if first.is_empty():first=row
		elif str(row.get("document",""))!=str(first.get("document","")):
			second=row
			break
	if first.is_empty() or second.is_empty():return false
	page.turn("pin:"+str(first.id))
	page.turn("pin:"+str(second.id))
	page.turn("compare_pins")
	return bool(page.DEDUCTION.view(page.deduction_snapshot(),page.locale).comparison_satisfied)

func file_supported_receipt(policy:String)->void:
	var page=g.market_ledger
	buy_key("inspect:bus_strip")
	pin_current(page,.5,.5)
	buy_key("turn")
	pin_current(page,.5,.55)
	buy_key("turn")
	pin_current(page,.5,.58)
	pin_current(page,.5,.22)
	buy_key("compare")
	ok(compare_cross_pair(page),"ledger player explicitly compares two pinned records before deduction choices")
	buy_key("choose:lower_supply")
	ok(page.deduction_snapshot().selection=="lower_supply" and page.deduction_snapshot().verdict.is_empty() and page.flow_state()=="confirm","ledger selection is recorded without verdict or feedback")
	buy_key("confirm")
	ok(page.deduction_snapshot().verdict=="lower_supply" and page.stage==3 and page.flow_state()=="feedback" and g.progress.market.read.is_empty(),"ledger confirmation verifies but does not auto-file")
	buy_key("continue")
	ok(page.stage==4 and page.flow_state()=="file" and g.progress.market.read.is_empty(),"ledger requires explicit continuation before filing")
	buy_key("file:"+policy)

func face(p:Vector3)->void:
	for offset:Vector3 in [Vector3.BACK*2.4,Vector3.RIGHT*2.2,Vector3.LEFT*2.2,Vector3.FORWARD*2.4]:
		var feet:=Vector3(p.x,.05,p.z)+offset
		var facing:=(feet+Vector3.UP*1.61).direction_to(p)
		g.player.position=feet
		g.player.yaw=atan2(-facing.x,-facing.z);g.player.pitch=asin(facing.y)
		g.player.rotation.y=g.player.yaw;g.player.camera.rotation.x=g.player.pitch
		await physics_frame
		if g._interaction_focus().get("id","")=="market-note-0":return
func _initialize()->void:run.call_deferred()
func run()->void:
	# Use a real representative window: the headless server initially reports
	# 64x64, smaller than a pointer target in the responsive shop and ledger.
	root.size=Vector2i(1280,720)
	await settle()
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://market-ledger-%d.json"%OS.get_process_id()
	g._new(true)
	g.set_process(false);g.player.set_physics_process(false)
	var target:=Vector3.ZERO
	for row in g.nodes:
		if row.id=="market-note-0":target=Vector3(row.position)+Vector3.UP*.31
	await face(target)
	ok(g._interaction_focus().get("name","").contains("บัญชี"),"actual notebook focus names the ledger")
	key(KEY_E);await settle()
	ok(g.screen=="ledger" and g.market_ledger.active and g.market_ledger.stage==0 and not g.player.active,"normal E opens localized physical inspection")
	ok(g.recorder.lowered and not g.recorder.visible and not g.field_holstered,"evidence stows the model without patching user preference")
	g.market_ledger.turn("copy");g.market_ledger.turn("fold")
	ok(g.market_ledger.stage==0 and g.progress.market.read.is_empty(),"can't copy or lift through the token")
	key(KEY_E)
	ok(g.market_ledger.stage==1,"E is a keyboard alternative to physically moving the token")
	key(KEY_ESCAPE)
	ok(g.screen=="play" and g.progress.market.read.is_empty() and not g.market_ledger.visible,"leaving before inspection neither grants reward nor strands camera")
	ok(g.context_fire_guard>0. and not g.field_holstered and not g.recorder.lowered,"return to play restores prior visible device behind fire quarantine")
	var untouched:float=g.energy
	key(KEY_F)
	ok(is_equal_approx(g.energy,untouched),"modal close cannot spend battery on the same input window")
	await face(target)
	g.player.reduced_motion=true
	key(KEY_E);await settle()
	var page=g.market_ledger
	var coin:Vector2=page.lens.unproject_position(page.token.global_position)
	page._desk_down(coin)
	page._desk_up(coin+Vector2(46,0))
	ok(page.stage==1 and page.token.position.distance_to(page.TOKEN_TRAY)<.02,"physical token gesture moves the model without motion for reduced setting")
	var paper:Vector2=page.lens.unproject_position(Vector3(.59,.17,.45))
	page._desk_down(paper)
	page._desk_up(paper+Vector2(0,-40))
	ok(page.stage==2 and page.hinge.rotation.x< -2.5,"affordance lifts actual flap to expose receipt")
	page.turn("copy")
	ok(page.stage==2 and g.progress.market.read.is_empty(),"unmarked receipt cannot substitute for all three documents")
	file_supported_receipt("route_only")
	ok(g.screen=="play" and g.progress.market.read==["market-note-0"] and g.progress.get("recon_market",{}).get("seen",0)==1,"copy commits the existing ledger clue once and restores player")
	var earned:int=g.rpg.xp
	g._write();g._title();g._continue()
	await face(target);key(KEY_E)
	ok(g.screen=="play" and g.progress.market.read==["market-note-0"] and g.rpg.xp==earned,"older or reread checkpoint cannot reopen or double collect")
	g.player.reduced_motion=false
	key(KEY_H);g._process(.40)
	ok(g.field_holstered and g.recorder.position.y<-.8,"manual holster physically lowers recorder and attached arms")
	var charge:float=g.energy
	key(KEY_F)
	ok(not g.field_holstered and is_equal_approx(g.energy,charge),"first Pulse raises a hidden cassette without consuming battery")
	g._process(.35);key(KEY_F)
	ok(g.energy<charge,"second intentional Pulse uses normal damage/cell path")
	key(KEY_H);g._process(.35)
	g._write();g._title();g._continue();g._process(.35)
	ok(g.field_holstered and g.recorder.position.y<-.8,"holstered state survives title and Continue")
	g._action("gear_wheel_toggle","")
	key(KEY_H)
	ok(not g.field_wheel.opened and not g.field_holstered,"wheel holster command closes UI and redraws apparatus")
	g._new(true)
	g.player.set_physics_process(false)
	g._process(.3)
	ok(await face_mali(),"real near/aim/LOS resolves the market merchant")
	key(KEY_E);await settle()
	ok(g.screen=="shop" and is_instance_valid(g.conversation_camera) and g.recorder.lowered and not g.field_holstered,"Aunt Mali opens live camera and automatically stows drawn tool")
	var inspect:Array=g.ui.playtest_button_center("inspect_market_ledger")
	ok(not inspect.is_empty(),"Mali exposes optional receipt through the actual conversation")
	# The same viewport bounds that constrain a real player's pointer.
	var center:=Vector2(inspect[0],inspect[1]) if inspect.size()==2 else Vector2(-1.,-1.)
	var hittable:=root.get_visible_rect().has_point(center)
	ok(root.content_scale_size==Vector2i(1280,720) and hittable,"visible inspect reply lies in the actual desktop viewport")
	if hittable:
		mouse_at(center,true);mouse_at(center,false);await settle()
	ok(g.screen=="ledger","visible inspect reply receives an actual pointer click")
	if g.screen!="ledger":
		g.queue_free();await settle()
		print("MARKET LEDGER & HOLSTER CHECKS ",n," FAILURES ",bad)
		quit(1);return
	ok(g.screen=="ledger" and g.ledger_from_mali and g.recorder.lowered,"shop opens physical inspection without drawing the device")
	shoulder(true)
	key(KEY_E);key(KEY_E)
	file_supported_receipt("seal_original")
	ok(g.screen=="shop" and is_instance_valid(g.conversation_camera) and g.progress.market.read==["market-note-0"],"actual proof returns to Mali shot and marks one market note")
	ok(g.ui.playtest_button_center("inspect_market_ledger").is_empty(),"proof reply cannot be replayed from the shop")
	var after_proof:float=g.energy
	key(KEY_ESCAPE);g._process(.24);key(KEY_F)
	ok(g.screen=="play" and not g.recorder.lowered and is_equal_approx(g.energy,after_proof),"held trigger across scene does not emit or spend")
	shoulder(false);g._process(.25)
	key(KEY_H);g._process(.4)
	ok(g.field_holstered and g.recorder.lowered,"test manually stows the tool before returning to Mali")
	ok(await face_mali(),"Mali remains focusable after proof")
	key(KEY_E);await settle();key(KEY_ESCAPE);g._process(.35)
	ok(g.screen=="play" and g.field_holstered and g.recorder.lowered,"leaving dialogue preserves a manually stowed tool as well")
	g.queue_free()
	for i in 7:await process_frame
	print("MARKET LEDGER & HOLSTER CHECKS ",n," FAILURES ",bad)
	quit(int(bad>0))
