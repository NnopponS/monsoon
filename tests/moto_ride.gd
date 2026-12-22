extends SceneTree
# motorbike: each road destination completes, controls locked mid-ride,
# arrival at the spot, the parked bike follows the party.
var asserts:=0
var errors:Array=[]
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
var game=null
func _initialize():call_deferred("run")
func _process(_dt):return false
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	for f in ["user://khlong_tan_options.cfg","user://monsoon_save.json"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	game.act("begin")
	await preload("res://tests/support/ch1_enter_market.gd").proceed(game)
	ck(game.marks.has("motorbike"),"bike parked on the lane")
	var spots:={"market":Vector3(0.8,-0.06,8.0),"shrine":Vector3(0.3,-0.42,36.5),"school":Vector3(11.0,-0.42,48.0),"north_end":Vector3(0.5,-0.06,14.0)}
	for dest in spots:
		game.p.global_position=Vector3(0.0,-0.06,20.0)
		game.p.velocity=Vector3.ZERO
		for i in 4: await process_frame
		game.moto_travel(dest)
		for i in 4: await process_frame
		ck(game.moto_riding,"ride started to "+dest)
		ck(game.p.locked,"controls locked mid-ride "+dest)
		var guard:=0
		while game.moto_riding and guard<3000:
			await process_frame
			guard+=1
		ck(not game.moto_riding,"ride completed "+dest)
		ck(game.p.global_position.distance_to(spots[dest])<1.2,"arrived "+dest+" (got %s)"%str(game.p.global_position))
		ck(not game.p.locked,"controls released "+dest)
	print("MOTO RIDE: ",asserts,"/",asserts+errors.size()," passed. ",errors)
	quit(1 if errors.size()>0 else 0)
