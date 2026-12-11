extends SceneTree
## Native collision/route test. No teleports after spawn or changes to the physical player.
var world
var player
var failures:=0
var checks:=0
var ticks:=0
func _initialize(): call_deferred("run")
func check(cond:bool,what:String):
	checks+=1
	if not cond:
		failures+=1
		printerr("FAIL ",what)
func mark(k:String)->Vector3:return world.get_node(k).global_position
func walk(dst:Vector3,tag:String):
	var arrived:=false
	for i in 330:
		var d:=Vector2(dst.x-player.position.x,dst.z-player.position.z)
		if d.length()<.114:arrived=true;break
		player.face(Vector3(dst.x,player.position.y,dst.z));Input.action_press("ui_up")
		ticks+=1;await physics_frame
	Input.action_release("ui_up")
	for i in 10:await physics_frame
	check(arrived and absf(player.position.y-dst.y)<.15 and player.is_on_floor(),tag+" actual "+str(player.position))
func ray_clear(a:Vector3,b:Vector3)->bool:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	var hit=world.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():print("ray hit ",hit.collider.name," ",hit.position)
	return hit.is_empty()
func shoot(cam:Camera3D,pos:Vector3,target:Vector3,path:String,fov:float):
	cam.position=pos;cam.look_at(target);cam.fov=fov;cam.current=true
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)
func run():
	world=load("res://src/khlong_tan.gd").new();root.add_child(world);world.setup()
	player=load("res://src/player.gd").new();root.add_child(player)
	player.position=world.get_spawn();player.locked=false
	await physics_frame;world.open_shutter()
	for i in 5:await physics_frame
	check(not world.find_child("Mali_Groceries",true,false),"original stall removed")
	for stall in ["Dech_Catfish","Noi_GardenProduce","ChangRat_RadioRepair","LungPiak_BoatNoodles","Somphon_Basketry","KhlongTan_Canal_Drains_and_Landing"]:
		check(world.find_child(stall,true,false)!=null,stall)
	check(not world.can_use_shop_counter(Vector3(-7.30,0,-4.35)),"exterior not counter")
	await walk(Vector3(0,0,4.5),"market shutter")
	await walk(Vector3(0,0,-2.90),"market aisle")
	await walk(Vector3(-5.5,0,-2.9),"west crossing")
	await walk(mark("mali_door"),"door")
	for id in ["mali","ledger"]:
		await walk(mark(id+"_approach"),id+" approach")
		check(world.can_use_shop_counter(player.position),id+" inside")
		check(ray_clear(player.cam.global_position,mark(id+"_sight")),id+" sight")
		check(ray_clear(mark(id+"_camera"),mark(id+"_camera_look")),id+" sheet camera")
	await walk(Vector3(-9.15,0,-2.7),"turn for staircase")
	await walk(Vector3(-9.12,0,-.85),"align with staircase")
	await walk(mark("mali_stair_base"),"stair foot")
	await walk(mark("mali_upper"),"continuous ascent")
	check(not world.can_use_shop_counter(player.position),"upper not counter")
	await walk(Vector3(-15.93,2.96,-2.38),"upper deck")
	await walk(mark("mali_upper"),"return to landing")
	await walk(mark("mali_stair_base"),"continuous descent")
	await walk(Vector3(-9.15,0,-2.7),"turn from staircase")
	await walk(mark("mali_door"),"leave shop")
	await walk(Vector3(0,0,-2.90),"return to aisle")
	await walk(Vector3(0,0,-13.1),"Lower Pier through aisle")
	var dir:=OS.get_environment("MALI_SHOTS")
	if dir!="":
		var actor=load("res://assets/models/characters/mali.glb").instantiate()
		world.get_node("mali").add_child(actor)
		actor.look_at(Vector3(mark("mali_approach").x,mark("mali").y,mark("mali_approach").z))
		var cam:=Camera3D.new();root.add_child(cam);cam.near=.05
		await shoot(cam,Vector3(-.15,1.72,-2.75),Vector3(-8.2,2.78,-2.75),dir+"/01-facade.png",62)
		await shoot(cam,Vector3(-8.84,1.56,-2.35),Vector3(-12.30,1.34,-3.36),dir+"/02-inside.png",74)
		await shoot(cam,mark("ledger_camera"),mark("ledger_camera_look"),dir+"/03-ledger.png",56)
		await shoot(cam,Vector3(-15.9,4.47,-1.24),Vector3(-9.95,3.30,-2.64),dir+"/04-upper-floor.png",73)
	print("Mali house native fixed-step: ",checks-failures,"/",checks," checks; ",ticks," walking ticks; GLB candidate (not original).")
	quit(1 if failures else 0)
