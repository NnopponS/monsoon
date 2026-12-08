extends SceneTree
## Two actual Godot scenes with independently generated seeds. The in-process mailbox
## is the transport boundary, not an assertion that live browser networking was exercised.

class Mailbox extends Node:
	var peer: String
	var packets: Array = []
	func self_id() -> String: return peer
	func invite_code() -> String: return "TEST42"
	func send(kind: String, message: Dictionary, target: String = "") -> void:
		packets.append([kind, message.duplicate(true), target])
	func latest(kind: String, peer_id: String = "") -> Dictionary:
		for i in range(packets.size() - 1, -1, -1):
			var packet: Array = packets[i]
			if packet[0] == kind and (peer_id.is_empty() or peer_id == packet[2]): return packet[1]
		return {}

var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(result: bool, message: String) -> void:
	checks += 1
	if not result:
		failures += 1
		printerr("FAIL: ", message)

func stash(game, marker_id: String) -> Dictionary:
	for marker: Dictionary in game.nodes:
		if marker.id == marker_id: return marker
	return {}

func seat(at: Vector3) -> Dictionary:
	return {"alive":true,"pos":at,"role":"listener","yaw":0.0,"hp":100.0}

func new_game(suffix: String, seed: int):
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.rpg.save_path = "user://salvage_lifecycle_" + suffix + "_" + str(OS.get_process_id()) + ".json"
	game._new(true)
	game.rpg.run_seed = seed
	game._build_markers()
	return game

func complete(host, mailbox: Mailbox, by: String, opened: Dictionary, actions: Array) -> void:
	var current := opened
	for verb: String in actions:
		host.coop._host_case_step(by,{"id":current.get("id"),"token":current.get("token"),"rev":current.get("rev"),"action":verb})
		current = mailbox.latest("case_state",by)

func replay_token(host, by: String, session: Dictionary) -> void:
	for step in range(3):
		host.coop._host_case_step(by,{"id":session.get("id"),"token":session.get("token"),"rev":int(session.get("rev",0))+step,"action":["cut","return","send"][step]})

func run() -> void:
	var host = new_game("host", 140049)
	var guest = new_game("guest", 98332120)
	var source := Mailbox.new()
	var sink := Mailbox.new()
	source.peer = "host"
	sink.peer = "p1"
	host.coop.add_child(source)
	guest.coop.add_child(sink)
	host.coop.net = source
	guest.coop.net = sink
	var id := "stash-2"
	var m := stash(host,id)
	var at := Vector3(m.position)+Vector3.UP
	check(guest.rpg.run_seed != host.rpg.run_seed, "fixture creates two different expedition seeds")
	var differs := false
	for i in range(12):
		var mark := "stash-"+str(i)
		differs = differs or stash(host,mark).position != stash(guest,mark).position
	check(differs, "pre-snapshot mismatched cache placements really exist")
	host.coop.poses["p1"] = seat(at)
	host.coop.poses["p2"] = seat(at)
	host.coop._broadcast_world()
	var before := source.latest("world")
	guest.coop._guest_world(before)
	for i in range(12):
		var mark := "stash-"+str(i)
		check(Vector3(stash(host,mark).position).distance_to(Vector3(stash(guest,mark).position))<.0002, "host and fresh guest agree on cache position: "+mark)
	host.coop._host_use("p1",id,"en")
	var opened := source.latest("case_state","p1")
	check(not opened.is_empty() and str(opened.get("id",""))==id and not str(opened.get("token","")).is_empty(),"guest receives an addressed session")
	host.coop._event("peer_left","p1",{"reserved":true})
	host.coop.poses["p1"] = seat(at)
	host.coop._host_use("p1",id,"en")
	var reopened := source.latest("case_state","p1")
	check(not reopened.is_empty() and reopened.get("token")!=opened.get("token"),"reconnect does not resurrect stale mechanism token")
	host.coop._host_use("p2",id,"en")
	var contender := source.latest("case_state","p2")
	check(contender.is_empty() and not source.latest("notice","p2").is_empty(),"another guest cannot acquire a case already being inspected")
	var prior: int = host.rpg.fragments
	replay_token(host,"p2",opened)
	replay_token(host,"p1",opened)
	check(host.rpg.fragments == prior and not host.progress.records.has(id),"neither seat can replay disconnected seat's token")
	complete(host,source,"p1",reopened,["cut","return","send"])
	check(host.progress.records.count(id)==1 and host.coop.poses.p1.get("awards",[]).count(id)==1,"closer grants exactly one award to the opener")
	check(host.coop.poses.p2.get("awards",[]).is_empty(),"other guest does not get opener's loot")
	replay_token(host,"p1",reopened)
	host.coop._host_use("p1",id,"en")
	check(host.rpg.fragments==prior and host.progress.records.count(id)==1 and host.coop.poses.p1.awards.count(id)==1,"completed case grants neither host reward nor duplicate award")
	host.coop._broadcast_world()
	var updated := source.latest("world")
	guest.coop._guest_world(updated)
	check(guest.progress.records.count(id)==1 and stash(guest,id).get("case").is_open,"guest receives shared recovered record and physical open state")
	check(guest.rpg.fragments>0,"the actual opener is awarded loot when receiving the world snapshot")
	var guest_xp: int = guest.rpg.xp
	var guest_fragments: int = guest.rpg.fragments
	guest.coop._guest_world(updated)
	guest.coop._guest_world(before)
	check(guest.progress.records.count(id)==1 and stash(guest,id).get("case").is_open,"older duplicate snapshot cannot close a recovered case")
	check(guest.rpg.xp==guest_xp and guest.rpg.fragments==guest_fragments,"duplicate snapshot gives no duplicate reward")
	var late = new_game("late", 470064)
	var fresh := Mailbox.new()
	fresh.peer="p3"
	late.coop.add_child(fresh)
	late.coop.net=fresh
	late.coop._guest_world(updated)
	check(late.progress.records.count(id)==1 and stash(late,id).get("case").is_open,"a fresh seat gets already-open geometry and shared record")
	check(late.rpg.fragments==0 and late.rpg.xp==0,"late arrival cannot receive opener's private loot")
	# Reloaded guest starts with the title's default role. The host checkpoint
	# must restore the actual runner controls, not just the label and tool.
	var home := Vector3(3.0,1.0,10.0)
	host.coop.poses["p3"]=seat(home)
	host.coop.poses.p3.merge({"role":"runner","yaw":0.5,"hp":64.0},true)
	late.coop.awaiting_checkpoint=true
	late.coop.reconciled=false
	late.player.velocity=Vector3(2.0,-3.0,1.0)
	host.coop._broadcast_world()
	# Web data crosses a JSON boundary. Keep this test on the same number/array types.
	var resume:Dictionary=JSON.parse_string(JSON.stringify(source.latest("world")))
	late.coop._guest_world(resume)
	check(late.selected_class=="runner" and late.equipped==late.CL.get_role("runner").gear,"reserved guest restores role and role tool")
	check(late.player.position.is_equal_approx(home) and is_equal_approx(late.player.yaw,0.5) and is_equal_approx(late.hp,64.0),"reserved guest restores location, heading, health")
	check(is_equal_approx(late.player.speed,float(late._stats().speed)) and is_equal_approx(late.player.dash_delay,float(late._stats().dash_cooldown)) and late.game_stats==late._stats(),"reserved runner restores speed, dash, and actual cached gameplay stats")
	check(late.player.velocity.is_zero_approx(),"reserved guest does not carry old local motion through the checkpoint")
	late.player.position+=Vector3.LEFT*2.
	host.coop._broadcast_world()
	late.coop._guest_world(JSON.parse_string(JSON.stringify(source.latest("world"))))
	check(late.player.position.is_equal_approx(home+Vector3.LEFT*2.),"following periodic snapshots do not reapply the checkpoint")
	host.queue_free()
	guest.queue_free()
	late.queue_free()
	await process_frame
	await process_frame
	print("COOP SALVAGE LIFECYCLE ",checks-failures,"/",checks)
	quit(1 if failures else 0)
