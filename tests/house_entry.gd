extends SceneTree
## Regression: village lane houses must be physically enterable — round-8/9 killer.
## Real key events through the unchanged controller; no position/velocity writes.
var g
var failed:=false
var checks:=0
var previous_position:=Vector3.ZERO
func _initialize(): call_deferred("run")
func check(ok:bool,label:String):
	checks+=1
	if not ok and not failed:
		failed=true
		printerr("HOUSE FAILED: ",label," at ",g.p.global_position)
		quit(1)
func key(k:Key,down:bool):
	var e:=InputEventKey.new()
	e.keycode=k;e.physical_keycode=k;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func move_tick():
	await physics_frame
	previous_position=g.p.global_position
func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func heading_error(to:Vector2)->float:
	var d:=to-xz(g.p.global_position)
	return wrapf(atan2(-d.x,-d.y)-float(g.p.yaw),-PI,PI)
func turn(to:Vector2):
	for i in 130:
		var err:=heading_error(to)
		if absf(err)<0.023:break
		var k:=KEY_Q if err>0.0 else KEY_R
		key(k,true);await move_tick();key(k,false)
func walk(to:Vector2,timeout_steps:=500):
	if failed:return
	await drain_canon()
	await turn(to)
	key(KEY_W,true)
	for step in timeout_steps:
		if xz(g.p.global_position).distance_to(to)<0.39:break
		if g.canon!=null:
			key(KEY_W,false)
			await drain_canon()
			key(KEY_W,true)
		var err:=heading_error(to)
		key(KEY_Q,err>0.026);key(KEY_R,err<-0.026)
		await move_tick()
	key(KEY_W,false);key(KEY_Q,false);key(KEY_R,false)
	await drain_canon()
	for i in 12:await move_tick()
	check(xz(g.p.global_position).distance_to(to)<0.55,"reachable "+str(to))
func drain_canon():
	await process_frame
	for _i in 200:
		if g.page!="canon":break
		key(KEY_E,true);key(KEY_E,false)
		await process_frame
func click(idx:int):
	await process_frame
	var b=g.ui.buttons.get_child(idx) if g.ui.buttons.get_child_count()>idx else null
	if b==null:return
	b.pressed.emit()
	await process_frame

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame;await physics_frame
	previous_position=g.p.global_position
	# new game through the visible cover, then the same opening a player clicks
	for i in 40:
		if g.page=="cover":break
		await process_frame
	await click(0)
	await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	if failed:return
	# unbolt the market shutter as a player would, then step into the lane
	var bt=g.world.find_child("barrier",true,false)
	if bt:
		await turn(Vector2(bt.global_position.x,bt.global_position.z))
		await process_frame
		key(KEY_E,true);key(KEY_E,false)
		await drain_canon()
		await click(0)
	await drain_canon()
	# the real player flow: up the lane road to a stilt-house stair foot,
	# RE-style climb prompt with E, then walk through the door gap.
	var cps:Array=g.world.get_meta("climb_points",[])
	check(cps.size()>0,"climb points registered")
	# pick the foot nearest the lane road in the village rows (z 8..24)
	var foot:=Vector3.ZERO
	var lip:=Vector3.ZERO
	var best:=999.0
	for cp in cps:
		var f:Vector3=cp["foot"]
		if f.z>7.0 and f.z<25.0 and absf(f.x)<8.0:
			var d:=f.distance_to(g.p.global_position)
			if d<best: best=d; foot=f; lip=cp["lip"]
	check(foot!=Vector3.ZERO,"village lane foot found")
	if failed:return
	# walk up the road centre, then approach the foot
	for wp in [Vector2(0.5,6.0),Vector2(0.9,9.0),Vector2(0.9,12.0)]:
		await walk(wp)
		if failed:return
	# stage near the foot without strict arrival: collision makes exact stops impossible
	var stage:=Vector2(foot.x*0.55,foot.z)
	await turn(stage)
	key(KEY_W,true)
	for i in 300:
		if Vector2(g.p.global_position.x,g.p.global_position.z).distance_to(stage)<1.3:break
		var err:=heading_error(stage)
		key(KEY_Q,err>0.026);key(KEY_R,err<-0.026)
		await move_tick()
	key(KEY_W,false);key(KEY_Q,false);key(KEY_R,false)
	# close in as far as collision allows; the climb prompt reaches 1.35 m
	await turn(Vector2(foot.x,foot.z))
	key(KEY_W,true)
	for i in 240:
		if Vector2(g.p.global_position.x,g.p.global_position.z).distance_to(Vector2(foot.x,foot.z))<1.15:break
		var err:=heading_error(Vector2(foot.x,foot.z))
		key(KEY_Q,err>0.026);key(KEY_R,err<-0.026)
		await move_tick()
	key(KEY_W,false);key(KEY_Q,false);key(KEY_R,false)
	check(Vector2(g.p.global_position.x,g.p.global_position.z).distance_to(Vector2(foot.x,foot.z))<1.35,"within climb reach of the foot")
	if failed:return
	# climb: the prompt offers E at the foot
	key(KEY_E,true);key(KEY_E,false)
	for i in 80:await move_tick()
	check(g.p.global_position.y>0.25,"climbed to stilt floor height y="+str(snappedf(g.p.global_position.y,0.01)))
	# walk through the door toward the house interior
	# thread the stair axis: the door gap sits straight past the lip
	var axis:=(Vector2(lip.x,lip.z)-Vector2(foot.x,foot.z)).normalized()
	var inner:=Vector2(lip.x,lip.z)+axis*2.1
	await turn(inner)
	key(KEY_W,true)
	for i in 240:
		if Vector2(g.p.global_position.x,g.p.global_position.z).distance_to(inner)<0.5:break
		var err:=heading_error(inner)
		key(KEY_Q,err>0.026);key(KEY_R,err<-0.026)
		await move_tick()
	key(KEY_W,false);key(KEY_Q,false);key(KEY_R,false)
	var dy:float=g.p.global_position.y
	check(dy>0.3,"still at floor height inside y="+str(snappedf(dy,0.01)))
	# no softlock: return to the doorway and climb back down with E
	var door_pt:=Vector2(lip.x,lip.z)
	await turn(door_pt)
	key(KEY_W,true)
	for i in 200:
		if Vector2(g.p.global_position.x,g.p.global_position.z).distance_to(door_pt)<0.75:break
		var err:=heading_error(door_pt)
		key(KEY_Q,err>0.026);key(KEY_R,err<-0.026)
		await move_tick()
	key(KEY_W,false);key(KEY_Q,false);key(KEY_R,false)
	key(KEY_E,true);key(KEY_E,false)
	for i in 90:await move_tick()
	check(g.p.global_position.y<0.3,"descended back to ground y="+str(snappedf(g.p.global_position.y,0.01)))
	if failed: return
	print("HOUSE ENTRY: ",checks," checks, 0 failed; interior reached and returned.")
	quit()
