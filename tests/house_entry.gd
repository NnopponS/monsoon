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
	turn(to)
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
		turn(Vector2(bt.global_position.x,bt.global_position.z))
		await process_frame
		key(KEY_E,true);key(KEY_E,false)
		await drain_canon()
		await click(0)
	await drain_canon()
	# west lane house at (-17, 1.6): cross the marsh edge, mount the ramped walkway,
	# climb the stairs, stand inside the interior.
	for wp in [Vector2(1.0,4.5),Vector2(2.0,4.5),Vector2(3.0,4.5),Vector2(4.0,4.5),Vector2(4.5,5.0),Vector2(5.5,5.0),Vector2(6.5,5.0),Vector2(7.0,4.5),Vector2(7.0,3.5),Vector2(7.0,2.5),Vector2(7.5,2.0),Vector2(8.5,2.0),Vector2(10.5,2.0),Vector2(10.5,1.5)]:
		await walk(wp)
		if failed:return
	# up the stairs toward the interior of the east lane house at (13.9, 1.25)
	await walk(Vector2(10.6,1.25),260)
	if failed:return
	await walk(Vector2(12.4,1.25),200)
	if failed:return
	await walk(Vector2(13.6,1.25),200)
	check(g.p.global_position.y>0.30,"climbed to stilt floor height y="+str(snappedf(g.p.global_position.y,0.01)))
	var d:=xz(g.p.global_position).distance_to(Vector2(13.9,1.25))
	check(d<2.6,"standing inside the east lane house d="+str(snappedf(d,0.01)))
	# no softlock: the way back out of the marsh onto the lane must exist
	for wp in [Vector2(10.5,2.0),Vector2(8.5,2.0),Vector2(7.5,2.0),Vector2(7.0,2.5),Vector2(7.0,3.5),Vector2(7.0,4.5),Vector2(6.5,5.0),Vector2(5.5,5.0),Vector2(3.0,4.5),Vector2(0,4.5)]:
		await walk(wp)
		if failed:return
	print("HOUSE ENTRY: ",checks," checks, 0 failed; interior reached and returned.")
	quit()
