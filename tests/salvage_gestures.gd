extends SceneTree
const M=preload("res://src/systems/salvage_meter.gd")
var hits:Array[String]=[]
var fail:=0
var n:=0
var game:Node
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,label:String)->void:
	n+=1
	if ok:return
	fail+=1
	printerr("FAIL: ",label)
func refresh(id:String)->void:
	for o in game.nodes:
		if o.id==id:
			game.player.position=Vector3(o.position)+Vector3.UP
			game._interact()
			return
func meter():
	for c in game.ui.overlay.get_children():
		if c.get_script()==M:return c
	return null
func at(widget:Control,p:Vector2)->Vector2:
	return widget._origin()+p*widget._factor()
func gesture(from:Vector2,to:Vector2,touch:bool=false)->void:
	var widget=await get_meter()
	if widget==null:return
	if touch:
		var touch_in:=InputEventScreenTouch.new();touch_in.index=3;touch_in.pressed=true;touch_in.position=at(widget,from)
		widget._gui_input(touch_in)
		var move:=InputEventScreenDrag.new();move.index=3;move.position=at(widget,to)
		widget._gui_input(move)
		var touch_out:=InputEventScreenTouch.new();touch_out.index=3;touch_out.position=at(widget,to)
		widget._gui_input(touch_out)
	else:
		var down:=InputEventMouseButton.new();down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;down.position=at(widget,from)
		widget._gui_input(down)
		var move:=InputEventMouseMotion.new();move.position=at(widget,to)
		widget._gui_input(move)
		var up:=InputEventMouseButton.new();up.button_index=MOUSE_BUTTON_LEFT;up.position=at(widget,to)
		widget._gui_input(up)
	await process_frame
func get_meter():
	await process_frame
	return meter()
func tap(point:Vector2)->void:
	await gesture(point,point)
func run()->void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.rpg.save_path="user://drag-case-"+str(OS.get_process_id())+".json"
	game._new(true)
	refresh("stash-0")
	check(game.screen=="choice" and is_instance_valid(meter()),"game opens actual fixture from world interaction")
	var buttons:=0
	for c in game.ui.overlay.get_children():
		if c is Button:buttons+=1
	check(buttons==0,"no stack of UI buttons")
	var dest:=M.DIAL+Vector2.UP.rotated(float(game.salvage_state.target)*TAU/4.)*41.
	await gesture(M.DIAL+Vector2(0,20),dest)
	check(game.salvage_state.needle==game.salvage_state.target and not game.progress.records.has("stash-0"),"mouse turns dial without crediting loot")
	await tap(M.TEST)
	check(game.salvage_state.stage==1,"switch verifies the dial")
	await tap(M.LID)
	check(game.progress.records.has("stash-0") and game.screen=="play","physical lid gives reward")
	refresh("stash-2")
	await gesture(M.LEAD,M.SOCKET,true)
	check(game.salvage_state.stage==0,"plugging into live circuit does not advance")
	await gesture(M.ISOLATE,M.ISOLATE,true)
	await gesture(M.LEAD,M.SOCKET+Vector2(3,2),true)
	check(game.salvage_state.stage==2,"touch drag seats isolated lead")
	await gesture(M.SEND,M.SEND,true)
	check(game.progress.records.has("stash-2"),"touch powers connected case")
	refresh("stash-4")
	await gesture(M.LIFT,M.LIFT+Vector2(0,-25))
	check(game.salvage_state.stage==1,"raise the physical handle")
	await gesture(M.BOLT,M.BOLT+Vector2(28,0))
	check(game.salvage_state.stage==2,"slide the bolt")
	await gesture(M.PULL,M.PULL+Vector2(0,24),true)
	check(game.progress.records.has("stash-4"),"pull latch after legitimate release")
	refresh("stash-6")
	var esc:=InputEventKey.new();esc.keycode=KEY_ESCAPE;esc.pressed=true
	var widget=await get_meter();widget._gui_input(esc)
	await process_frame
	check(game.screen=="play" and not game.progress.records.has("stash-6"),"keyboard escape closes without reward")
	game.queue_free()
	await process_frame
	print("DIRECT GESTURES ",n," checks ",fail," fails")
	quit(int(fail>0))
