extends SceneTree
## Touch ownership must end when a story cut takes control from the player.
var game:Node
var count:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(condition:bool,label:String)->void:
	count+=1
	if not condition:
		failures+=1
		printerr("FAIL ",label)
func settle()->void:
	for i in 4:await process_frame
func touch(id:int,at:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id;e.position=at;e.pressed=down
	root.push_input(e,true)
func run()->void:
	game=load("res://main.tscn").instantiate();root.add_child(game)
	await settle()
	game.rpg.save_path="user://mobile-ux-%d.json"%OS.get_process_id()
	root.size=Vector2i(844,390);root.content_scale_size=root.size
	game.ui.touch_enabled=true
	game.ui.set_language("en" if game.ui.lang=="th" else "th")
	game._screen("play");await settle()
	var move:Control=game.ui.field_touch_move
	var look:Control=game.ui.field_touch_look
	var left:=move.get_global_rect().get_center()+Vector2(0,-29)
	var right:=look.get_global_rect().get_center()+Vector2(31,0)
	touch(2,left,true);touch(4,right,true)
	check(game.player.touch_move.y<-.4 and game.player.touch_look.x>.4,"both touch sticks drive the actual player before the cut")
	game._screen("cinematic")
	check(move.touch_index==-1 and look.touch_index==-1,"story cut releases both touch owners")
	check(game.ui.touch_move==Vector2.ZERO and game.ui.touch_look==Vector2.ZERO,"no deflection survives in the HUD during the cut")
	# The second finger lifts during the cut; the movement thumb is still resting.
	touch(4,right,false)
	game._screen("play");await settle()
	check(game.player.touch_move==Vector2.ZERO and game.player.touch_look==Vector2.ZERO,"returning from the cut cannot drift or turn the player")
	touch(6,left,true);touch(7,right,true)
	check(move.touch_index==6 and look.touch_index==7,"fresh fingers can move and aim immediately after story cut")
	touch(2,left,false);touch(6,left,false);touch(7,right,false)
	check(game.player.touch_move==Vector2.ZERO and game.player.touch_look==Vector2.ZERO,"release new fingers stops movement and aim")
	touch(8,left,true);touch(9,right,true)
	check(game.player.touch_move.length()>.4 and game.player.touch_look.length()>.4,"active sticks before focus loss")
	game.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.player.touch_move==Vector2.ZERO and game.player.touch_look==Vector2.ZERO and move.touch_index==-1 and look.touch_index==-1,"app switching releases both sticks even when the OS drops finger-up")
	touch(8,left,false);touch(9,right,false)
	game.ui.touch_enabled=false
	game.ui.set_language("en" if game.ui.lang=="th" else "th")
	root.size=Vector2i(1280,720);root.content_scale_size=root.size
	game._screen("cinematic");game._screen("play");await settle()
	check(game.player.active and game.ui.field.is_visible_in_tree() and game.ui.field_touch_move==null,"desktop returns to play without introducing virtual sticks")
	game.queue_free();await settle()
	print("MONSOON mobile input: ",count," checks, ",failures," failures");quit(int(failures>0))
