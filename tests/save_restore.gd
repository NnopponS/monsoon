extends SceneTree
var failed:=0
func check(c:bool,m:String):
	if not c: failed+=1;print("FAIL: "+m)
func _init():
	preload("res://tests/profile_guard.gd").enforce(self)
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame;await process_frame
	# simulate mid-game state
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	game.inv.stage="investigate"
	game.inv.facts={"ledger":"last_truck"}
	game.inv.trust=1
	game.ui.add_inventory("item_kite","kite")
	game.set_meta("sq_kites_done",true)
	game.save_game()
	check(FileAccess.file_exists("user://monsoon_save.json"),"save file written")
	# wipe state like a fresh session
	game.inv.stage="entry"
	game.inv.facts={}
	game.inv.trust=0
	game.ui.inv_items.clear()
	game.remove_meta("sq_kites_done")
	# restore
	await game.restore_save()
	for i in range(6): await process_frame
	check(game.inv.stage=="investigate","stage restored, got "+game.inv.stage)
	check(game.inv.facts.has("ledger"),"facts restored")
	check(game.inv.trust==1,"trust restored")
	check(game.has_meta("sq_kites_done"),"flags restored")
	check(game.ui.inv_items.has("item_kite"),"inventory restored")
	if failed==0: print("SAVE: all checks passed")
	else: print("SAVE: %d FAILED"%failed)
	quit()
