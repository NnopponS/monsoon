extends SceneTree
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
	await physics_frame;await physics_frame
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	var vp:Viewport=g.get_viewport()
	var base:float=vp.scaling_3d_scale
	ck(absf(base-[0.62,0.80,1.0][g.quality_step])<0.001,"viewport scale matches boot preset")
	# cycle through all three presets via the settings action (sheet must be open,
	# exactly like the player: act() rejects input for a page that is not showing)
	g.sheet("settings")
	await process_frame
	var seen:Array[float]=[]
	for step in 3:
		g.act("quality")
		await process_frame
		seen.append(vp.scaling_3d_scale)
	ck(seen[0]!=seen[1] and seen[1]!=seen[2] and seen[0]!=seen[2],"each preset changes the render scale")
	ck(g.quality_step==int(g.get_meta("quality")),"world meta tracks the preset")
	# persistence roundtrip
	g.save_options()
	var cfg:=ConfigFile.new()
	ck(cfg.load("user://khlong_tan_options.cfg")==OK,"options file written")
	ck(int(cfg.get_value("player","quality",-1))==g.quality_step,"quality persisted to options")
	# settings sheet exposes the row in both languages
	g.sheet("settings")
	await process_frame
	var found:=false
	for b in g.ui.buttons.get_children():
		if str(b.get_meta("choice",""))=="quality":found=true
	ck(found,"settings sheet has a quality row")
	print("QUALITY: %d checks; %d failed."%[asserts,errors.size()])
	quit(1 if errors.size()>0 else 0)
