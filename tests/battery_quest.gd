extends SceneTree
var failed:=0
func check(c:bool,m:String):
	if not c: failed+=1;print("FAIL: "+m)
func _init():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame;await process_frame
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	game.inv.stage="investigate"
	var bat:Node3D=game.marks.get("item_battery")
	check(bat!=null,"battery spawned")
	game.p.global_position=bat.global_position+Vector3(0.3,0,0.3)
	game.p.face(bat.global_position)
	await process_frame
	check(game.nearest_to_player()=="item_battery","nearest is battery, got "+game.nearest_to_player())
	game.interact()
	await process_frame
	check(game.ui.inv_items.has("item_battery"),"battery taken")
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	var sl:Node3D=game.marks["sluice"]
	game.p.global_position=sl.global_position+Vector3(0.3,0,0.3)
	game.p.face(sl.global_position)
	await process_frame
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	await process_frame
	check(game.nearest_to_player()=="sluice","nearest is sluice, got "+game.nearest_to_player())
	var trust_before:int=game.inv.trust
	game.interact()
	await process_frame;await process_frame
	check(game.has_meta("sq_battery_done"),"battery quest flag")
	check(game.inv.trust==trust_before+1,"trust increased")
	check(not game.ui.inv_items.has("item_battery"),"battery installed")
	if failed==0: print("BATTERY: all checks passed")
	else: print("BATTERY: %d FAILED"%failed)
	quit()
