extends SceneTree
const Focus:=preload("res://src/systems/interaction_focus.gd")
var g
var checks:=0
var failures:=0
func check(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;printerr("FAIL: "+label)
func _initialize()->void:run.call_deferred()
func pose(feet:Vector3,aim:Vector3)->void:
	g.player.global_position=feet
	await physics_frame
	g.player.camera.look_at(aim,Vector3.UP)
func press()->void:
	var ev:=InputEventKey.new();ev.pressed=true;ev.keycode=KEY_E;ev.physical_keycode=KEY_E
	root.push_input(ev,true)
func pad_use()->void:
	var ev:=InputEventJoypadButton.new()
	ev.button_index=JOY_BUTTON_X;ev.pressed=true;ev.device=0
	root.push_input(ev,true)
func block(at:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.collision_layer=1;root.add_child(body);body.position=at
	var c:=CollisionShape3D.new();c.shape=BoxShape3D.new();c.shape.size=Vector3(.55,1.90,.14)
	body.add_child(c)
	return body
func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://interaction-focus-%d.json"%OS.get_process_id()
	g._action("language","en")
	g._new(true);g.set_process(false);g.player.set_physics_process(false)
	await physics_frame
	check(g.interact_root.find_children("*","Label3D",true,false).is_empty(),"no generated world floating names")
	check(g.narrative_art.find_children("Plaque","Label3D",true,false).size()>0,"physical plaques and story art remain")
	var shop:Vector3=g.merchant.to_global(Vector3(.10,1.57,.72))
	await pose(Vector3(-2.8,.04,12.4),shop)
	check(g._interaction_focus().is_empty(),"normal road viewpoint far from either target")
	press();check(g.screen=="play","real E cannot open a distant shop")
	await pose(Vector3(-3.37,.04,6.74),shop)
	var prompted:Dictionary=g._interaction_focus()
	check(prompted.get("id","")=="mali" and g._focus_prompt(prompted).contains("Talk to Aunt Mali"),"looking at Mali exposes one contextual talk prompt: "+str(prompted))
	g._process(.15)
	check(str(g.ui.status.get("hint","")).contains("E  ·  Talk to Aunt Mali"),"compact HUD prompt has actual keyboard action")
	press();check(g.screen=="shop","same real E executes the focused talk action")
	g._screen("play")
	pad_use();check(g.screen=="shop" and g.pad_used,"controller X executes the same aimed interaction")
	check(g._focus_prompt(prompted).begins_with("X"),"live controller mode presents X prompt")
	g._screen("play")
	g.ui.touch_enabled=true
	check(g._focus_prompt(prompted).begins_with("Use  ·"),"touch displays the matching action by name")
	g.ui.touch_enabled=false
	await pose(Vector3(-3.37,.04,6.74),shop+Vector3(8.,0.,14.))
	check(g._interaction_focus().is_empty(),"nearby object behind camera is not actionable")
	press();check(g.screen=="play","look-away cannot trigger hidden interact")
	await pose(Vector3(2.8,.04,2.38),Vector3(3.96,1.07,1.8))
	check(g._interaction_focus().get("id","")=="camp","aim at modeled rest bench location")
	g.hp=10.;g._action("interact","")
	check(g.hp>95.,"same on-screen Use selects rest, not a neighboring item")
	# Native key dispatch in the live scene with two genuine game pickups.
	# Use an empty outdoor lane so this fixture measures targeting, not a quest gate.
	g._marker("hub","qa-left",Vector3(-76,0,-116.1),"stash",Color.WHITE,"Left")
	g._marker("hub","qa-right",Vector3(-75,0,-116.1),"stash",Color.WHITE,"Right")
	await pose(Vector3(-75.5,.04,-114.0),Vector3(-76,.37,-116.1))
	check(g._interaction_focus().get("id","")=="qa-left","two nearby props resolve to the selected left target")
	var wall:=block(Vector3(-75.79,.86,-115.02))
	await physics_frame;await physics_frame
	check(g._interaction_focus().get("id","")!="qa-left","physics blocker suppresses the aimed pickup")
	press()
	check(not g.progress.records.has("qa-left") and not g.progress.records.has("qa-right"),"real blocked use does not collect")
	wall.queue_free()
	await physics_frame;await physics_frame
	await pose(Vector3(-75.5,.04,-114.0),Vector3(-75,.37,-116.1))
	check(g._interaction_focus().get("id","")=="qa-right","looking at the adjacent right pickup selects only it")
	press()
	check(g.progress.records.has("qa-right") and not g.progress.records.has("qa-left"),"one intended adjacent pickup, no auto-collect")
	check(g._interaction_focus().get("id","")!="qa-right","collected prop has no repeat prompt")
	# Door and reading routes retain direct scoped actions while object UI obeys aim.
	var room:Dictionary=g.interiors.rooms.ticket
	var door:Vector3=room.root.to_global(Vector3(.53,1.0,float(room.d)*.5+.14))
	await pose(room.root.to_global(Vector3(0.,.05,float(room.d)*.5+.95)),door)
	var it:Dictionary=g._interaction_focus()
	check(it.get("id","")=="ticket:door" and g._focus_prompt(it).contains("Open door"),"closed office door offers its precise nearby action "+str(it))
	press();check(bool(room.door_open),"physical door action opens the same authored door")
	g._screen("cinematic")
	check(g._interaction_focus().is_empty(),"no interactions during cinematic")
	g.queue_free()
	for i in 7:await process_frame
	print("INTERACTION FOCUS CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))
