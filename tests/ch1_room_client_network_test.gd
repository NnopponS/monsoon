extends SceneTree
## Start the project's own online/relay/local.mjs on loopback, then pass its ws URL after --.
const Client = preload("res://src/ch1_room_client.gd")
var passed := 0
var errors := 0
var events := {"pose":{}, "intent":{}, "state":{}, "host_starts":0, "guest_starts":0,"disconnect":"","error":""}
func _initialize() -> void:
	call_deferred("run")

func check(expect: bool, title: String) -> void:
	if expect:
		passed += 1
	else:
		errors += 1
		printerr("FAIL: ", title)

func waiting(predicate: Callable, title: String) -> bool:
	var deadline := Time.get_ticks_msec() + 3000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		await process_frame
	var ok: bool = predicate.call()
	check(ok,title)
	return ok

func run() -> void:
	var host := Client.new()
	var guest := Client.new()
	root.add_child(host)
	root.add_child(guest)
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("ws://127.0.0.1:"):
		printerr("Supply loopback local.mjs URL following --")
		quit(2)
		return
	guest.failed.connect(func(code,_msg):events.error=code)
	host.game_started.connect(func():events.host_starts+=1)
	guest.game_started.connect(func():events.guest_starts+=1)
	guest.pose_received.connect(func(id,pose):events.pose={"id":id,"x":pose.x})
	host.intent_received.connect(func(id,action,data):events.intent={"id":id,"action":action,"n":data.n})
	guest.state_received.connect(func(snapshot):events.state=snapshot)
	guest.disconnected.connect(func(reason):events.disconnect=reason)
	check(not guest.configure("ws://example.invalid/ws"),"reject insecure remote")
	check(not guest.configure("ws://localhost.example.invalid/ws"),"reject lookalike remote")
	check(not guest.create_room("Guest"),"fail closed when unconfigured")
	check(host.configure(args[0]) and guest.configure(args[0]),"configure explicit loopback")
	check(not guest.create_room(" "),"reject blank name")
	check(not guest.join_room("AB","Guest"),"reject malformed room code")
	check(guest.join_room("234567","Guest"),"request missing room")
	await waiting(func():return events.error=="not_found" and guest.status=="idle","real server rejection allows retry")
	check(host.create_room("คนที่หนึ่ง"),"create")
	if not await waiting(func():return host.status=="lobby","real host welcome"):
		quit(1)
		return
	check(host.is_host() and host.room_code.length()==6,"host identity/code")
	check(guest.join_room(host.room_code.to_lower(),"Guest"),"join by lowercase code")
	await waiting(func():return guest.status=="lobby" and host.players.size()==2,"two confirmed peers")
	check(guest.self_id!=host.self_id and guest.host_id==host.self_id and not guest.is_host(),"distinct IDs/authority")
	check(not guest.start_game(),"guest start denied")
	check(not guest.send_pose(0,0,0,0),"no pre-start pose")
	check(host.start_game(),"start request")
	await waiting(func():return host.started and guest.started,"start propagated")
	check(host.send_pose(1.25,2,3,-1.1),"send world pose")
	check(host.send_state({"phase":"market","test":7}),"send authoritative state")
	check(guest.send_intent("inspect",{"n":3}),"guest intent")
	await waiting(func():return not events.pose.is_empty() and not events.intent.is_empty() and not events.state.is_empty(),"3 real wire deliveries")
	check(events.pose=={"id":host.self_id,"x":1.25},"attributed pose")
	check(events.intent=={"id":guest.self_id,"action":"inspect","n":3.0},"attributed intent")
	check(events.state=={"phase":"market","test":7.0},"snapshot intact")
	check(not guest.send_state({"no":true}) and not host.send_intent("inspect",{}),"correct role gates")
	check(not host.send_pose(INF,0,0,0),"invalid world pose denied")
	check(events.host_starts==1 and events.guest_starts==1,"start not emitted twice")
	host.leave_room()
	await waiting(func():return guest.status=="idle" and not str(events.disconnect).is_empty(),"host left ends guest session")
	check(guest.room_code.is_empty() and guest.players.is_empty() and not guest.started,"room fully reset")
	check(guest.create_room("Retry"),"create after disconnect")
	await waiting(func():return guest.is_host(),"retry confirmed")
	guest.leave_room()
	print("CH1_ROOM_CLIENT_NETWORK: ",passed," passed, ",errors," failed")
	quit(1 if errors else 0)
