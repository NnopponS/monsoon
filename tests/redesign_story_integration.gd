extends SceneTree
var g
var n:=0
var bad:=0
func ok(v:bool,label:String)->void:
	n+=1
	if not v:bad+=1;printerr("FAIL ",label)
func settle(count:int=3)->void:
	for i in count:await process_frame
func _initialize()->void:run.call_deferred()
func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g);await settle()
	g.rpg.save_path="user://redesign-integration-%d.json"%OS.get_process_id()
	g._new(true);await settle()
	var state:Dictionary=g._redesign_state()
	ok(state.get("completed_scenes",[]).size()>=7,"new run opens with compressed prologue scenes")
	ok(state.get("facts",[]) is Array,"story state is serializable")
	# Districts are nonlinear: complete them in a deliberately different order.
	g._redesign_complete_district("pump")
	state=g._redesign_state()
	ok(state.get("districts_completed",[]).has("pump"),"pump can complete before market")
	ok(not state.get("completed_scenes",[]).has("SCN-MID01"),"midpoint does not fire after one district")
	g._redesign_complete_district("market")
	state=g._redesign_state()
	ok(state.get("completed_scenes",[]).has("SCN-MID01"),"midpoint fires after any two districts")
	g._redesign_complete_district("school")
	g._redesign_complete_district("tower")
	state=g._redesign_state()
	for id in ["SCN-FB01","SCN-A305","SCN-A310","SCN-A311"]:
		ok(state.get("completed_scenes",[]).has(id),"act three compressed scene completed: "+id)
	g._redesign_final_wave_started()
	g._redesign_final_truth_ready()
	state=g._redesign_state()
	ok(state.get("facts",[]).size()==15,"all fifteen mandatory facts are reachable in one run")
	var endings:Array=g.REDESIGN_STORY.available_endings(state)
	for id in ["E1","E2","E3","E4","E5"]:
		ok(endings.has(id),"ending available after complete truth/care route: "+id)
	var panel:Dictionary=g._ending_panel()
	ok(panel.get("choices",[]).size()>=5,"ending panel exposes redesigned ending choices")
	var journal:String=g._redesign_journal_summary()
	ok(journal.contains("15/15") and journal.contains("4/4"),"story journal summarizes completed truth and districts")
	ok(not g._redesign_journal_entries().is_empty(),"story journal exposes completed scene recap entries")
	var actor_schema:=preload("res://src/story/cinematic_actors.gd")
	var film=load("res://src/story/cinematic.gd").new()
	g.add_child(film)
	var runtime_cast=actor_schema.new()
	film.add_child(runtime_cast)
	for kind in ["intro","market","school","pump","tower","last_tape","ending","ending_reply"]:
		var scene:Dictionary=film._actor_scene(kind,float(film.RUN_LENGTH[kind]))
		var errors:Array=actor_schema.validate_scene(scene)
		ok(errors.is_empty(),"redesigned film schema validates: "+kind+(" "+str(errors) if not errors.is_empty() else ""))
		ok(not scene.get("lines",[]).is_empty(),"redesigned film has canonical dialogue: "+kind)
		ok(scene.get("shots",[]).size()>1,"redesigned film declares shot coverage: "+kind)
		if kind=="intro" and not scene.lines.is_empty(): ok(str(scene.lines[0].get("text",""))=="ต้น กูฝนเองนะ ถ้ามึงได้ฟังแล้วโทรกลับด้วย อย่าเพิ่งลงมาคลองตาลคนเดียว","intro preserves Fon's canonical Thai tape line")
		var entrance_blocking:=false
		for track:Dictionary in scene.get("tracks",[]):
			if int(track.get("layer",0))!=-1 or str(track.get("animation",""))!="locomote": continue
			var from_pos:=Vector3(track.get("from",[0,0,0])[0],track.get("from",[0,0,0])[1],track.get("from",[0,0,0])[2])
			var to_pos:=Vector3(track.get("to",[0,0,0])[0],track.get("to",[0,0,0])[1],track.get("to",[0,0,0])[2])
			if from_pos.distance_to(to_pos)>=.35: entrance_blocking=true
		ok(entrance_blocking,"cast visibly walks into blocking instead of holding static positions in "+kind)
		var runtime_begins:bool=runtime_cast.begin(scene,{"reduced_motion":false})
		ok(runtime_begins,"runtime cast begins redesigned film: "+kind+(" "+str(runtime_cast.validation_errors) if not runtime_begins else ""))
		if runtime_begins and not scene.lines.is_empty():
			var first_line:Dictionary=scene.lines[0]
			var first_midpoint:=(float(first_line.start)+float(first_line.end))*0.5
			var first_speaker:=str(first_line.get("actor",""))
			var first_listener:=str(first_line.get("listener",""))
			ok(runtime_cast.evaluate("film_"+kind,first_midpoint) and is_instance_valid(runtime_cast.actor_node(first_speaker)),"runtime cast evaluates first speaker in "+kind)
			var speaker_node:Node3D=runtime_cast.actor_node(first_speaker)
			var listener_node:Node3D=runtime_cast.actor_node(first_listener)
			var mutual_face:=false
			if is_instance_valid(speaker_node) and is_instance_valid(listener_node):
				var toward_listener:Vector3=listener_node.position-speaker_node.position
				toward_listener.y=0.0
				var toward_speaker:Vector3=speaker_node.position-listener_node.position
				toward_speaker.y=0.0
				mutual_face=toward_listener.length_squared()>0.01 and toward_speaker.length_squared()>0.01 and actor_schema.actor_forward(speaker_node).dot(toward_listener.normalized())>0.75 and actor_schema.actor_forward(listener_node).dot(toward_speaker.normalized())>0.75
			ok(mutual_face,"first speaker and listener visibly face each other in "+kind)
		runtime_cast.finish()
		var action_animations:Array=[]
		for line:Dictionary in scene.get("lines",[]):
			var speaker:=str(line.get("actor",""))
			var listener:=str(line.get("listener",""))
			var present:=false
			var listener_present:=false
			for row:Dictionary in scene.get("actor_presence",[]):
				present=present or str(row.get("actor",""))==speaker
				listener_present=listener_present or str(row.get("actor",""))==listener
			ok(present,"speaker is physically present in "+kind+": "+speaker)
			ok(not listener.is_empty() and listener!=speaker and listener_present,"canonical line has a present listener in "+kind+": "+speaker)
			var midpoint:=(float(line.start)+float(line.end))*0.5
			var speaker_talk:=false
			var listener_listen:=false
			for track:Dictionary in scene.get("tracks",[]):
				if float(track.start)<=midpoint and float(track.end)>=midpoint:
					if str(track.get("actor",""))==speaker and str(track.get("animation",""))=="talk": speaker_talk=true
					if str(track.get("actor",""))==listener and str(track.get("animation",""))=="listen": listener_listen=true
					if str(track.get("actor",""))==speaker and not str(track.get("animation","")) in ["idle_breathe","turn_step","locomote","talk","listen"]: action_animations.append(str(track.animation))
			ok(speaker_talk,"speaker has a talk action at line midpoint in "+kind+": "+speaker)
			ok(listener_listen,"listener has a listen action at line midpoint in "+kind+": "+listener)
		if kind=="intro": ok(action_animations.has("use_handheld"),"intro radio evidence selects handheld blocking")
		if kind=="market" or kind=="school": ok(action_animations.has("inspect_carry"),kind+" document/photo evidence selects inspect blocking")
		if kind=="pump": ok(action_animations.has("repair_tie"),"pump machinery evidence selects repair blocking")
		if kind=="pump" or kind=="tower": ok(action_animations.has("ghost_emerge_submerge") or action_animations.has("ghost_stalk_attack"),kind+" bound-voice evidence selects echo blocking")
	for ending_route in ["archive","broadcast"]:
		var routed_scene:Dictionary=film._actor_scene("ending",float(film.RUN_LENGTH.ending),ending_route)
		var routed_errors:Array=actor_schema.validate_scene(routed_scene)
		ok(routed_errors.is_empty(),"routed ending film schema validates: "+ending_route+(" "+str(routed_errors) if not routed_errors.is_empty() else ""))
	runtime_cast.queue_free()
	film.queue_free()
	g.queue_free();await settle(6)
	print("REDESIGN STORY INTEGRATION ",n," checks | ",bad," failures")
	quit(int(bad>0))
