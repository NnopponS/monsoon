extends SceneTree
var checks:=0
var fails:=0
func ck(ok:bool,reason:String):
	checks+=1
	if not ok:fails+=1;printerr(reason)
func _initialize():call_deferred("run")
func run():
	var world:=load("res://src/khlong_tan.gd").new() as Node3D
	root.add_child(world);world.setup()
	var grip:=world.find_child("market_latch_view",true,false) as Marker3D
	var bolt:=world.find_child("FieldSlidingBolt",true,false) as Node3D
	var frame:=world.find_child("OperatingMarketShutter",true,false) as Node3D
	var hand:=world.find_child("FieldRightHand",true,false) as Node3D
	ck(is_instance_valid(grip) and grip.global_position.distance_to(Vector3(1.25,1.01,10.43))<.12,"the first-person aim must be anchored to visible latch geometry")
	ck(is_instance_valid(bolt),"gate has a moving bolt, not a prompt attached to plain slats")
	ck(is_instance_valid(hand) and not hand.visible,"grip animation rig exists and doesn't idle visible")
	if not grip or not bolt or not hand:
		print("Market hardware and timing ",checks-fails,"/",checks);quit(1);return
	var pos:=bolt.position.x
	var b=world.get("_shutter_collision") as StaticBody3D
	ck(b.collision_layer==1,"shutter initially blocks the real capsule route")
	world.open_shutter()
	for i in 11:await process_frame
	ck(hand.visible and absf(frame.scale.y-1.0)<.001 and b.collision_layer==1,"hand reaches before the grille moves")
	for i in 19:await process_frame
	ck(bolt.position.x<pos-.116,"finger contact slides the actual bolt")
	ck(b.collision_layer==1,"latch release does not allow clipping through still-low shutter")
	for i in 50:await process_frame
	ck(not hand.visible and frame.scale.y<.10 and b.collision_layer==0,"hand clears, grille is visibly raised and actual gap is traversable")
	world.open_shutter()
	for i in 4:await process_frame
	ck(frame.scale.y<.10 and b.collision_layer==0,"opening is one-shot")
	print("Market hardware and timing ",checks-fails,"/",checks)
	quit(1 if fails else 0)
