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
	for kind in ["intro","market","school","pump","tower","last_tape","ending"]:
		var scene:Dictionary=film._actor_scene(kind,float(film.RUN_LENGTH[kind]))
		var errors:Array=actor_schema.validate_scene(scene)
		ok(errors.is_empty(),"redesigned film schema validates: "+kind+(" "+str(errors) if not errors.is_empty() else ""))
		ok(not scene.get("lines",[]).is_empty(),"redesigned film has canonical dialogue: "+kind)
		for line:Dictionary in scene.get("lines",[]):
			var speaker:=str(line.get("actor",""))
			var present:=false
			for row:Dictionary in scene.get("actor_presence",[]): present=present or str(row.get("actor",""))==speaker
			ok(present,"speaker is physically present in "+kind+": "+speaker)
	film.queue_free()
	g.queue_free();await settle(6)
	print("REDESIGN STORY INTEGRATION ",n," checks | ",bad," failures")
	quit(int(bad>0))
