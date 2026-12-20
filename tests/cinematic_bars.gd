extends SceneTree
## Milestone A: rapid canon advance must never strand letterbox bars over choices.
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame;await process_frame
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	# force several rapid enter/exit cycles like a player mashing through dialogue
	for cycle in 6:
		g.cinematics.enter()
		g.cinematics.exit()
		for i in 2:await process_frame
	# let every tween finish
	for i in 40:await process_frame
	ck(g.cinematics.top_bar.offset_bottom<=1.0,"top bar fully retracted after rapid cycling")
	ck(g.cinematics.bottom_bar.offset_top>=-1.0,"bottom bar fully retracted after rapid cycling")
	# resize during rest: bars stay retracted
	root.size=Vector2i(390,844);g.sync_scale()
	for i in 4:await process_frame
	ck(g.cinematics.top_bar.offset_bottom<=1.0,"bars stay retracted after rotate to portrait")
	# an active cinematic snaps bars to the new height on resize
	g.cinematics.enter()
	for i in 30:await process_frame
	root.size=Vector2i(844,390);g.sync_scale()
	for i in 4:await process_frame
	var expect:float=root.size.y*0.11
	ck(absf(g.cinematics.top_bar.offset_bottom-expect)<2.0,"active bars track the resized height")
	print("CINEMA BARS: %d checks; %d failed."%[asserts,errors.size()])
	quit(1 if errors.size()>0 else 0)
