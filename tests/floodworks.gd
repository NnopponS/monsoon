extends SceneTree
## Match the named environment geometry to physics, not the old world edge.
const BANK := preload("res://src/world/floodworks.gd")
const FAR_SHORE := preload("res://src/systems/field_ambush.gd")
var checks:=0
var failed:=0
var g
var state: PhysicsDirectSpaceState3D

func _initialize()->void: run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		if failed<=20:printerr("FAIL: "+label)

func clear_capsule(a:Vector2,b:Vector2,half:float,n:int,label:String)->void:
	var cap:=CapsuleShape3D.new();cap.radius=.28;cap.height=1.70
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=cap;query.exclude=[g.player.get_rid()]
	var side:=(b-a).normalized().orthogonal()*half
	for j in n:
		for d:float in ([0.] if half==0. else [-1.,0.,1.]):
			var p:=a.lerp(b,float(j)/(n-1))+side*d
			query.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,1.,p.y))
			check(state.intersect_shape(query,1).is_empty(),label+" body clearance "+str(p))

func wall(points:Array,body:StaticBody3D,note:String)->void:
	for i in range(points.size()-1):
		var a:Vector2=points[i];var b:Vector2=points[i+1]
		var n:=(b-a).normalized().orthogonal()
		for t:float in [.08,.50,.92]:
			var mid:=a.lerp(b,t)
			for y:float in [.38,.91]:
				var p:=Vector3(mid.x-n.x*.56,y,mid.y-n.y*.56)
				var q:=Vector3(mid.x+n.x*.56,y,mid.y+n.y*.56)
				var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p,q,1,[g.player.get_rid()]))
				check(hit.get("collider")==body,note+" stops motion through visible section "+str(mid))

func walk(start:Vector3,dir:Vector2,frames:int,jump:=false)->void:
	g.player.touch_move=Vector2.ZERO
	g.player.position=start
	g.player.yaw=0.
	g.player.rotation.y=0.
	g.player.velocity=Vector3.ZERO
	g.player.fast=0.
	g.player.last_dash=0.
	g.player.reduced_motion=true
	g.player.set_physics_process(true)
	for i in 6:await physics_frame
	g.player.touch_move=dir
	for i in frames:
		if (i==5 or i==50) and jump: g.player.leap()
		await physics_frame
	g.player.touch_move=Vector2.ZERO
	g.player.set_physics_process(false)

func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g)
	await process_frame
	g.rpg.save_path="user://floodworks-"+str(OS.get_process_id())+".json"
	g._new(true)
	g.set_process(false);g.player.set_physics_process(false)
	await physics_frame;await physics_frame
	state=root.world_3d.direct_space_state
	var landing:StaticBody3D=g.world.get_node("LandingBankBarriers")
	var yard:StaticBody3D=g.world.get_node("PumpYardFloodwalls")
	wall(BANK.VILLAGE_BANK,landing,"closed reed garden")
	wall(BANK.WEST_COURTYARD,landing,"durable wash terrace")
	wall(BANK.PUMP_EAST,yard,"east sluice fence")
	wall(BANK.PUMP_SOUTH,yard,"south floodwall")
	clear_capsule(Vector2(.0,22.),Vector2(.0,-11.),1.85,36,"ferry main through-lane")
	clear_capsule(Vector2(-2.05,7.38),Vector2(-8.34,7.38),.19,20,"between shops and terrace remains open")
	clear_capsule(Vector2(-8.65,7.25),Vector2(-8.85,6.02),.19,10,"ticket office approach remains open")
	clear_capsule(Vector2(2.1,-5.55),Vector2(7.2,-5.55),.42,18,"right village shed remains open")
	clear_capsule(Vector2(-80.2,66.08),Vector2(-95.0,80.0),1.06,30,"pump road enters from dry junction")
	clear_capsule(Vector2(-95.,71.),Vector2(-95.,87.5),2.0,34,"usable lateral dodge space")
	clear_capsule(Vector2(-113.8,90.0),Vector2(-113.8,86.0),.61,16,"pump gallery entrance clear")
	# Every possible spawn can reach the normal player entrance on a straight
	# attack route. Verify both physical movement and the RF aim/AI sight line.
	var anchor:=Vector2(FAR_SHORE.ANCHOR.x,FAR_SHORE.ANCHOR.z)
	var entry:=Vector2(FAR_SHORE.POINT.x,FAR_SHORE.POINT.z+1.25)
	for wave:Array in FAR_SHORE.WAVE_POINTS:
		for offset:Vector3 in wave:
			var at:=anchor+Vector2(offset.x,offset.z)
			clear_capsule(at,entry,0.,19,"active pursuit route "+str(at))
			var aim:=PhysicsRayQueryParameters3D.create(Vector3(entry.x,1.61,entry.y),Vector3(at.x,1.01,at.y),1,[g.player.get_rid()])
			check(state.intersect_ray(aim).is_empty(),"signal tool and echo sight line "+str(at))
	for p:Vector3 in BANK.PUMP_COVER+[BANK.SPOOL,BANK.SERVICE_ISLAND]:
		var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3(0,.67,2.4),p+Vector3(0,.67,-2.4),1,[g.player.get_rid()]))
		check(hit.get("collider")==yard,"manifold functions as cover "+str(p))
	var rack:=BANK.SHADE_COVER+Vector3(.14,.68,.45)
	var tap:=state.intersect_ray(PhysicsRayQueryParameters3D.create(rack-Vector3.BACK*1.6,rack+Vector3.BACK*1.6,1,[g.player.get_rid()]))
	check(tap.get("collider")==yard,"servicing crates at the edge of the arena form tangible cover")
	check(landing.get_child_count()<=14 and yard.get_child_count()<=13,"bounded number of optimized blocker shapes")
	await walk(Vector3(3.,.03,7.60),Vector2(1.,0.),90,true)
	check(g.player.position.x<6.10 and g.player.position.x>5.19,"player can approach but not hop through reed garden")
	await walk(Vector3(1.0,.03,11.7),Vector2(0.,-1.),109)
	check(g.player.position.z<1.5,"real player walks the village route unobstructed: "+str(g.player.position))
	await walk(Vector3(-90.0,.03,80.1),Vector2(1.,0.),100,true)
	check(g.player.position.x<-85.1 and g.player.position.x>-87.7,"player can approach but not sprint jump through the floodwall")
	await walk(Vector3(-95.0,.03,71.1),Vector2(0.,1.),108)
	check(g.player.position.z>81.3,"real player can traverse the intended pump combat lane: "+str(g.player.position))
	g.queue_free()
	await process_frame
	print("FLOODWORKS CHECKS ",checks," FAILURES ",failed)
	quit(int(failed>0))
