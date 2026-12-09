extends SceneTree
const Guide:=preload("res://src/systems/field_route.gd")
const CONTROLS:=preload("res://src/systems/controls.gd")
var g
var n:=0
var failures:=0

func want(ok:bool,label:String)->void:
	n+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
func key(code:Key)->void:
	var a:=InputEventKey.new()
	a.physical_keycode=code;a.keycode=code;a.pressed=true
	root.push_input(a,true)
func hold(code:Key,down:bool)->void:
	var a:=InputEventKey.new()
	a.physical_keycode=code;a.keycode=code;a.pressed=down
	Input.parse_input_event(a)
	Input.flush_buffered_events()
func pad_up()->void:
	var a:=InputEventJoypadButton.new()
	a.pressed=true;a.button_index=JOY_BUTTON_DPAD_UP
	root.push_input(a,true)
func check_path(path:Array,source:Vector2,goal:String)->void:
	want(path.size()>1,goal+" route found")
	var prev:=source
	for p:Vector2 in path:
		want(g.route_card.walkable(prev,p),goal+" passable leg "+str(p))
		prev=p
func _initialize()->void:run.call_deferred()
func run()->void:
	# Rebinding tests can leave a user-specific InputMap behind; include the
	# default keyboard bindings so this physical traversal test is deterministic.
	CONTROLS.ensure_actions()
	for action: String in CONTROLS.ACTIONS:
		var has_key:=false
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey: has_key=true
		if not has_key:
			for ev: InputEvent in CONTROLS.default_events(action):
				if ev is InputEventKey: InputMap.action_add_event(action,ev)
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://guide-qa-%d.json"%OS.get_process_id()
	g._new(true)
	g.set_process(false);g.player.set_physics_process(false)
	await physics_frame
	# Guidance defaults ON for fresh expeditions (mission requirement: new
	# players get route guidance without finding a hidden toggle).
	want(g.route_card.enabled,"new runs start with guide on (mission default)")
	key(KEY_G)
	want(not g.route_card.enabled,"G toggles guidance off")
	key(KEY_G)
	want(g.route_card.enabled and g.ui.status.route_guidance.available,"G re-enables unlocked default main route")
	var a:Dictionary=g.ui.status.route_guidance
	want(a.target==g.loc("market") and a.distance>0 and a.path.size()>2,"main objective short route and next-leg distance")
	check_path(a.path.slice(1),Vector2(g.player.position.x,g.player.position.z),"market")
	want(not g.route_card.walkable(Vector2(-38,12),Vector2(-62,12)),"canal cannot be crossed by steering straight through water")
	var west:Array=g.route_card.path(Vector2(-38.,12.),Vector2(-62.,12.))
	check_path(west,Vector2(-38.,12.),"bridge recovery")
	var moves:bool=false
	for p:Vector2 in west:
		if absf(p.y-12.)>12.:moves=true
	want(moves,"wrong side of canal routes to actual surveyed crossing")
	want(not g.route_card.walkable(Vector2(3.,7.6),Vector2(11.,7.6)),"live reed garden wall blocks a straight guide")
	want(g.route_card.path(Vector2(3.,7.6),Vector2(11.,7.6)).is_empty(),"never routes into closed enclosure")
	check_path(g.route_card.path(Vector2(3.,7.6),Vector2(20.6,15.7)),Vector2(3.,7.6),"reed garden recovery")
	g._screen("cinematic")
	want(not g.route_trail.visible and not g.ui.visible,"cinematic suppresses all field guidance")
	g._screen("coop")
	want(not g.route_trail.visible and not g.ui.field.visible,"lobby/non-playing observer never receives a trail")
	g._screen("play")
	g._status()
	want(g.route_trail.visible and g.ui.field.visible,"local play resumes enabled guide")
	g._action("map","")
	g._action("guide_pin","battery")
	var s:Dictionary=g.ui.status.route_guidance
	want(s.pin=="battery" and s.available and s.target.contains("Battery" if g.lang=="en" else "แบตเตอรี่"),"map tracks a side survey")
	check_path(s.path.slice(1),Vector2(g.player.position.x,g.player.position.z),"battery side quest")
	var cached:Dictionary=g.route_card.choice()
	g._action("guide_pin","bad-target")
	want(cached==g.route_card.choice(),"map rejects unsupported pin")
	g._action("resume","")
	g.player.position=Vector3(-42,0,15)
	g.player.reduced_motion=true
	await physics_frame
	g._status()
	want(g.ui.status.route_guidance.available and g.ui.status.route_guidance.reduced,"replans after wrong turn with reduced motion")
	g._write();g._title();g._continue()
	await physics_frame;g._status()
	want(g.route_card.target_id=="battery" and g.route_card.enabled,"Continue restores tracked side objective and setting")
	pad_up()
	want(not g.route_card.enabled and not g.route_trail.visible,"D-pad up hides guidance and in-world trail")
	var legs:Dictionary={}
	for row:Dictionary in g._route_targets():
		if row.id.is_empty():continue
		var p:Vector3=row.position
		var path:Array=g.route_card.path(Vector2(0,12),Vector2(p.x,p.z))
		legs[row.id]=path.size()
	print("DESTINATION REACH ",legs)
	for zone:String in legs:want(int(legs[zone])>0,"validated path to "+zone)
	want(g.route_card.walkable(Vector2(137,-122),Vector2(157,-122)),"north-east deck is physically open end-to-end")
	want(not g.route_card.walkable(Vector2(139,115),Vector2(155,115)),"cannot cross east canal away from the new deck")
	want(g.route_card.walkable(Vector2(137,104),Vector2(157,104)),"east deck is physically open end-to-end")
	g.player.position=Vector3(138,0.16,104)
	g.player.yaw=-PI*.5;g.player.rotation.y=-PI*.5
	await physics_frame
	g.player.set_physics_process(true)
	for action: String in CONTROLS.ACTIONS:
		InputMap.action_erase_events(action)
		for ev: InputEvent in CONTROLS.default_events(action): InputMap.action_add_event(action,ev)
	hold(KEY_W,true)
	for i in 230:await physics_frame
	hold(KEY_W,false)
	print("BRIDGE END ",g.player.position)
	want(g.player.position.x>155. and absf(g.player.position.z-104.)<.5,"actual player movement crosses full deck from west approach")
	var baseline:Dictionary=g.route_card.choice()
	g.route_card.load_choice({"target":[true]})
	# Malformed targets still sanitize empty, but a missing enabled key defaults
	# ON now: guidance is the safe failure mode and the mission default for all
	# players who never made an explicit choice.
	want(g.route_card.target_id=="" and g.route_card.enabled,"malformed checkpoint targets sanitize, missing preference defaults on")
	g.route_card.load_choice(baseline)
	g.queue_free()
	for i in 7:await process_frame
	print("ROUTE GUIDE CHECKS ",n," FAILURES ",failures)
	quit(1 if failures else 0)
