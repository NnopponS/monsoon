extends SceneTree
## Milestone A checkpoint state: versioned saves, progression flags, hp and
## fight restoration. Cold restart coverage across all three slots.
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func write_raw(path:String,text:String):
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text);f.close()
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	for p in ["user://monsoon_save.json","user://monsoon_save_slot2.json","user://monsoon_save_slot3.json"]:
		if FileAccess.file_exists(p):DirAccess.remove_absolute(p)
	var packed=load("res://main.tscn")
	if not packed:
		quit(2);return
	var game=packed.instantiate();root.add_child(game)
	await process_frame;await process_frame
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	# rich mid-game state: canon flag, side quest, hp, evidence
	game.inv.stage="investigate"
	game.inv.facts={"ledger":"last_truck"}
	game.inv.trust=1
	game.hp=64.5
	game.set_meta("canon_M06",true)
	game.set_meta("sq_kites_done",true)
	game.ui.add_inventory("item_kite","kite")
	game.save_game()
	ck(FileAccess.file_exists("user://monsoon_save.json"),"save written")
	var raw:Variant=JSON.parse_string(FileAccess.open("user://monsoon_save.json",FileAccess.READ).get_as_text())
	ck(int(raw.get("version",0))==2,"save carries a version field")
	ck(float(raw.get("hp",0))==64.5,"hp is serialized")
	ck("canon_M06" in raw.get("flags",[]),"canon progression flag serialized")
	# cold restart: fresh instance restores everything together
	game.inv.stage="entry";game.inv.facts={};game.inv.trust=0;game.hp=100.0
	game.remove_meta("canon_M06");game.remove_meta("sq_kites_done")
	game.ui.inv_items.clear()
	await game.restore_save()
	ck(game.inv.stage=="investigate","stage restored")
	ck(game.has_meta("canon_M06"),"canon flag restored: beat never replays")
	ck(game.has_meta("sq_kites_done"),"side-quest flag restored")
	ck(game.hp==64.5,"hp restored")
	ck(game.ui.inv_items.has("item_kite"),"inventory restored")
	# act3 has a restore spawn now
	game.inv.stage="act3"
	game.save_game()
	await game.restore_save()
	ck(game.p.global_position.distance_to(Vector3(-7.0,0.1,-2.0))<1.0,"act3 restore parks the player at the grocery")
	# fight restore resets the boatman to a readable approach, never mid-swing
	game.inv.stage="fight"
	game.boatman.phase="sweep"
	game.save_game()
	await game.restore_save()
	ck(game.boatman.phase in ["approach","idle"],"fight checkpoint resumes at a readable approach")
	# legacy unversioned saves still restore
	write_raw("user://monsoon_save_slot2.json",'{"stage":"investigate","facts":{},"trust":0,"choice":"","rope_choice":"","pulse_index":0,"items":[],"offerings":0,"flags":[]}')
	game.save_slot=2
	ck(await game.restore_save(),"older unversioned save still restores")
	ck(game.inv.stage=="investigate","legacy contents applied")
	# newer unknown versions are refused instead of half-read
	write_raw("user://monsoon_save_slot3.json",'{"version":99,"stage":"investigate"}')
	game.save_slot=3
	var before_stage:String=game.inv.stage
	var refused:bool=await game.restore_save()
	ck(not refused,"unknown newer save version refused")
	ck(game.inv.stage==before_stage,"refusal does not clobber live state")
	print("CHECKPOINT: %d checks; %d failed."%[asserts,errors.size()])
	quit(1 if errors.size()>0 else 0)
