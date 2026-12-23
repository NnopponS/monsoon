extends SceneTree
# chapter 4 chain: camp letter -> shrine asking -> shrine naming -> camp close.
var asserts:=0
var errors:Array=[]
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
var game=null
func drain_canon(g,max_frames:=700):
	var still:=0
	for i in max_frames:
		await process_frame
		if g.canon!=null:
			still=0
			var b=g.ui.buttons.get_child(0) if g.ui.buttons.get_child_count()>0 else null
			if b!=null: b.pressed.emit()
		else:
			still+=1
			if still>=4: break
func poke_mark(g,id:String):
	var pos:Vector3=(game.marks[id] as Node3D).global_position
	g.p.global_position=pos+Vector3(0,-0.3,1.2)
	g.p.face(pos)
	for i in 8: await process_frame
	g.interact()
	for i in 8: await process_frame
	await drain_canon(g)
func _initialize():call_deferred("run")
func _process(_dt):return false
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	for f in ["user://khlong_tan_options.cfg","user://monsoon_save.json"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	game.act("begin")
	await preload("res://tests/support/ch1_enter_market.gd").proceed(game)
	game.inv.stage="ch4"
	game.set_meta("canon_C3A3_05",true)
	await poke_mark(game,"camp_spot")
	ck(game.has_meta("canon_C4A1_01"),"letter chain fired")
	await poke_mark(game,"shrine")
	ck(game.has_meta("canon_C4A2_01"),"asking fired")
	await poke_mark(game,"shrine")
	ck(game.allowed_choices.has("name_watcher_correct"),"naming night offers the choice sheet")
	# the player's own name is the trap answer — it must be refused
	game.act("name_watcher_wrong_a")
	for i in 8: await process_frame
	ck(not game.has_meta("canon_C4A3_01"),"own-name trap refused")
	await poke_mark(game,"shrine")
	game.act("name_watcher_correct")
	for i in 8: await process_frame
	await drain_canon(game)
	ck(game.has_meta("canon_C4A3_01"),"naming fired")
	await poke_mark(game,"camp_spot")
	ck(game.has_meta("canon_C4A3_04"),"series close fired")
	print("CH4 FLOW: ",asserts," checks; ",errors.size()," failed. ",errors)
	quit(1 if errors.size()>0 else 0)
