extends "res://tests/expedition.gd"
## The genuine campaign sequence remains the driver. This subclass observes
## authored water/placement state without granting readiness or rewards.
var first_moment:=false
var final_seen:=false
var reset_seen:=false

func check(ok:bool, message:String)->void:
	super.check(ok,message)
	if message=="world instantiated":
		var water:Node3D=subject.world.get_node("MarketRunoff")
		super.check(not water.restored and is_zero_approx(water.flow),"new market is wet but not restored")
		var bm:MeshInstance3D=water.get_node("RunoffSheets")
		super.check(bm.mesh.get_surface_count()==1 and bm.mesh.surface_get_array_index_len(0)<100,"two local surfaces in one small draw")
		_check_practical(water)
	elif message=="gating market": pass
	elif message=="clues gate market":
		var water:Node3D=subject.world.get_node("MarketRunoff")
		super.check(not water.restored,"unread clue gate cannot animate the restored drain")
	elif message=="real hostile instances for market":
		var water:Node3D=subject.world.get_node("MarketRunoff")
		super.check(subject.progress.market.solved and not water.restored and is_zero_approx(water.flow),"triggered receiver does not clean water while encounter remains")
		first_moment=true
	elif message=="site repaired market":
		var water:Node3D=subject.world.get_node("MarketRunoff")
		super.check(first_moment and water.restored and subject.progress.market.done,"real E after solved fight starts localized drainage")
		water._process(2.)
		super.check(is_equal_approx(water.flow,1.) and is_equal_approx(float(water.mat.get_shader_parameter("flow")),1.),"water GPU parameter visibly matches restored state")
		subject.player.reduced_motion=true
		subject._refresh_marks()
		super.check(water.reduced and not water.is_processing() and is_zero_approx(float(water.mat.get_shader_parameter("active_motion"))),"reduced motion freezes animation while preserving clean state")
		subject._write();subject._title();subject._continue()
		super.check(water.restored and subject.progress.market.done,"the actual save/Continue reapplies restored runoff without replaying encounter")
		subject.player.reduced_motion=false;subject._refresh_marks()
		var prior_motion:int=subject.ui.motion_override
		subject.ui.motion_override=1
		subject._status()
		super.check(water.reduced and is_zero_approx(float(water.mat.get_shader_parameter("active_motion"))),"in-game reduced motion preference updates the same water surface")
		subject.ui.motion_override=prior_motion
		subject._status()
		final_seen=true
		_clearance()
	elif message=="fresh run resets quest":
		var water:Node3D=subject.world.get_node("MarketRunoff")
		super.check(first_moment and final_seen and not water.restored and is_zero_approx(water.flow),"proven before/after states switch back on an actual fresh run")
		reset_seen=true

func _check_practical(water:Node3D)->void:
	var weather:Node3D=subject.valley_light
	var point:Vector3=water.sorting_lamp_world_position()
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(-88,1.70,-95.0),point)
	weather._choose_practicals(camera)
	super.check(point in weather.light_points and point in weather._practical_slots,"authored lantern is selected at its physical mount")
	super.check(weather.light_pools.size()==4,"market keeps the existing four-light pool")
	var bulbs:int=0
	for lamp:OmniLight3D in weather.light_pools:
		if lamp.visible and lamp.global_position.is_equal_approx(point):
			bulbs+=1
			super.check(lamp.omni_range<5.5 and lamp.light_energy>0.65 and not lamp.shadow_enabled,"real warm wash stays under market eave without new shadows")
	super.check(bulbs==1,"only one shared light hits the drying table")
	camera.queue_free()

func _clearance()->void:
	var s:=root.world_3d.direct_space_state
	var cap:=CapsuleShape3D.new();cap.height=1.7;cap.radius=.28
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.exclude=[subject.player.get_rid()]
	for x:float in [-88.46,-87.1,-86.35,-83.65,-82.55,-79.40]:
		for z:float in [-99.24,-98.83,-98.28,-97.74,-96.78]:
			q.transform=Transform3D(Basis.IDENTITY,Vector3(x,1.03,z))
			super.check(s.intersect_shape(q,1).is_empty(),"dry approach and flush drainage can be crossed "+str(Vector2(x,z)))
	for z:float in [-94.28,-93.43,-92.58]:
		q.transform=Transform3D(Basis.IDENTITY,Vector3(-76.4,1.03,z))
		super.check(s.intersect_shape(q,1).is_empty(),"Far Shore evidence approach still opens "+str(z))
