extends SceneTree
## Melee regression: a faced swing inside the cone must repel the stalker.
## Guards the exact failure the playtests kept hitting — swings that connect
## visually but never register because of range, cone or target-selection bugs.
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)

func drain_canon(game):
	for _i in 170:
		if game.page!="canon":break
		var cb:Button=game.ui.buttons.get_child(0)
		if cb.get_meta("choice")!="canon_next":break
		cb.pressed.emit()

func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	if FileAccess.file_exists("user://khlong_tan_options.cfg"):
		DirAccess.remove_absolute("user://khlong_tan_options.cfg")
	if FileAccess.file_exists("user://monsoon_save.json"):
		DirAccess.remove_absolute("user://monsoon_save.json")
	var packed=load("res://main.tscn")
	if not packed:
		quit(2);return
	var game=packed.instantiate();root.add_child(game)
	await process_frame
	# skip the story: the melee system only cares about stage, weapon and positions
	game.reopen_world()
	game.inv.stage="listen"
	await process_frame
	drain_canon(game)
	await process_frame
	game.ui.add_inventory("item_pipe","dockyard pipe")
	await process_frame
	drain_canon(game)
	var fwd:Vector3=Vector3(sin(game.p.yaw),0,cos(game.p.yaw))*-1.0
	var ghost:Node3D=game.actors.ghost
	ghost.visible=true
	ghost.global_position=game.p.global_position+fwd*2.2
	await physics_frame
	var before:Vector3=ghost.global_position
	game.rush_state=0
	game.rush_clock=999.0
	game.stamina=100.0
	game.swing_cd=0.0
	game.try_melee_swing()
	ck(game.swing_cd>0.0,"swing starts with stamina")
	for i in 24:
		await physics_frame
	var moved:float=ghost.global_position.distance_to(before)
	ck(moved>0.9,"pipe swing repels the stalker (moved %.2f)"%moved)
	# facing away must NOT hit — the cone matters
	ghost.global_position=game.p.global_position+fwd*2.2
	game.p.yaw+=PI
	game.p.rotation.y=game.p.yaw
	await physics_frame
	before=ghost.global_position
	game.swing_cd=0.0
	game.rush_state=0
	game.rush_clock=999.0
	game.stamina=100.0
	game.try_melee_swing()
	for i in 24:
		await physics_frame
	moved=ghost.global_position.distance_to(before)
	ck(moved<0.9,"back-turned swing misses")
	# natural hunt dynamics: the stalker only closes while unwatched — face away
	# as it drifts in, then spin and counter inside the loom window, exactly the
	# real-play sequence the playtests exercise
	game.remove_meta("ghost_struck_once")
	game.p.global_position=Vector3(0,0.05,20.0)
	game.p.yaw=0.0
	game.p.rotation.y=0.0
	# ghost behind the player (player faces +yaw away from it)
	var behind:Vector3=Vector3(sin(game.p.yaw),0,cos(game.p.yaw))*11.0
	ghost.global_position=game.p.global_position+behind
	ghost.visible=true
	var swing_done:=false
	var spun:=false
	for i in 900:
		await physics_frame
		if game.page=="canon": drain_canon(game)
		game.rush_clock=999.0
		game.stamina=100.0
		var d2:float=ghost.global_position.distance_to(game.p.global_position)
		if not spun and d2<2.5:
			# the whisper swells — spin to face it, then swing next frame
			spun=true
			game.p.yaw+=PI
			game.p.rotation.y=game.p.yaw
			await physics_frame
			game.swing_cd=0.0
			game.try_melee_swing()
			swing_done=true
		if swing_done: break
	ck(swing_done,"stalker closes to loom range while unwatched")
	for i in 30:
		await physics_frame
	ck(game.has_meta("ghost_struck_once"),"natural spin-counter registers as a hit")
	game.queue_free()
	if errors.is_empty():print("MELEE: %d checks; 0 failed."%asserts)
	else:print("MELEE: %d checks; %d FAILED: %s"%[asserts,errors.size(),str(errors)])
	quit(0 if errors.is_empty() else 1)
