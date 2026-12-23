extends SceneTree
## chapters 2-4 guidance: the objective line is never blank and the guide
## target chain advances exactly with the canon meta chain.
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
	# ch2 act 1 chain
	game.inv.stage="ch2a1"
	ck(game.ch2plus_guide_target()=="boat_hire","act1 starts at the boat")
	game.set_meta("canon_C2A1_06",true)
	ck(game.ch2plus_guide_target()=="c2_crate","after arrival: the crate")
	# carrying a bundle points at its family
	game.ui.add_inventory("bundle_fan","test fan bundle")
	ck(game.ch2plus_guide_target()=="c2_shed1","carrying the fan: first shed")
	game.ui.remove_inventory("bundle_fan")
	ck(game.ch2plus_guide_target()=="c2_crate","empty-handed again: the crate")
	game.set_meta("canon_C2A1_07",true)
	game.set_meta("canon_C2A1_08",true)
	game.set_meta("canon_C2A1_09",true)
	ck(game.ch2plus_guide_target()=="c2_teak","after sheds+sala: the teak")
	game.set_meta("canon_C2A1_11",true)
	game.set_meta("canon_C2A1_13",true)
	ck(game.ch2plus_guide_target()=="q_mill","act1 ends at the mill")
	# objective text never blank in any ch2+ stage
	for st in ["ch2a1","ch2a2","ch2a3","ch3","ch4"]:
		game.inv.stage=st
		game.update_objective()
		ck(game.ui.quest.text!="","objective not blank in "+st)
		ck(game.ch2plus_guide_target()!="" or game.has_meta("canon_C4A3_04"),"guide target present in "+st)
	# ch4 chain
	game.inv.stage="ch4"
	for m in game.get_meta_list():
		if str(m).begins_with("canon_C"): game.remove_meta(m)
	ck(game.ch2plus_guide_target()=="camp_spot","ch4 starts at the camp")
	game.set_meta("canon_C4A1_01",true)
	ck(game.ch2plus_guide_target()=="shrine","after letter: the shrine")
	# chapter labels
	game.inv.stage="ch2a2"
	ck(game.chapter_label()=="บทที่ ๒","thai chapter label ch2")
	game.inv.stage="ch4"
	ck(game.chapter_label_en()=="CHAPTER 04","english chapter label ch4")
	print("CH2+ GUIDE: ",asserts,"/",asserts+errors.size()," passed. ",errors)
	quit(1 if errors.size()>0 else 0)
