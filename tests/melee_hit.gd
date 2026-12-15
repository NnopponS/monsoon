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

func run():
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
	game.ui.modal=false
	game.page=""
	game.inv.stage="listen"
	game.ui.add_inventory("item_pipe","dockyard pipe")
	await process_frame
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
	game.queue_free()
	if errors.is_empty():print("MELEE: %d checks; 0 failed."%asserts)
	else:print("MELEE: %d checks; %d FAILED: %s"%[asserts,errors.size(),str(errors)])
	quit(0 if errors.is_empty() else 1)
