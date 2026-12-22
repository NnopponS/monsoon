extends SceneTree
# chapter 3 chain: temple assessment -> graves read -> teak communion ->
# graves elder -> temple door -> graves asking -> temple file -> graves finish.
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
	game.inv.stage="ch3"
	game.set_meta("canon_C2A3_14",true)
	var TEMPLE:=Vector3(6.6,0.5,44.6)
	var GRAVES:=Vector3(9.8,0.2,92.5)
	var TEAK:=Vector3(10.5,0.4,88.5)
	await poke(game,TEMPLE)
	ck(game.has_meta("canon_C3A1_01"),"assessment opened")
	await poke(game,GRAVES)
	ck(game.has_meta("canon_C3A1_04"),"grave read fired")
	await poke(game,TEAK)
	ck(game.has_meta("canon_C3A2_01"),"communion fired")
	await poke(game,GRAVES)
	ck(game.has_meta("canon_C3A2_04"),"elder silence fired")
	await poke(game,TEMPLE)
	ck(game.has_meta("canon_C3A3_01"),"caretaker door fired")
	await poke(game,GRAVES)
	ck(game.has_meta("canon_C3A3_03"),"asking the dead fired")
	await poke(game,TEMPLE)
	ck(game.has_meta("canon_C3A3_04"),"file scene fired")
	await poke(game,GRAVES)
	ck(game.has_meta("canon_C3A3_05"),"mound finish fired")
	print("CH3 FLOW: ",asserts," checks; ",errors.size()," failed. ",errors)
	quit(1 if errors.size()>0 else 0)
