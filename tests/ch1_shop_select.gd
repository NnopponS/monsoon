extends SceneTree
## Position/occlusion fixture; not a walking test. Each layer is isolated by an
## otherwise valid target, then restoring the same ground-floor point and view.
var g
var checks:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func assert_that(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);push_error(label)
func probe(what:String):
	var at:Vector3=g.shop_marks[what+"_approach"].global_position
	var aim:Vector3=g.shop_marks[what+"_sight"].global_position
	var level:float=g.world.find_child("mali_upper",true,false).global_position.y
	g.p.global_position=at+Vector3.UP*.01
	g.p.face(aim);await physics_frame;await physics_frame
	assert_that(g.nearest_to_player()==what,what+" baseline facing on the floor")
	# Same XZ and same bearing, simply on the real upper floor above the approach.
	g.p.global_position=Vector3(at.x,level+.01,at.z)
	await physics_frame;await physics_frame
	assert_that(g.p.is_on_floor(),what+" feet supported by real upstairs collider")
	assert_that(g.nearest_to_player()=="",what+" same XZ but upstairs cannot inspect")
	g.interact();assert_that(not g.ui.modal,what+" upper floor cannot open a panel")
	g.p.global_position=at+Vector3.UP*.01;g.p.face(aim)
	await physics_frame;await physics_frame
	assert_that(g.nearest_to_player()==what,what+" restored floor restores context")
	# Real physics body inserted halfway along a known-valid sightline. Its addition
	# and removal are the only change. It is not part of the playable environment.
	var wall:=StaticBody3D.new(); g.world.add_child(wall)
	wall.global_position=g.p.cam.global_position.lerp(aim,.55)
	var b:=BoxShape3D.new();b.size=Vector3(.18,1.1,1.1)
	var shape:=CollisionShape3D.new();shape.shape=b;wall.add_child(shape)
	await physics_frame;await physics_frame
	assert_that(g.nearest_to_player()=="",what+" solid occluder hides a reachable target")
	g.interact();assert_that(not g.ui.modal,what+" no panel through solid occluder")
	wall.queue_free();await process_frame;await physics_frame;await physics_frame
	assert_that(g.nearest_to_player()==what,what+" removing occluder restores prompt")
func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate();root.add_child(g)
	await physics_frame;await physics_frame
	if not g.shop_marks.has("mali_approach") or not g.shop_marks.has("ledger_approach"):
		printerr("Missing shop marks");quit(1);return
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g);g.interact();g.act("lift")
	assert_that(g.inv.stage=="meet","shutter lifted normally")
	await probe("mali");g.interact();g.act("ask");g.act("meet")
	assert_that(g.inv.stage=="investigate","conversation unlocks documents normally")
	await probe("ledger")
	print("Shop selection positioned controls: ",checks," checks, ",errors.size()," failed (separate from no-warp traversal).")
	quit(0 if errors.is_empty() else 1)
