extends SceneTree
## Fast story/UI fixture: relocates player; see walkthrough.gd for unwarped physics play.
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	if FileAccess.file_exists("user://khlong_tan_options.cfg"):
		DirAccess.remove_absolute("user://khlong_tan_options.cfg")
	if FileAccess.file_exists("user://monsoon_save.json"):
		DirAccess.remove_absolute("user://monsoon_save.json")
	var packed=load("res://main.tscn")
	if not packed:
		quit(2);return
	for branch in ["copy","publish"]:
		var game=packed.instantiate();root.add_child(game)
		await process_frame
		ck(game.marks.size()>=14,"interaction and cast marks present")
		ck(game.actors.size()==5,"all five on-scene cast GLBs instantiated")
		ck(game.ui.modal and game.page=="cover","cover opened")
		ck(game.ui.buttons.get_child_count()>=3,"solo, online and settings")
		if game.ui.th!=(branch=="copy"):
			api_button(game,"settings")
			api_button(game,"lang")
			api_button(game,"back_menu")
		ck(game.ui.th==(branch=="copy"),"Thai copy / English publish selectable")
		api_button(game,"begin")
		if game.page=="replace_confirm":api_button(game,"replace_begin")
		await preload("res://tests/support/ch1_enter_market.gd").proceed(game);ck(not game.p.locked,"player can walk")
		ck(not game.inv.finish(),"no premature ending")
		reach(game,"barrier");api_button(game,"lift");ck(game.inv.stage=="meet","shutter")
		reach(game,"mali");api_button(game,"ask");api_button(game,"meet")
		reach(game,"notice");api_button(game,"take_notice");ck(game.inv.facts.has("notice"),"notice physically taken")
		reach(game,"crate");api_button(game,"take_crate");ck(game.inv.facts.has("crate"),"receipt physically taken")
		reach(game,"ledger");api_button(game,"take_ledger");ck(game.inv.stage=="compare" and game.inv.facts.size()==3,"three independent records")
		reach(game,"mali");api_button(game,"same_person");ck(game.inv.stage=="compare","unsupported name rejected")
		api_button(game,"received_after");api_button(game,branch);ck(game.inv.stage=="listen","branch enters encounter")
		reach(game,"ghost");api_button(game,"band3");ck(game.inv.pulse_index==0,"bad signal resets")
		for code in ["band2","band1","band3"]:api_button(game,code)
		ck(game.inv.stage=="rally","figure heard and released")
		await process_frame
		ck(not game.cast_rallied,"G01 alone does not move the party to final rendezvous")
		reach(game,"dock")
		ck(game.inv.stage=="fight" and game.page!="done","first dock visit starts M05, not an ending")
		# This fast modal/dispatch fixture explicitly relocates the walker; walkthrough.gd
		# separately exercises failed pull, physical sidestep and timed guard without a warp.
		game.p.global_position=game.boatman_view.to_global(Vector3(1.15,.02,2.35))
		var audio_tail:WeakRef
		for step in 1100:
			await physics_frame
			if game.boatman.phase=="recovery":
				key_event(KEY_F,true);key_event(KEY_F,false)
			if game.boatman_view.bell_strike.has_stream_playback():
				audio_tail=weakref(game.boatman_view.bell_strike.get_stream_playback())
			if game.page=="boatman_rope":break
		ck(game.inv.stage=="rope" and game.page=="boatman_rope","live physics + F opens M06")
		var rope:="copy_rope" if branch=="copy" else "take_rope"
		api_button(game,rope)
		ck(game.inv.rope_choice==rope and game.inv.anchor_damage==(1 if rope=="take_rope" else 0) and game.inv.care.is_empty(),"independent rope choice effect")
		await process_frame;await process_frame
		# acts 3-4: the service-chamber segment gates the endings
		ck(game.inv.stage=="act3","rope_done opens act3")
		reach(game,"chamber_hatch")
		ck(game.p.global_position.y<-4.0,"hatch descent below grade")
		reach(game,"chamber_bundles")
		ck(game.has_meta("canon_A305"),"chamber discovery canon")
		reach(game,"chamber_valve")
		ck(game.has_meta("canon_A4_done") and game.inv.stage=="rally","valve stops the diversion")
		for i in 8: await process_frame
		ck(game.cast_rallied,"companions move to rendezvous once the water is stopped")
		reach(game,"dock")
		ck(game.page=="ending_pick","final checkpoint offers endings")
		api_button(game,"end_E2" if branch=="copy" else "end_E1")
		drain_canon(game)
		ck(game.inv.stage=="done" and game.page=="done","actual ending UI")
		ck(game.inv.result==("witness" if branch=="copy" else "broadcast"),"distinct ending at shop decision")
		ck(game.ui.buttons.get_child_count()>=2,"restart/language offered (ch2 entry adds one more)")
		game.queue_free();await process_frame
		# A --fixed-fps run advances scene time faster than the real audio mixer.
		# Wait for the actual playback (not arbitrary simulated frames) to be released.
		var deadline:=Time.get_ticks_msec()+1200
		while audio_tail!=null and audio_tail.get_ref()!=null and Time.get_ticks_msec()<deadline:
			OS.delay_msec(4);await process_frame
		ck(audio_tail!=null and audio_tail.get_ref()==null,"the actual accepted bell playback is released on scene disposal")
	print("MONSOON V2 actual scene, both branches: ",asserts," checks; ",errors.size()," failed.")
	quit(0 if errors.is_empty() else 1)
func reach(game,k:String):
	if not game.marks.has(k):ck(false,"missing "+k);return
	if k in ["mali","ledger"]:
		var approach=game.world.find_child(k+"_approach",true,false)
		var sight=game.world.find_child(k+"_sight",true,false)
		if not approach or not sight:
			ck(false,"missing authored shop markers "+k);return
		game.p.global_position=approach.global_position+Vector3.UP*.01
		game.p.face(sight.global_position)
	else:
		game.p.global_position=game.marks[k].global_position+Vector3(0,0.01,0.45)
		game.p.face(game.marks[k].global_position)
	ck(game.nearest_to_player()==k,"context pick "+k)
	game.interact()
	drain_canon(game)
func drain_canon(game):
	for _i in 170:
		if game.page!="canon":break
		var cb:Button=game.ui.buttons.get_child(0)
		if cb.get_meta("choice")!="canon_next":break
		cb.pressed.emit()
func api_button(game,code:String):
	for _i in 170:
		if game.page!="canon":break
		var cb:Button=game.ui.buttons.get_child(0)
		if cb.get_meta("choice")!="canon_next":break
		cb.pressed.emit()
	var options:Array=game.ui.buttons.get_children()
	for b in options:
		if str(b.get_meta("choice",""))==code:
			b.pressed.emit()
			drain_canon(game)
			return
	ck(false,"button missing "+code)

func key_event(k:Key,down:bool):
	var ev:=InputEventKey.new()
	ev.physical_keycode=k;ev.keycode=k;ev.pressed=down
	Input.parse_input_event(ev);Input.flush_buffered_events()
