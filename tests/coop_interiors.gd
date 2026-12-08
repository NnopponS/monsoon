extends SceneTree
## Rule-level test with real interior meshes, hinges, tween and door collider.
## Captures outgoing messages only; browser transport is exercised separately.
const Interiors=preload("res://src/world/district_interiors.gd")
const Coop=preload("res://src/systems/coop_game.gd")
class Mailbox extends Node:
	var sent:Array=[]
	func send(kind:String,payload:Dictionary,dst:String)->void:sent.append([kind,payload,dst])
class Site extends Node:
	var interiors
	var progress:Dictionary={}
	var saves:=0
	func _write()->void:saves+=1
var checks:=0
var failures:=0
func check(yes:bool,label:String)->void:
	checks+=1
	if not yes:
		failures+=1
		printerr("FAIL: ",label)
func _initialize()->void:run.call_deferred()
func run()->void:
	var game:=Site.new();root.add_child(game)
	game.interiors=Interiors.new();game.add_child(game.interiors);game.interiors.build()
	var other:=Interiors.new();root.add_child(other);other.build()
	var c:=Coop.new();c.g=game
	var sink:=Mailbox.new();c.net=sink;root.add_child(sink)
	c.poses["p1"]={"alive":true,"pos":Vector3.ZERO}
	c._host_use("p1","ticket:door","th")
	check(sink.sent.is_empty() and not game.interiors.rooms.ticket.door_open,"far guest did not open door")
	for id:String in ["ticket","annex"]:
		var evidence:String="ticket:ledger" if id=="ticket" else "annex:drawer"
		var r:Dictionary=game.interiors.rooms[id]
		var gr:Dictionary=other.rooms[id]
		c.poses.p1.pos=r.root.to_global(Vector3(0,.02,float(r.d)*.5+1.17))
		c.poses.p1.alive=false;c._host_use("p1",id+":door")
		check(not r.door_open,id+" downed seat cannot open door")
		c.poses.p1.alive=true;c._host_use("p1",id+":door","th")
		check(r.door_open and sink.sent[-1][2]=="p1" and sink.sent[-1][1].label=="เปิดประตู",id+" living guest opens remotely with correct recipient+locale")
		other.apply_party_snapshot(game.interiors.party_snapshot())
		other.apply_party_snapshot(game.interiors.party_snapshot())
		for n in 25:await physics_frame
		check(gr.door_open and gr.stop.disabled and gr.door.rotation.y>1.5,id+" snapshot opens guest's animated physical doorway")
		for kind:String in [id+":lamp",evidence]:
			var p:Dictionary=game.interiors.props[kind]
			c.poses.p1.pos=r.root.to_global(Vector3(p.at.x,.02,p.at.z))
			c._host_use("p1",kind,"en")
		var state:Dictionary=game.interiors.party_snapshot()
		other.apply_party_snapshot(state)
		check(not gr.lamp_on and not gr.bulb.visible,id+" remote light switched")
		check(game.progress.indoor_evidence.has(evidence) and other.collected.has(evidence),id+" host checkpoint and remote evidence match")
		var saves:int=game.saves
		c._host_use("p1",evidence,"en")
		check(game.saves==saves,id+" repeated evidence does not grant checkpoint again")
		var late:=Interiors.new();root.add_child(late);late.build()
		late.apply_party_snapshot(state)
		check(late.party_snapshot()==state,id+" fresh late join restores all props and clues")
		late.apply_party_snapshot({id:["bad",false],"evidence":22})
		check(late.party_snapshot()==state,id+" wrong snapshot types ignored")
		late.queue_free()
		c.poses.p1.pos=r.root.to_global(Vector3(0,.02,float(r.d)*.5+1.17))
		c._host_use("p1",id+":door");other.apply_party_snapshot(game.interiors.party_snapshot())
		for n in 25:await physics_frame
		check(not gr.door_open and not gr.stop.disabled and absf(gr.door.rotation.y)<.02,id+" closing restores collision after swing")
	c.free();game.queue_free();other.queue_free();sink.queue_free()
	await process_frame;await process_frame
	print("COOP INTERIORS ",checks-failures,"/",checks)
	quit(1 if failures else 0)
