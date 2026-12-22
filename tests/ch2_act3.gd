extends SceneTree
# chapter 2 act 3: sala opening -> sluice gate work -> graves exhumation ->
# sluice surge -> tower inquest -> temple merit+sala rest -> teak close.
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
	# fast-forward to act 3 as the naming climax leaves it
	game.inv.stage="ch2a3"
	game.set_meta("canon_C2A2_12",true)
	# sala opening chain 01-03
	await poke(game,Vector3(7.6,0.3,77.8))
	ck(game.has_meta("canon_C2A3_01"),"sala opened act 3")
	# sluice gate work 04-05
	await poke(game,Vector3(-3.6,0.1,-14.8))
	ck(game.has_meta("canon_C2A3_04"),"sluice gate work fired")
	# graves exhumation 06
	await poke(game,Vector3(9.8,0.2,92.5))
	ck(game.has_meta("canon_C2A3_06"),"exhumation fired")
	# sluice surge climax 07-08
	await poke(game,Vector3(-3.6,0.1,-14.8))
	ck(game.has_meta("canon_C2A3_07"),"surge climax fired")
	# tower inquest 09
	await poke(game,Vector3(13.5,0.6,-20.2))
	ck(game.has_meta("canon_C2A3_09"),"inquest scene fired")
	# temple merit+letter 10-11
	await poke(game,Vector3(6.6,0.5,44.6))
	ck(game.has_meta("canon_C2A3_10"),"merit book fired")
	# sala rest 12-13
	await poke(game,Vector3(7.6,0.3,77.8))
	ck(game.has_meta("canon_C2A3_12"),"khim+aom scenes fired")
	# teak chapter close 14-15
	await poke(game,Vector3(10.5,0.4,88.5))
	ck(game.has_meta("canon_C2A3_14"),"chapter close fired")
	print("CH2 ACT3: ",asserts," checks; ",errors.size()," failed. ",errors)
	quit(1 if errors.size()>0 else 0)
