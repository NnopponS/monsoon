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
	var kite:Node3D=game.marks.get("item_trap")
	check(kite!=null,"kite spawned")
	game.p.global_position=kite.global_position+Vector3(0.3,0,0.3)
	game.p.face(kite.global_position)
	await process_frame
	check(game.nearest_to_player()=="item_trap","nearest is kite, got "+game.nearest_to_player())
	game.interact()
	await process_frame
	check(game.ui.inv_items.has("item_trap"),"kite taken")
	var oat:Node3D=game.marks.get("npc_khwan")
	check(oat!=null,"oat exists in marks")
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	game.p.global_position=oat.global_position+Vector3(0.4,0,0.4)
	game.p.face(oat.global_position)
	await process_frame
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	await process_frame
	check(game.nearest_to_player()=="npc_khwan","nearest is oat, got "+game.nearest_to_player())
	var trust_before:int=game.inv.trust
	game.interact()
	await process_frame;await process_frame
	check(game.has_meta("sq_pots_done"),"quest done flag")
	check(game.inv.trust==trust_before+1,"trust increased")
	check(not game.ui.inv_items.has("item_trap"),"kite handed over")
	if failed==0: print("POTS: all checks passed")
	else: print("POTS: %d FAILED"%failed)
	quit()
