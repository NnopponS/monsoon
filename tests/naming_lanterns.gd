extends SceneTree
var g
func _initialize():call_deferred("run")
func _process(_dt):return false
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	g.spawn_naming_lanterns()
	for i in 30: await process_frame
	var grp=g.world.find_child("naming_lanterns",false,false)
	var ok_count:bool=grp!=null and grp.get_child_count()==14
	var drifted:=false
	if grp!=null:
		var first=grp.get_child(0)
		var z0:float=first.position.z
		for i in 60: await process_frame
		drifted=absf(first.position.z-z0)>0.001 or first.position.z>=52.0
	print("LANTERNS: count=",ok_count," drift=",drifted)
	quit(0 if (ok_count and drifted) else 1)
