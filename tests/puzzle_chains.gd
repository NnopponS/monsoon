extends SceneTree
## Physical puzzle chain verification: gear+oil->greased->sluice, offerings->shrine.
var failed:=0

func ck(ok:bool,msg:String):
	if not ok: failed+=1;print("FAIL: ",msg)

func _init():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	await process_frame
	game.ui.clear_modal()
	game.ui.modal=false
	game.page=""
	game.inv.stage="investigate"

	# --- gear/oil chain ---
	for item in ["item_gear","item_oil"]:
		ck(game.marks.has(item),"mark exists "+item)
		if game.marks.has(item):
			game.p.global_position=(game.marks[item] as Node3D).global_position+Vector3(0.3,0,0.3)
			game.p.face((game.marks[item] as Node3D).global_position)
			await process_frame
			var near:String=game.nearest_to_player()
			ck(near==item,"nearest is "+item+" got "+near)
			game.take_world_item(item)
			await process_frame
	ck(game.ui.inv_items.has("item_gear"),"gear in inventory")
	ck(game.ui.inv_items.has("item_oil"),"oil in inventory")
	# combine happens after 1.1s timer
	game.banter_lines.clear()
	await game.create_timer(1.4).timeout
	ck(game.ui.inv_items.has("greased_gear"),"greased gear combined")

	# --- sluice placement ---
	ck(game.marks.has("sluice"),"sluice mark")
	if game.marks.has("sluice"):
		game.p.global_position=(game.marks["sluice"] as Node3D).global_position+Vector3(0.3,0,0.3)
		game.p.face((game.marks["sluice"] as Node3D).global_position)
		await process_frame
		var n2:String=game.nearest_to_player()
		ck(n2=="sluice","nearest sluice got "+n2)
		game.interact()
		await process_frame
		ck(game.has_meta("sluice_fixed"),"sluice fixed after placement")

	# --- offerings chain ---
	for oid in ["item_flowers","item_incense","item_candle"]:
		if game.marks.has(oid):
			game.p.global_position=(game.marks[oid] as Node3D).global_position+Vector3(0.3,0,0.3)
			game.p.face((game.marks[oid] as Node3D).global_position)
			await process_frame
			game.take_world_item(oid)
			await process_frame
	ck(game.ui.inv_items.has("item_flowers"),"flowers taken")
	ck(game.ui.inv_items.has("item_incense"),"incense taken")
	ck(game.ui.inv_items.has("item_candle"),"candle taken")
	# shrine placement
	game.p.global_position=Vector3(0,0.2,37.3)+Vector3(0.5,0,0.5)
	game.p.face(Vector3(0,0.2,37.3))
	await process_frame
	var n3:String=game.nearest_to_player()
	ck(n3=="shrine","nearest shrine got "+n3)
	game.try_offer_at_shrine()
	await process_frame
	ck(int(game.get_meta("offerings_placed",0))==3,"3 offerings placed, got "+str(game.get_meta("offerings_placed",0)))
	ck(game.ui.inv_items.has("blessing"),"blessing reward granted")

	if failed==0: print("PUZZLE CHAINS: all checks passed")
	else: print("PUZZLE CHAINS: ",failed," FAILED")
	quit()
