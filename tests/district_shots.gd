extends SceneTree
var g
var shot_names:Array[String]=[]
var pending:=""
func _initialize():call_deferred("run")
func _process(_dt):
	return false
func grab(id:String):
	var img:=root.get_texture().get_image()
	if img!=null and not img.is_empty():
		img.save_png(OS.get_environment("SHOT_OUT")+"/"+id+".png")
		print("captured ",id)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	var spots:={
		"d1_village_row":Vector3(-8.0,0.3,20.0),
		"d2_temple":Vector3(11.8,0.1,49.5),
		"d3_school":Vector3(-11.0,0.1,44.0),
		"d4_pier_north":Vector3(-7.5,0.1,-14.0),
		"d5_market_wide":Vector3(2.0,1.2,0.0),
		"d6_chamber":Vector3(-7.0,-2.0,-2.0),
	}
	for id in spots:
		g.p.global_position=spots[id]
		g.p.rotation.y=randf()*6.28
		for i in 30:await process_frame
		grab(id)
	print("SHOTS DONE")
	quit(0)
