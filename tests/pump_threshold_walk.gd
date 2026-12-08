extends SceneTree
## A floating sweep missed the 126 mm gallery floor lip. Physically enter,
## use the pressure bypass, leave, then re-enter offset from the centreline.
## No jump, dash, teleport (except initial placement) or movement overrides.
var game
var checks:=0
var failures:=0

func _initialize()->void:run.call_deferred()
func ck(yes:bool,reason:String)->bool:
	checks+=1
	if not yes:failures+=1;printerr("FAIL: ",reason)
	return yes
func ticks(count:int)->void:
	for i in count:await physics_frame
func walk(goal:Vector2)->bool:
	var player=game.player
	player.yaw=0.;player.pitch=0.
	var previous:=Vector2(player.position.x,player.position.z)
	for i in 300:
		var pos:=Vector2(player.position.x,player.position.z)
		if pos.distance_to(goal)<.18:
			player.touch_move=Vector2.ZERO
			return true
		player.touch_move=pos.direction_to(goal)
		if i%60==59:
			if pos.distance_to(previous)<.24:break
			previous=pos
		await physics_frame
	player.touch_move=Vector2.ZERO
	return false
func leg(to:Vector2,name:String)->bool:
	var ok:=await walk(to)
	return ck(ok,name+" -> "+str(to)+", player "+str(game.player.position))
func use_key()->void:
	for down:bool in [true,false]:
		var key:=InputEventKey.new();key.physical_keycode=KEY_E;key.keycode=KEY_E;key.pressed=down
		root.push_input(key,true)
	await ticks(2)
func finish()->void:
	var path:String=game.rpg.save_path
	game.queue_free();await ticks(3)
	for suffix:String in ["",".bak"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("PUMP THRESHOLD WALK CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))

func run()->void:
	game=load("res://main.tscn").instantiate();root.add_child(game);await process_frame
	game.rpg.save_path="user://pump-threshold-%d.json"%OS.get_process_id()
	game._new(true)
	# The approach after clearing the yard pack; no enemies regenerate. The
	# chapter remains unsolved and the optional service valve is untouched.
	game.progress.pump.spawned=true
	var player=game.player
	player.global_position=Vector3(-78,.03,64);player.velocity=Vector3.ZERO
	await ticks(5)
	for to:Vector2 in [Vector2(-95,80),Vector2(-103,85),Vector2(-107,89.2),Vector2(-114,89.2)]:
		if not await leg(to,"yard road to actual exterior entry"):await finish();return
	if not await leg(Vector2(-114,85.9),"walk onto raised gallery floor, no jump"):await finish();return
	ck(player.is_on_floor() and player.position.y>.065,"capsule stands on the 126 mm slab instead of going under it")
	for to:Vector2 in [Vector2(-114,78),Vector2(-112.20,77.55)]:
		if not await leg(to,"gallery central aisle to valve"):await finish();return
	player.touch_move=Vector2.ZERO;await ticks(15)
	var gallery=game.world.get_node("StormPumpGallery")
	var target:Vector3=gallery.to_global(gallery.CTRL)
	var look:Vector3=player.camera.global_position.direction_to(target)
	player.yaw=atan2(-look.x,-look.z);player.pitch=asin(look.y)
	await ticks(12)
	ck(game._interaction_focus().get("id","")=="gallery-bypass","authored valve is aimable from the walking route")
	var before:int=game.rpg.fragments
	await use_key();await ticks(20)
	ck(gallery.engaged and bool(game.progress.get("gallery_bypass",false)) and game.rpg.fragments==before+1,"normal E primes the bypass and grants exactly one fragment")
	await use_key()
	ck(game.rpg.fragments==before+1 and not bool(game.progress.pump.get("done",false)),"no duplicate fragment, no main-chapter shortcut")
	for to:Vector2 in [Vector2(-114,78.6),Vector2(-114,85.7),Vector2(-113.32,89.3),Vector2(-113.32,85.7),Vector2(-114.68,85.7),Vector2(-114.68,89.3)]:
		if not await leg(to,"walk out and back on both sides of the ramp"):await finish();return
	ck(player.position.y<.04 and game.screen=="play","stock player returns to yard grade")
	await finish()
