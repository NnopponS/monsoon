extends SceneTree
# Integration contract, not a human speedrun. A test driver moves between markers;
# it calls the same interaction and skill signals as the controls. Combat clears
# for the complete-story branch are intentionally accelerated.
var subject
var failures := 0
var checks := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",what)
func _initialize() -> void:
	run.call_deferred()
func seek(region: String, kind: String, skip_read := false) -> bool:
	for spot in subject.nodes:
		if spot.region!=region or spot.kind!=kind or (skip_read and not spot.decor.visible):continue
		var point:Vector3=Vector3(spot.position)+Vector3.UP*(.31 if kind=="note" else .65)
		if kind=="camp":point=Vector3(3.96,1.07,1.80)
		var space:=root.world_3d.direct_space_state
		var cap:=CapsuleShape3D.new();cap.radius=.28;cap.height=1.7
		for offset:Vector3 in [Vector3(0,0,2.3),Vector3(-2.1,0,1.1),Vector3(2.1,0,1.1),Vector3(0,0,-2.3),Vector3(-2.3,0,0),Vector3(2.3,0,0)]:
			var floor_at:=Vector3(point.x,.10,point.z)+offset
			var eye:=floor_at+Vector3.UP*1.61
			var facing:=eye.direction_to(point)
			var cast:=PhysicsRayQueryParameters3D.create(eye,point-facing*.105,1,[subject.player.get_rid()])
			cast.hit_from_inside=true
			var body:=PhysicsShapeQueryParameters3D.new();body.shape=cap
			body.transform=Transform3D(Basis.IDENTITY,floor_at+Vector3.UP*.89);body.exclude=[subject.player.get_rid()]
			if not space.intersect_ray(cast).is_empty() or not space.intersect_shape(body,1).is_empty():continue
			subject.player.position=floor_at
			subject.player.velocity=Vector3.ZERO
			subject.player.yaw=atan2(-facing.x,-facing.z)
			subject.player.pitch=asin(facing.y)
			subject.player.rotation.y=subject.player.yaw
			subject.player.camera.rotation.x=subject.player.pitch
			return true
	return false
func compare_cross_pair(book) -> bool:
	var pin_by_document:={}
	for row:Dictionary in book.DEDUCTION.view(book.deduction_snapshot(),book.locale).pins:
		if not pin_by_document.has(str(row.document)):pin_by_document[str(row.document)]=str(row.id)
	for pair in [["ferry_notice","ice_receipt"],["bus_strip","ferry_notice"],["bus_strip","ice_receipt"]]:
		if not pin_by_document.has(pair[0]) or not pin_by_document.has(pair[1]):continue
		for pin_id:String in [pin_by_document[pair[0]],pin_by_document[pair[1]]]:
			var pin_button:Button=null
			for b in book.panel.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and b.get_meta("playtest_arg","")=="pin:"+pin_id:
					pin_button=b
					break
			if not is_instance_valid(pin_button):return false
			pin_button.pressed.emit()
			await process_frame
		for b in book.panel.find_children("*","Button",true,false):
			if b.is_visible_in_tree() and b.get_meta("playtest_arg","")=="compare_pins":
				b.pressed.emit()
				await process_frame
				return book.DEDUCTION.view(book.deduction_snapshot(),book.locale).comparison_satisfied
	return false

func action(key: String, param := "") -> void:
	if key=="interact":
		# This is the same native event as E, not the old teleport-to-use shortcut.
		await physics_frame
		var ev:=InputEventKey.new();ev.keycode=KEY_E;ev.physical_keycode=KEY_E;ev.pressed=true
		root.push_input(ev,true)
	else:subject.ui.action.emit(key,param)
	await process_frame
	await process_frame
	if subject.screen=="ledger":
		# Aimed use opens the physical clue; take the actual accessible actions
		# (same controls as touch) before inspecting the next quest marker.
		for id in ["shift","fold","inspect:bus_strip","mark","turn","mark","turn","mark"]:
			for b in subject.market_ledger.panel.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and b.get_meta("playtest_action","")=="ledger" and b.get_meta("playtest_arg","")==id:
					b.pressed.emit()
					break
			await process_frame
		subject.market_ledger.deduction_state=subject.market_ledger.DEDUCTION.pin(subject.market_ledger.deduction_state,"ice_receipt",Vector2(.5,.2))
		for id in ["compare","choose:lower_supply","confirm","continue","file:route_only"]:
			if id=="choose:lower_supply" and not await compare_cross_pair(subject.market_ledger):
				continue
			for b in subject.market_ledger.panel.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and b.get_meta("playtest_action","")=="ledger" and b.get_meta("playtest_arg","")==id:
					b.pressed.emit()
					break
			await process_frame
func clear_encounters(region: String) -> void:
	for e in subject.live.duplicate():
		if is_instance_valid(e) and e.get_meta("region","") == region and not e.get_meta("dead",false):
			# Tactical sheaths intentionally cap first contact. The integration driver
			# accelerates encounters with repeated direct hits; it is not a player DPS test.
			for attempt in 8:
				if not is_instance_valid(e) or e.get_meta("dead",false):break
				if e.hit(9999.):break
func run() -> void:
	var first_scene = load("res://main.tscn")
	if not first_scene:
		printerr("Main scene failed to load");quit(1);return
	subject = first_scene.instantiate()
	root.add_child(subject)
	await process_frame
	await process_frame
	if not subject.ui or not subject.world or not subject.player:
		printerr("Game did not initialize");quit(1);return
	subject.rpg.save_path = "user://test-expedition-%d.json"%OS.get_process_id()
	check(subject.screen == "title", "begins on title")
	await action("language","en")
	await action("new")
	check(subject.screen == "play" and subject.player.active, "new run enters first person")
	check(subject.player.camera.current, "actual Camera3D active")
	check(subject.world.get_child_count() > 0, "world instantiated")
	var level_at_start: int = subject.rpg.level
	subject.player.touch_move=Vector2(0,-1)
	var start: Vector3 = subject.player.position
	for i in 50: await physics_frame
	subject.player.touch_move=Vector2.ZERO
	check(subject.player.position.distance_to(start)>1., "player actually walks in physical world")
	await action("map");check(subject.screen=="map" and not subject.player.active,"atlas pauses movement")
	await action("map");check(subject.screen=="play","atlas closes")
	await action("skills");await action("buy_skill","echo");check(subject.rpg.ranks.get("echo",0)==1,"talent purchase through HUD")
	await action("resume");await action("pulse");check(subject.energy<100,"pulse consumes energy")
	var charge_after_pulse:float=subject.energy
	check(seek("hub","camp"),"shelter marker");await action("interact")
	check(is_equal_approx(subject.energy,charge_after_pulse),"rest preserves finite cell charge instead of generating ammunition")
	await action("pause");await action("quit_to_title");await action("continue")
	check(subject.screen=="play" and subject.rpg.ranks.get("echo",0)==1,"saved run and purchased talent persist")
	check(seek("finale","finale"),"finale location");await action("interact")
	check(subject.final_wave==0,"finale does not open early")
	for site in subject.PROVINCES:
		check(seek(site,"altar"),"location "+site)
		await action("interact")
		check(not subject.progress[site].solved,"clues gate "+site)
		for i in 2:
			check(seek(site,"note",true),"unread clue");await action("interact")
		check(subject.progress[site].read.size()==2,"both clues registered")
		# Let first-approach patrols enter the room before clearing them.
		seek(site,"altar")
		for frame in 12: await physics_frame
		clear_encounters(site)
		await action("interact")
		check(subject.screen=="choice", "investigation opens "+site)
		for verb in {"market":["lift","mirror","copy"],"school":["slide","mast","trace"],"pump":["far","wait","call"],"tower":["cue","splice","monitor"]}[site]:
			var panel: Dictionary = subject.QR.panel(site,subject.progress.get("recon_"+site,{}),subject.lang)
			var answer := ""
			for option in panel.get("choices",[]):
				if String(option["id"]).ends_with(":"+String(verb)): answer=option["id"]
			check(not answer.is_empty(), "available clue action "+String(verb))
			await action("choice",answer)
		check(subject.screen=="play", "completed investigation returns to play")
		# The third correct action activates this receiver; no second use is needed.
		if site=="school":
			# Let the clue shot close before pressing the first-person pulse.
			for frame in 60:
				if subject.context_fire_guard<=0. and not subject.wheel_hold_fire:break
				await process_frame
			subject.cooldown=0.;subject.energy=100.
			for down in [true,false]:
				var pulse:=InputEventKey.new();pulse.keycode=KEY_F;pulse.physical_keycode=KEY_F;pulse.pressed=down
				root.push_input(pulse,true)
			await process_frame
		check(subject._alive_at(site)>0,"real hostile instances for "+site)
		await action("interact")
		check(not subject.progress[site].done,"live enemies still gate completion")
		clear_encounters(site)
		check(subject._alive_at(site)==0,"encounter cleared "+site)
		seek(site,"altar")
		await action("interact");check(subject.progress[site].done,"site repaired "+site)
	check(subject._restored()==4 and subject.rpg.level>level_at_start,"restored all signals and leveled")
	seek("finale","finale")
	for wave in range(1,4):
		await action("interact")
		check(subject.final_wave==wave and subject.final_alive>0,"final wave "+str(wave))
		clear_encounters("finale")
	await action("interact");check(subject.screen=="choice","ending choice unlocked")
	await action("choice","E1")
	check(subject.screen=="ending" and not subject.rpg.active,"redesigned E1 ending rendered/banked")
	await action("retry")
	check(subject.rpg.active and subject._restored()==0,"fresh run resets quest")
	subject._damage(10000.)
	check(subject.screen=="death" and not subject.rpg.active,"defeat enters retry screen")
	for channel in subject.sound.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
			channel.stream = null
	subject.queue_free()
	for frame in range(8):
		await process_frame
	print("EXPEDITION CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
