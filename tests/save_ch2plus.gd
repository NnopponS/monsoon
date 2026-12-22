extends SceneTree
## save continuity for chapters 2-4: stage, canon flags and a sane spawn must
## survive a cold restore — the trigger chains re-derive from meta, so the
## spawn only needs to be safe ground, never exact.
var asserts:=0
var errors:Array=[]
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func _initialize():call_deferred("run")
func _process(_dt):return false
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	for f in ["user://khlong_tan_options.cfg","user://monsoon_save.json"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame;await process_frame
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	for st in ["ch2a1","ch2a3","ch3","ch4"]:
		game.inv.stage=st
		game.set_meta("canon_C2A1_14",true)
		game.set_meta("canon_C3A3_05",true)
		game.hp=71.0
		game.save_game()
		ck(FileAccess.file_exists("user://monsoon_save.json"),"save written for "+st)
		game.inv.stage="entry"
		game.remove_meta("canon_C3A3_05")
		game.hp=100.0
		await game.restore_save()
		ck(game.inv.stage==st,"stage "+st+" restored")
		ck(game.has_meta("canon_C3A3_05"),"canon flags restored for "+st)
		ck(game.hp==71.0,"hp restored for "+st)
		ck(game.p.global_position.distance_to(Vector3(0,0.1,6.0))<3.0,"safe spawn for "+st+" (got %s)"%str(game.p.global_position))
	print("CH2+ SAVE: ",asserts,"/",asserts+errors.size()," passed. ",errors)
	quit(1 if errors.size()>0 else 0)
