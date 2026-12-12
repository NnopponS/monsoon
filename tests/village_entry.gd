extends SceneTree
## Physical walk test: enter the village from the market through the gate gap,
## walk the road to the shrine, no wedging. Uses real player physics.
var failed:=0
func check(c:bool,m:String):
	if not c: failed+=1;print("FAIL: "+m)
func _init():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame;await process_frame
	game.ui.clear_modal();game.ui.modal=false;game.page=""
	game.inv.stage="investigate"
	var p:CharacterBody3D=game.p
	# start inside the market at the south strip center
	p.global_position=Vector3(0,0.1,11.5)
	p.face(Vector3(0,-0.3,20))
	# walk south through the gap with real physics input simulation
	var target:=Vector3(0,-0.42,25.0)
	var stuck:=0
	var last_pos:Vector3=p.global_position
	for i in 600:
		var dir:Vector3=(target-p.global_position)
		dir.y=0
		if dir.length()<0.6: break
		dir=dir.normalized()
		p.velocity.x=dir.x*2.6
		p.velocity.z=dir.z*2.6
		if p.is_on_floor(): p.velocity.y=maxf(p.velocity.y,-0.5)
		p.move_and_slide()
		if i%30==0:
			if p.global_position.distance_to(last_pos)<0.25: stuck+=1
			last_pos=p.global_position
		await physics_frame
	var dist:float=Vector2(p.global_position.x-target.x,p.global_position.z-target.z).length()
	check(dist<1.2,"reached mid-village road, still %.2fm away at %s (stuck %d)"%[dist,str(p.global_position),stuck])
	# continue to the shrine
	target=Vector3(0,-0.42,36.6)
	for i in 900:
		var dir:Vector3=(target-p.global_position)
		dir.y=0
		if dir.length()<0.6: break
		dir=dir.normalized()
		p.velocity.x=dir.x*2.6
		p.velocity.z=dir.z*2.6
		p.move_and_slide()
		await physics_frame
	dist=Vector2(p.global_position.x-target.x,p.global_position.z-target.z).length()
	check(dist<1.2,"reached shrine, still %.2fm away at %s"%[dist,str(p.global_position)])
	if failed==0: print("VILLAGE ENTRY: all checks passed")
	else: print("VILLAGE ENTRY: %d FAILED"%failed)
	quit()
