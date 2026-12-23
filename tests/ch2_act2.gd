extends SceneTree
# chapter 2 act 2: tower (Nop) -> hatch (registry) -> temple (merit book) ->
# cook (the name) -> teak climax (the naming). proves the act-2 wiring chain.
var asserts:=0
var errors:Array=[]
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
var game=null
func drain_canon(g,max_frames:=600):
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
func poke(g,pos:Vector3):
	g.p.global_position=pos+Vector3(0,-0.4,1.2)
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
	# fast-forward: chapter 2 act 2 state as the mill closeout leaves it
	game.inv.stage="ch2a2"
	game.set_meta("canon_C2A1_14",true)
	# tower: Nop chain 01-03
	await poke(game,Vector3(13.5,0.6,-20.2))
	ck(game.has_meta("canon_C2A2_02"),"tower fired Nop chain")
	# hatch: registry chain 04-07 — must be present in world; check node exists
	var hatch_pos:=Vector3(-7.0,-1.2,-2.0)
	if game.marks.has("chamber_hatch"): hatch_pos=game.marks["chamber_hatch"].global_position
	await poke(game,hatch_pos)
	ck(game.has_meta("canon_C2A2_04"),"hatch fired registry chain")
	# temple: merit book 08-09
	await poke(game,Vector3(6.6,0.5,44.6))
	ck(game.has_meta("canon_C2A2_08"),"temple fired merit book")
	# cook at Ta Lang: 10-11 — needs second shed1 visit in ch2a2
	await poke(game,Vector3(8.5,0.5,70.5))
	ck(game.has_meta("canon_C2A2_10"),"cook fired the name")
	# teak climax: the naming is the player's act, not a cutscene
	await poke(game,Vector3(10.5,0.4,88.5))
	ck(game.allowed_choices.has("name_teak_correct"),"teak offers the naming sheet")
	# wrong name first: refused, no canon, game continues
	game.act("name_teak_wrong_a")
	for i in 8: await process_frame
	ck(not game.has_meta("canon_C2A2_12"),"wrong name refused at the teak")
	ck(game.inv.stage=="ch2a2","wrong name does not advance the act")
	# correct name: the climax chain fires
	await poke(game,Vector3(10.5,0.4,88.5))
	ck(game.allowed_choices.has("name_teak_correct"),"teak naming retryable after a wrong name")
	game.act("name_teak_correct")
	for i in 8: await process_frame
	await drain_canon(game)
	ck(game.has_meta("canon_C2A2_12"),"teak climax fired the naming")
	ck(game.inv.stage=="ch2a3","correct name advances to act 3")
	print("CH2 ACT2: ",asserts," checks; ",errors.size()," failed. ",errors)
	quit(1 if errors.size()>0 else 0)
