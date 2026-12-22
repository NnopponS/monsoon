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
	var nw=g.world.find_child("name_waiter",true,false)
	var exists:=nw!=null
	var hidden_in_ch1:bool=nw!=null and not nw.visible
	g.inv.stage="ch2a1"
	for i in 10: await process_frame
	var vis_in_ch2:bool=nw!=null and nw.visible
	g.set_meta("canon_C2A2_12",true)
	for i in 10: await process_frame
	var gone_after_naming:bool=nw!=null and not nw.visible
	print("NAME WAITER: exists=",exists," hidden_ch1=",hidden_in_ch1," visible_ch2=",vis_in_ch2," gone_after_naming=",gone_after_naming)
	quit(0 if (exists and hidden_in_ch1 and vis_in_ch2 and gone_after_naming) else 1)
