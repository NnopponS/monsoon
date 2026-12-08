extends SceneTree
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
	for i in 650:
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
	print("TOWER SERVICE STRIP CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))


func run()->void:
	game=load("res://main.tscn").instantiate();root.add_child(game);await process_frame
	game.rpg.save_path="user://tower-service-walk-%d.json"%OS.get_process_id()
	game._new(true);game.progress.tower.spawned=true
	var p=game.player
	p.global_position=Vector3(73,.03,69);p.velocity=Vector3.ZERO
	await ticks(5)
	var cable=preload("res://tower_maintenance.gd")
	# Require the live world instance to have built the raised locator, not just
	# a preloaded script with plausible coordinates. Ray stops above flat turf.
	var cross_axis:Vector2=cable.RUN[0].direction_to(cable.RUN[2]).orthogonal()
	var marker_at:Vector2=cable.RUN[1]+cross_axis*.97
	var marker_tip:=Vector3(marker_at.x,1.4,marker_at.y)
	var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(marker_tip,marker_tip-Vector3.UP*1.2))
	ck(not hit.is_empty() and hit.collider==game.world.blockers,"solid cable locator on actual playing surface")
	var grass=game.world.get_node("MonsoonMeadow")
	var closest_grass:=INF
	for i in [1,4,6]:
		for plant:Dictionary in grass.instances:
			var at:Vector2=plant.at
			closest_grass=minf(closest_grass,at.distance_to(cable.RUN[i]))
	print("Closest grass root to service cover center = ",closest_grass)
	ck(closest_grass>1.90,"grass preserves working access to every service cover")
	for row:Dictionary in game.nodes:
		if row.get("id","") not in ["tower","tower-note-0","tower-note-1","person-fon"]:continue
		var at:Vector3=row.position;var pos:=Vector2(at.x,at.z);var nearest:=999.
		for i in range(1,cable.RUN.size()):
			nearest=minf(nearest,pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,cable.RUN[i-1],cable.RUN[i])))
		ck(nearest>3.0,"tower clue / quest and NPC clear of cable strips: %s %s"%[row.id,nearest])
	if not await leg(Vector2(95,95),"unbroken tower road from northwest junction"):await finish();return
	for row:Dictionary in game.nodes:
		if row.get("id","") not in ["tower-note-0","tower-note-1"]:continue
		var at:Vector3=row.position;var goal:=Vector2(at.x,at.z+1.54)
		if not await leg(goal,"tower note reached on foot"):await finish();return
		await ticks(12)
		var look:Vector3=p.camera.global_position.direction_to(at+Vector3.UP*.31)
		p.yaw=atan2(-look.x,-look.z);p.pitch=asin(look.y)
		await ticks(13)
		ck(game._interaction_focus().get("id","")==row.id,"unobstructed focus "+str(row.id))
		await use_key()
		ck(game.progress.tower.read.has(row.id),"normal E reads "+str(row.id))
	ck(game.progress.tower.read.size()==2 and not game.progress.tower.done,"no changed chapter reward")
	await finish()
