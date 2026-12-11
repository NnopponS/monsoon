extends SceneTree
var checked := 0
var failed := 0
func ck(ok:bool, label:String):
	checked += 1
	if not ok:
		failed += 1
		printerr(label)
func _initialize():
	call_deferred("run")
func run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g); current_scene=g
	await process_frame
	var arm := g.world.find_child("TonUnifiedRightHand",true,false) as Node3D
	var pull := g.world.find_child("FieldGripCenter",true,false) as Node3D
	var wrist := g.world.find_child("FieldWristCenter",true,false) as Node3D
	var instances := arm.find_children("*","MeshInstance3D",true,false)
	ck(instances.size() == 1,"The latch needs a single continuous skin mesh")
	if not instances.size(): quit(1); return
	var hand := instances[0] as MeshInstance3D
	var mesh := hand.mesh as ArrayMesh
	var open := mesh.get_blend_shape_count()
	ck(open == 1 and mesh.get_blend_shape_name(0) == &"Reach","Fingers must have their own authored opening motion, not a closed fist translated as a block")
	if open != 1: quit(1); return
	var pose := mesh.surface_get_blend_shape_arrays(0)
	var base := mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var alt := pose[0][Mesh.ARRAY_VERTEX] as PackedVector3Array
	var moved := 0; var wrist_shift:=0.0; var far := 0.0
	for i in base.size():
		var dx := base[i].distance_to(alt[i])
		far = maxf(far,dx)
		if dx > .012: moved += 1
		if base[i].z > .081: wrist_shift = maxf(wrist_shift,dx)
	ck(moved>240 and far>.030 and far<.082,"Change the finger silhouette, not just color or actor scale")
	ck(wrist_shift<.001,"Keep the cuff vertices fixed when the fingers open")
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g); g.interact(); g.act("lift")
	await process_frame
	ck(hand.get_blend_shape_value(0)>.65,"Hand approaches open")
	var last := pull.global_position
	var measured:=0
	for i in 34:
		await process_frame
		var next := pull.global_position
		if absf(next.x-last.x)>.0005:
			measured+=1
			ck(hand.get_blend_shape_value(0)<.035,"Fingers stay closed while pulling authentic latch")
			ck(wrist.global_position.distance_to(next)<.13,"The wrist stays seated around the latch")
		last=next
	ck(measured>=8,"Verified the actual travel, not just a stationary fixture")
	for i in 58: await process_frame
	ck(g.world.gate_is_passable() and not arm.get_parent().visible,"Gate opens and player hand clears back out of frame")
	print("Latch finger and cuff motion: ",checked-failed,"/",checked)
	quit(1 if failed else 0)
