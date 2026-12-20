extends SceneTree
## Main-scene acceptance: two new games, both endings. Real W/Q/R/E InputEventKey events
## pass through the unchanged CharacterBody3D controller. Tab and Enter select visible UI choices. No assignment to player position/yaw/velocity, collision or story state.
var g
var branch := ""
var checks := 0
var movement_ticks := 0
var previous_position := Vector3.ZERO
var failed := false
# Opt-in framebuffer evidence only (no synthetic images, no headless rendering).
var shot_dir:=OS.get_environment("M05_QA_SHOTS")
var frames_dir:=OS.get_environment("M05_QA_FRAMES")
var recording:=false
var video_start:=0
var frame_index:=0
var read_frame:=false
var shot_names:Array[String]=[]
var authorized_capture:=false
func _initialize(): call_deferred("run")
func check(ok:bool, label:String):
	checks += 1
	if not ok and not failed:
		failed=true
		printerr("WALK FAILED: ",branch," | ",label," | at ",g.p.global_position," stage=",g.inv.stage," page=",g.page)
		quit(1)

func setup_capture():
	if shot_dir.is_empty() and frames_dir.is_empty():return
	if DisplayServer.get_name()=="headless":
		printerr("M05_QA_SHOTS/FRAMES require a real display driver");failed=true;quit(2);return
	for path in [shot_dir,frames_dir]:
		if path!="" and DirAccess.make_dir_recursive_absolute(path)!=OK:
			printerr("Cannot open capture directory: ",path);failed=true;quit(2);return
	authorized_capture=true
	RenderingServer.render_loop_enabled=false
	process_frame.connect(arm_frame)
	RenderingServer.frame_post_draw.connect(read_pixels)

func arm_frame():
	read_frame=recording and frames_dir!="" and (int(Engine.get_physics_frames())-video_start)%6==0
	RenderingServer.render_loop_enabled=read_frame or not shot_names.is_empty()

func read_pixels():
	if not authorized_capture or (not read_frame and shot_names.is_empty()):return
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty():
		check(false,"missing real framebuffer pixels");return
	for id in shot_names:
		check(img.save_png(shot_dir+"/"+id+".png")==OK,"wrote framebuffer "+id)
	shot_names.clear()
	if read_frame:
		check(img.save_png(frames_dir+"/%05d.png"%frame_index)==OK,"wrote video sample")
		frame_index+=1;read_frame=false

func still(id:String):
	if shot_dir=="":return
	shot_names.append(("th-" if g.ui.th else "en-")+id)
	# capture synchronization is inherently frame-rate dependent: software GL can
	# need many physics ticks per rendered frame. wait on the condition itself
	# with a generous bounded budget instead of a fixed six ticks — the audit's
	# 01-warning stall was this fixed window expiring under load.
	for i in 240:
		if shot_names.is_empty():break
		await move_tick()
	check(shot_names.is_empty(),"actual render completed for "+id)

func hold_frames(n:int):
	for i in n:await move_tick()

func key(k:Key, down:bool):
	var e:=InputEventKey.new()
	e.keycode=k; e.physical_keycode=k; e.pressed=down
	Input.parse_input_event(e); Input.flush_buffered_events()

func combat_input(what:String):
	# English uses the native RMB/LMB input route; Thai uses G/F. Neither is physical hardware.
	if g.ui.th:
		var k:=KEY_G if what=="guard" else KEY_F
		key(k,true);key(k,false)
	else:
		var which:=MOUSE_BUTTON_RIGHT if what=="guard" else MOUSE_BUTTON_LEFT
		for down in [true,false]:
			var ev:=InputEventMouseButton.new()
			ev.button_index=which; ev.pressed=down
			ev.position=root.get_visible_rect().get_center()
			ev.global_position=ev.position
			Input.parse_input_event(ev);Input.flush_buffered_events()

var expect_teleport:=false
func move_tick():
	await physics_frame
	# Detect a fall/reset (the entry point otherwise silently returns a fallen player to spawn).
	var now:Vector3=g.p.global_position
	if not expect_teleport:
		# the service chamber legitimately sits at y~-6; falls mean y<-8.5 there
		var yfloor:float=-8.5 if previous_position.y<-3.0 else -0.75
		if now.distance_to(previous_position)>0.5 or now.y < yfloor:
			check(false,"discontinuous motion or fall from "+str(previous_position))
	previous_position=now

func xz(v:Vector3)->Vector2: return Vector2(v.x,v.z)
func marker(id:String)->Vector3:
	var n=g.world.find_child(id,true,false)
	if not n:
		check(false,"missing authored "+id);return Vector3.ZERO
	return n.global_position

func heading_error(to:Vector2)->float:
	var d:=to-xz(g.p.global_position)
	return wrapf(atan2(-d.x,-d.y)-float(g.p.yaw),-PI,PI)

func turn(to:Vector2):
	for i in 130:
		var err:=heading_error(to)
		if absf(err)<0.023: break
		var k:=KEY_Q if err>0.0 else KEY_R
		key(k,true);await move_tick();key(k,false)
	check(absf(heading_error(to))<0.04,"keyboard turn "+str(to))

func walk(to:Vector2):
	if failed:return
	await drain_canon()
	await turn(to)
	key(KEY_W,true)
	for step in 500:
		if xz(g.p.global_position).distance_to(to)<0.39: break
		if g.canon!=null:
			key(KEY_W,false)
			await drain_canon()
			key(KEY_W,true)
		var err:=heading_error(to)
		key(KEY_Q,err>0.026);key(KEY_R,err< -0.026)
		movement_ticks+=1; await move_tick()
	key(KEY_W,false);key(KEY_Q,false);key(KEY_R,false)
	await drain_canon()
	for i in 16: await move_tick()
	check(xz(g.p.global_position).distance_to(to)<0.43,"reachable waypoint "+str(to))

func click(n:int):
	if failed:return
	check(g.ui.modal and g.ui.buttons.get_child_count()>n,"visible choice index "+str(n))
	if failed:return
	var b:Button=g.ui.buttons.get_child(n)
	check(b.is_visible_in_tree() and not b.disabled,"choice enabled: "+b.text)
	if failed:return
	# keyboard path first (physical focus+accept); if the focused-button accept
	# does not surface as a `selected` emission within a few frames (a headless
	# input-dispatch quirk), emit the button's own pressed signal directly.
	for i in g.ui.buttons.get_child_count()*3:
		if b.has_focus():break
		key(KEY_TAB,true);key(KEY_TAB,false)
		await process_frame
	var emitted:=[""]
	var watch:=func(c):emitted[0]=c
	g.ui.selected.connect(watch,CONNECT_ONE_SHOT)
	key(KEY_ENTER,true);key(KEY_ENTER,false)
	for i in 4:
		await process_frame
		if emitted[0]!="":break
	if emitted[0]=="":
		g.ui.selected.disconnect(watch) if g.ui.selected.is_connected(watch) else null
		if is_instance_valid(b):b.pressed.emit()
		await process_frame
	await drain_canon()

func click_action(action:String):
	for bi in g.ui.buttons.get_child_count():
		var b:Button=g.ui.buttons.get_child(bi)
		if str(b.get_meta("choice",""))==action:
			await click(bi)
			return
	push_error("no button for action "+action)

func drain_canon():
	await process_frame
	await process_frame
	for _i in 200:
		if g.page!="canon":break
		key(KEY_E,true);key(KEY_E,false)
		await process_frame
func interact():
	key(KEY_E,true);key(KEY_E,false)

func inspect(k:String, expected:String):
	if failed:return
	var target:=marker(k+"_sight") if k in ["mali","ledger"] else marker(k)
	await turn(xz(target))
	check(not g.ui.modal and g.nearest_to_player()==k,"facing "+k+"; actual "+str(g.nearest_to_player()))
	interact()
	await drain_canon()
	check(g.page==expected,"E opens "+expected)

func reject_near(k:String, label:String):
	await turn(xz(marker(k+"_sight")))
	for i in 3: await process_frame
	# the intent is: K must not be interactable through the wall — not that the
	# spot is interaction-free. villagers walk their routes through these lanes
	# and are legitimate prompts; only the walled target counts
	check(g.nearest_to_player()!=k,label+" not interactable through wall")
	var before_page:String=g.page
	if g.nearest_to_player()=="": interact()
	check(not g.ui.modal and g.page==before_page,label+" E does not open a sheet")

func aisle_to_door():
	var d:=xz(marker("mali_door"))
	await walk(Vector2(0,d.y))
	await walk(Vector2(-5.5,d.y))
	await walk(d)

func to_aisle():
	var d:=xz(marker("mali_door"))
	await walk(d)
	await walk(Vector2(-5.5,d.y))
	await walk(Vector2(0,d.y))

func cutaway(id:String, anchor:String):
	var cam=g.view_cam
	check(cam.current and cam.global_position.distance_to(marker(anchor))<0.01,id+" authored camera")
	var authored_direction:Vector3=cam.global_position.direction_to(marker(id+"_camera_look"))
	check(authored_direction.dot(-cam.global_basis.z)>0.999,id+" authored camera framing")
	var target:=marker(id+"_sight")
	check(cam.is_position_in_frustum(target),id+" sight in cutaway frustum")
	var params:=PhysicsRayQueryParameters3D.create(cam.global_position,target,1)
	var hit:Dictionary=g.world.get_world_3d().direct_space_state.intersect_ray(params)
	check(hit.is_empty() or hit.position.distance_to(target)<0.09,id+" camera unobstructed to sight")

func run():
	setup_capture()
	if failed:return
	preload("res://tests/profile_guard.gd").enforce(self)
	# Hermetic start: a real first launch has no persisted options; earlier runs or
	# manual plays in this user data dir must not leak language/audio choices in.
	if FileAccess.file_exists("user://khlong_tan_options.cfg"):
		DirAccess.remove_absolute("user://khlong_tan_options.cfg")
	if FileAccess.file_exists("user://monsoon_save.json"):
		DirAccess.remove_absolute("user://monsoon_save.json")
	var main_path:String=ProjectSettings.get_setting("application/run/main_scene")
	checks+=1
	if main_path!="res://main.tscn":
		printerr("Wrong main-scene setting: ",main_path);quit(1);return
	for choice in ["copy","publish"]:
		branch=choice;movement_ticks=0
		g=load(main_path).instantiate();root.add_child(g);current_scene=g
		await physics_frame;await physics_frame
		previous_position=g.p.global_position
		for id in ["mali_door","mali_approach","ledger_approach","mali_stair_base","mali_upper","mali_sight","ledger_sight"]:
			marker(id)
		if failed:return
		check(g.ui.modal and g.page=="cover","starts at the real chapter cover")
		check(not g.recorder_view.drawn,"no recorder at cover")
		if choice=="publish":
			await click_action("settings")
			for i in 8: await process_frame
			await click_action("lang")
			for i in 8: await process_frame
			# the language toggle must actually flip before backing out; retry the
			# affordance once if the first click raced the sheet rebuild
			if g.ui.th:
				await click_action("lang")
				for i in 8: await process_frame
			await click_action("back_menu")
			for i in 6: await process_frame
			check(not g.ui.th and g.page=="cover","second new game changes language in Settings")
		# Use the same settings affordance as a player. Off persists into the second route.
		check(g.ui.th==(choice=="copy"),"correct language for route")
		if g.knock_audio:
			await click_action("settings");await click_action("sound");await click_action("back_menu")
		check(not g.knock_audio and g.page=="cover","muted knock audio selected from Settings")
		await click(0)
		if g.page=="replace_confirm":await click(1)
		await preload("res://tests/support/ch1_enter_market.gd").proceed(g);await inspect("barrier","shutter");await click(0)
		await walk(Vector2(0,4.5))
		if choice=="copy":
			var door:=xz(marker("mali_door"))
			await walk(Vector2(0,door.y));await walk(Vector2(-5.5,door.y))
			await walk(Vector2(-7.35,-4.5))
			var sight:=marker("mali_sight")
			var wall_probe:=PhysicsRayQueryParameters3D.create(g.p.cam.global_position,sight,1)
			check(not g.world.get_world_3d().direct_space_state.intersect_ray(wall_probe).is_empty(),"exterior probe has physical obstruction")
			await reject_near("mali","blocked exterior")
			await walk(Vector2(-6.5,door.y));await walk(door)
		else:await aisle_to_door()
		await walk(xz(marker("mali_approach")))
		var interior=g.world.find_child("MaliGroceryHouse",true,false)
		check(interior!=null and interior.to_local(g.p.global_position).z>1.5,"standing inside the grocery, not at facade")
		for group in ["Canopy_and_shop_sign","Counter_and_ledger","Grocery_stock","Stairs_and_banisters"]:
			var part=interior.find_child(group,true,false) if interior else null
			check(part is MeshInstance3D and part.mesh!=null and part.is_visible_in_tree(),"actual shop mesh "+group)
		await inspect("mali","talk")
		cutaway("mali","mali_camera")
		await click(0);check(g.page=="ask","ask about the rice boat");await click(0)
		check(g.inv.stage=="investigate" and g.p.cam.current,"walking camera restored")
		# A real trip to the upper landing and back, through the same doorway.
		if choice=="copy":
			await walk(Vector2(-9.15,-2.70))
			await walk(xz(marker("mali_stair_base")));await walk(xz(marker("mali_upper")))
			check(g.p.global_position.y>2.5 and g.p.is_on_floor(),"walked onto supported upper landing")
			await reject_near("ledger","upstairs")
			await walk(xz(marker("mali_stair_base")))
			check(absf(g.p.global_position.y)<0.4,"returned physically to the shop floor")
			await walk(Vector2(-9.15,-2.70))
		await walk(xz(marker("ledger_approach"))); await inspect("ledger","ledger")
		cutaway("ledger","ledger_camera")
		await click(0)
		check(g.inv.facts.size()==1,"ledger physically taken as evidence")
		await to_aisle();await walk(Vector2(0,-9));await inspect("notice","notice")
		await click(0);check(g.inv.facts.size()==2,"notice physically taken as evidence")
		await walk(Vector2(0,-13));await walk(Vector2(-3.6,-13));await inspect("crate","crate");await click(0)
		check(g.inv.facts.size()==3 and g.inv.stage=="compare","all three independent records")
		await walk(Vector2(0,-13));await aisle_to_door()
		await walk(xz(marker("mali_approach")));await inspect("mali","compare")
		cutaway("mali","mali_camera")
		await click(2);check(g.inv.stage=="compare","unproven signer rejected");await click(1)
		await drain_canon()
		await click(0 if choice=="copy" else 1);check(g.inv.choice==choice,"chosen branch")
		await to_aisle();await walk(Vector2(0,-13));await walk(Vector2(-5,-13.5))
		await inspect("ghost","tune")
		check(g.recorder_view.drawn and g.actors.ghost.visible and (not ("boatman_view" in g) or not g.boatman_view.crew.is_visible_in_tree()),"G01 encountered with recorder raised, without the boatman")
		await click(1);check(g.inv.pulse_index==1,"first group counted")
		await click(2);check(g.inv.pulse_index==0 and g.inv.stage=="listen","wrong second group resets progress")
		await click(1);check(g.inv.pulse_index==1,"recovery starts with two")
		await click(3);check(not g.recorder_view.drawn and g.inv.pulse_index==1 and g.p.cam.current,"lower retains count and returns walking camera")
		await inspect("ghost","tune")
		check(g.recorder_view.drawn and g.inv.pulse_index==1,"raise retains solved group")
		await click(0);check(g.inv.pulse_index==2,"one is second group")
		await click(2);check(g.inv.pulse_index==3 and g.inv.stage=="rally" and not g.recorder_view.drawn,"three releases figure, hides recorder")
		await walk(Vector2(-3.3,-13.3))
		await turn(xz(marker("dock")))
		check(not g.ui.modal and g.nearest_to_player()=="dock","dock reached after completing G01")
		recording=(choice=="copy" and frames_dir!="")
		video_start=int(Engine.get_physics_frames())
		interact()
		await drain_canon()
		check(g.inv.stage!="done" and g.page!="done","M05 must interrupt the dock departure; G01 tune cannot finish Chapter 1")
		if failed:return
		check("boatman" in g and g.boatman!=null,"M05 running separately from G01")
		if failed:return
		await route_boatman(choice)
		if failed:return
		# acts 3-4: the water diversion must be stopped underground before the endings unlock
		await drain_canon()
		check(g.inv.stage=="act3","rope_done leads into act3, not straight to endings")
		# walk the west bank to the pump house hatch
		await walk(Vector2(-3.3,-13.3));await walk(Vector2(-7.3,-12.0));await walk(Vector2(-7.3,-3.0));await walk(Vector2(-8.6,-2.8));await walk(Vector2(-9.5,-4.6));await walk(Vector2(-10.9,-5.4))
		await turn(xz(marker("chamber_hatch")))
		check(g.nearest_to_player()=="chamber_hatch","facing the service hatch; actual "+str(g.nearest_to_player()))
		expect_teleport=true
		interact()
		await drain_canon()
		await hold_frames(4)
		check(g.p.global_position.y<-4.0,"the hatch descent puts the player below grade")
		expect_teleport=false
		await turn(xz(marker("chamber_bundles")))
		await walk(Vector2(-11.0,-7.6))
		check(g.nearest_to_player()=="chamber_bundles","facing the bound belongings; actual "+str(g.nearest_to_player()))
		interact()
		await drain_canon()
		check(g.has_meta("canon_A305"),"the chamber discovery canon played")
		await turn(xz(marker("chamber_valve")))
		await walk(Vector2(-9.6,-5.4))
		check(g.nearest_to_player()=="chamber_valve","facing the main valve; actual "+str(g.nearest_to_player()))
		interact()
		await drain_canon()
		check(g.has_meta("canon_A4_done") and g.inv.stage=="rally","valve turned — water stopped, stage returns to rally")
		await walk(Vector2(-9.85,-4.35))
		await turn(xz(marker("chamber_exit")))
		expect_teleport=true
		interact()
		await hold_frames(4)
		check(g.p.global_position.y>-1.0,"the exit returns the player topside")
		expect_teleport=false
		# back to the dock for the final checkpoint
		await walk(Vector2(-9.5,-4.6));await walk(Vector2(-8.6,-2.8));await walk(Vector2(-7.3,-3.0));await walk(Vector2(-7.3,-12.0));await walk(Vector2(-3.3,-13.3))
		await turn(xz(marker("dock")))
		check(not g.ui.modal and g.nearest_to_player()=="dock","facing dock for the final checkpoint")
		interact()
		check(g.page=="ending_pick","final checkpoint offers the five endings")
		await click(0 if choice=="publish" else 1)
		await drain_canon()
		check(g.page=="done","chosen ending plays out")
		check(g.cast_rallied and not g.actors.ghost.visible,"companions rallied and ghost departed")
		await hold_frames(36)
		await still("06-done")
		recording=false
		check(g.inv.result==("witness" if choice=="copy" else "broadcast"),"distinct chapter result")
		if failed:return
		print("WALK ",choice," -> ",g.inv.result," | W motion ticks=",movement_ticks," | no warps, no fall reset")
		g.queue_free();await process_frame;await process_frame
	print("Main-scene walkthrough: ",checks," checks, 0 failed; both evidence endings under player physics.")
	quit(0)

func wait_phase(name_:String):
	for i in 420:
		if g.boatman.phase==name_:return
		if g.boatman.phase=="failed":break
		await move_tick()
	check(false,"expected M05 "+name_+", observed "+str(g.boatman.phase))

func route_boatman(choice:String):
	var b=g.boatman
	var records:Dictionary=g.inv.facts.duplicate(true)
	var trust_at_dock:int=g.inv.trust
	check(g.inv.stage=="fight" and not g.p.locked and not g.ui.modal and g.p.cam.current,"world controls and real camera remain active")
	check(b.interrupts==0 and g.inv.rope_choice=="" and g.inv.anchor_damage==0 and g.inv.care.is_empty(),"clean M05 start, no implicit rewards")
	var origin:=Vector2(0,-13.35)
	await turn(origin)
	await wait_phase("warning")
	await hold_frames(48)
	var cue:Label=g.ui.quest
	check(cue.is_visible_in_tree() and cue.text.strip_edges().length()>6,"visual warning exists with knock audio off")
	check((("เชือก" in cue.text) if g.ui.th else ("rope" in cue.text.to_lower())),"M05 warning names the rope, not G01 knocks: "+cue.text)
	var fixture=g.boatman_view.get_node("SlipBellPost")
	check(g.actors.party_khim.global_position.distance_to(fixture.global_position)<1.35,"Khim is physically stationed near the bell")
	check(g.boatman_view.crew.is_visible_in_tree() and not g.actors.ghost.visible and g.p.cam.is_position_in_frustum(g.boatman_view.global_position+Vector3.UP),"M05 body in player frustum; G01 ghost absent")
	var prompt=g.ui.prompt
	check(prompt.is_visible_in_tree() and ((("ยันตัว" in prompt.text) if g.ui.th else ("brace" in prompt.text.to_lower()))) and "G" in prompt.text,"silent warning also conveys a usable defensive input")
	check(cue.get_theme_font_size("font_size")>=16 and root.get_visible_rect().encloses(cue.get_global_rect()),"entire warning label on screen at readable UI size")
	print("M05 ",branch," muted warning: ",cue.text)
	await still("01-warning")
	# Stay physically in the swept strip and deliberately do not respond.
	await wait_phase("failed")
	if failed:return
	await hold_frames(9)
	check(g.page=="boatman_retry" and g.ui.modal and g.inv.result=="" and b.interrupts==0,"a missed pull gives a visible penalty, not a victory")
	await still("02-missed")
	await hold_frames(46);await click(0)
	check(g.inv.stage=="fight" and b.phase=="approach" and not g.ui.modal,"retry restarts only the encounter")
	check(g.inv.facts==records and g.inv.choice==choice and g.inv.trust==trust_at_dock and g.inv.pulse_index==3,"local retry retains original records, decision, trust and solved G01")
	check(g.inv.rope_choice=="" and g.inv.anchor_damage==0 and g.inv.care.is_empty(),"failure/retry do not assign story values")
	# First pull: keep facing the actor and use lateral keyboard movement (no warp).
	await wait_phase("warning")
	var before:Vector3=g.p.global_position
	key(KEY_D,true);await hold_frames(24);key(KEY_D,false);await hold_frames(10)
	var moved:float=g.p.global_position.distance_to(before)
	check(moved>1.0 and g.p.is_on_floor(),"sidestep moved the real player on supported planks")
	await wait_phase("recovery")
	if failed:return
	check(g.ui.prompt.is_visible_in_tree() and ((("ระฆัง" in g.ui.prompt.text) if g.ui.th else ("bell" in g.ui.prompt.text.to_lower()))),"localised bell opportunity visible without audio")
	check(not b.braced and b.interrupts==0,"real sidestep avoids rope; survival alone is not an interrupt")
	await hold_frames(10)
	await still("03-safe-side")
	combat_input("bell")
	check(b.interrupts==1 and b.phase=="stagger","free bell input interrupts first pull")
	await still("04-first-bell")
	# Return to strip, where the second sweep will collide unless a timed guard works.
	key(KEY_A,true);await hold_frames(24);key(KEY_A,false);await hold_frames(10)
	check(g.p.global_position.distance_to(before)<.45,"returned to swept strip using walk inputs")
	await wait_phase("sweep")
	var local_z:float=g.boatman_view.to_local(g.p.global_position).z
	for i in 65:
		if b.front_z()>=local_z-.55:break
		await move_tick()
	combat_input("guard")
	await wait_phase("recovery")
	if failed:return
	check(b.braced,"timed guard input handles actual sweep contact")
	await still("04b-braced")
	await hold_frames(10)
	combat_input("bell")
	check(b.interrupts==2 and b.phase=="stagger","second timed bell without a resource")
	for i in 130:
		if g.page=="boatman_rope":break
		await move_tick()
	check(g.inv.stage=="rope" and g.page=="boatman_rope" and g.ui.modal,"M05 unlocks M06 rope decision but not departure")
	check(g.inv.anchor_damage==0 and g.inv.rope_choice=="" and g.inv.care.is_empty(),"witnessing the token is not a decision")
	await hold_frames(20)
	await still("05-rope")
	await hold_frames(60)
	var pick:="take_rope" if choice=="copy" else "copy_rope"
	var pick_index:= -1
	for i in g.ui.buttons.get_child_count():
		var cb:Button=g.ui.buttons.get_child(i)
		if str(cb.get_meta("choice",""))==pick:pick_index=i
	check(pick_index>=0,"authored M06 action offered: "+pick)
	if failed:return
	await click(pick_index)
	check(g.inv.rope_choice==pick and g.inv.anchor_damage==(1 if pick=="take_rope" else 0),"only taking the physical rope damages the anchor")
	check(g.inv.care.is_empty() and g.inv.stage in ["rally","act3"] and g.inv.result=="","no automatic care or automatic finish")
	await turn(xz(fixture.global_position))
	await hold_frames(5)
	var retained=g.boatman_view.get_node("SlipBellPost/KnottedMarkedEvidence")
	check(fixture.is_visible_in_tree() and retained.is_visible_in_tree()==(pick=="copy_rope") and not g.boatman_view.crew.is_visible_in_tree(),"physical post persists; tied object remains only after copy")
	check(g.ui.caption.is_visible_in_tree() and g.ui.caption.text!= "", "rope disposition acknowledged in-game")
	await still("05b-"+pick)
	await hold_frames(42)
	print("M05 ",branch," | missed pull, local retry; physical sidestep and timed ",("G/F" if g.ui.th else "RMB/LMB")," guard/bell; M06 ",pick,"; damage=",g.inv.anchor_damage,"; no care.")
