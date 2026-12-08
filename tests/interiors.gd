extends SceneTree
## Integrates the actual world, site geometry and playable CharacterBody. The
## test never removes the door collider and drives the normal movement axes.
const W=preload("res://src/core/world.gd")
const S=preload("res://src/core/areas.gd")
const P=preload("res://src/core/player.gd")
const IN=preload("res://src/world/district_interiors.gd")
var t:=0
var f:=0
func _initialize() -> void:
	run.call_deferred()
func expect(yes:bool,message:String) -> void:
	t+=1
	if not yes:
		f+=1
		printerr("FAIL: ",message)
func ticks(n:int) -> void:
	for i in n:await physics_frame
func use_key() -> void:
	var down:=InputEventKey.new();down.physical_keycode=KEY_E;down.pressed=true;Input.parse_input_event(down)
	var up:=InputEventKey.new();up.physical_keycode=KEY_E;up.pressed=false;Input.parse_input_event(up)
	await process_frame
func aim_to(player:Node3D,target:Vector3)->void:
	var dir:Vector3=(player.position+Vector3.UP*1.61).direction_to(target)
	player.yaw=atan2(-dir.x,-dir.z);player.pitch=asin(dir.y)
	player.rotation.y=player.yaw;player.camera.rotation.x=player.pitch
# Follow the authored court approach and stop at each physical action. Only
# the initial placement is staged; subsequent movement is the stock player,
# including the return trip and drawer interaction from the actual aisle.
func walk_to(player,point:Vector2) -> bool:
	player.yaw=0.0;player.pitch=0.0
	for tick in 190:
		var here:=Vector2(player.position.x,player.position.z)
		if here.distance_to(point)<.13:
			player.touch_move=Vector2.ZERO
			return true
		player.touch_move=here.direction_to(point)
		await physics_frame
	player.touch_move=Vector2.ZERO
	return false

func verify_school_walk(game) -> void:
	var halls=game.interiors
	var frame:Node3D=halls.rooms.annex.root
	var porch:Vector3=frame.to_global(Vector3(0,0,float(halls.rooms.annex.d)*.5+1.2))
	var found:Dictionary={}
	for row:Dictionary in game._route_targets():
		if row.id=="interior-annex":found=row
	expect(not found.is_empty(),"annex is an actual selectable route, not just a chart icon")
	if found.is_empty():return
	expect(Vector3(found.position).distance_to(porch)<.025 and halls.room_at(found.position)=="","pin ends on the outside porch, never inside a closed annex")
	var ferry_pin:Dictionary={}
	for row:Dictionary in game._route_targets():
		if row.id=="interior-ticket":ferry_pin=row
	expect(not ferry_pin.is_empty() and halls.hint_at(ferry_pin.position,"en","ticket:door").get("id","")=="ticket:door","rotated ferry pin also lands on its working outer handle")
	var street:=Vector2(85,-95)
	var path:Array=[street,Vector2(95.5,-95),Vector2(98.5,-98),Vector2(porch.x,porch.z)]
	for i in range(1,path.size()):
		var linked:=false
		for road:Array in game.world.roads:
			if Vector2(road[0]).distance_to(path[i-1])<.025 and Vector2(road[1]).distance_to(path[i])<.025:linked=true
		expect(linked,"visible school walkway leg %s is shared by atlas and world"%[i])
	var player=game.player
	player.global_position=Vector3(street.x,.03,street.y);player.velocity=Vector3.ZERO
	await ticks(4)
	game._action("map","");game._action("guide_pin","interior-annex")
	var guide:Dictionary=game.ui.status.route_guidance
	expect(guide.get("pin","")=="interior-annex" and guide.get("available",false),"atlas Track gives walkable guidance to annex entrance")
	game._action("resume","")
	for i in range(1,path.size()):
		expect(await walk_to(player,path[i]),"normal walking from school court to porch, leg %d"%i)
	var handle:=frame.to_global(Vector3(.53,1.,float(halls.rooms.annex.d)*.5+.14))
	aim_to(player,handle);await ticks(12)
	expect(game._interaction_focus().get("id","")=="annex:door","player can aim at real handle at exact guide destination")
	await use_key();await ticks(25)
	expect(halls.rooms.annex.door_open and not halls.collected.has("annex:drawer"),"opening is not a shortcut to evidence")
	for local:Vector3 in [Vector3(0,0,1.20),Vector3(1.32,0,.78)]:
		var point:=frame.to_global(local)
		expect(await walk_to(player,Vector2(point.x,point.z)),"character walks past school jamb and to the map cabinet")
	expect(halls.room_at(player.global_position)=="annex","actual capsule inside archive")
	aim_to(player,frame.to_global(Vector3(1.70,.71,-.10)));await ticks(12)
	expect(game._interaction_focus().get("id","")=="annex:drawer","aimed E targets the cabinet, not the lamp")
	await use_key();await ticks(35)
	expect(game.progress.get("indoor_evidence",[]).has("annex:drawer") and halls.rooms.annex.drawer.position.z>.12,"actual E opens drawer and files Fon’s map")
	var still_trackable:=false
	for row:Dictionary in game._route_targets():
		if row.id=="interior-annex":still_trackable=true
	expect(not still_trackable and not bool(game.progress.school.get("solved",false)),"filed archive is no longer Track; optional map does not solve school story")
	var exit_aisle:=frame.to_global(Vector3(0,0,1.20))
	expect(await walk_to(player,Vector2(exit_aisle.x,exit_aisle.z)),"step back to the real exit aisle")
	for i in range(path.size()-1,-1,-1):
		expect(await walk_to(player,path[i]),"retrace school walk to courtyard, leg %d"%i)
	expect(halls.room_at(player.global_position)=="","no warp or separate interior scene needed to leave")

func verify_main() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.rpg.save_path="user://interior-e2e-%d.json"%OS.get_process_id()
	game._new(true)
	await ticks(8)
	expect(game.screen=="play" and is_instance_valid(game.interiors),"main scene instantiates interiors on the actual playable map")
	var room:Dictionary=game.interiors.rooms.ticket
	var frame:Node3D=room.root
	var depth:float=float(room.d)*.5
	game.player.global_position=frame.to_global(Vector3(0,.03,depth+1.17))
	game.player.velocity=Vector3.ZERO
	aim_to(game.player,frame.to_global(Vector3(.53,1.0,depth+.14)))
	await ticks(16)
	expect(String(game.ui.prompt_text.text).contains("เปิดประตู"),"main scene shows contextual room action before opening")
	await use_key()
	await ticks(22)
	expect(bool(room.door_open) and game.screen=="play","actual E opens atlas-discoverable hinged door without a modal")
	game.player.global_position=frame.to_global(Vector3(-.72,.035,.30))
	game.player.velocity=Vector3.ZERO
	aim_to(game.player,frame.to_global(Vector3(-1.52,.93,-.27)))
	await ticks(10)
	expect(game._rain_zone(game.player.global_position)=="rain_eave" and game._step_surface(game.player.global_position)=="wood","interior provides eave rain ambience and wooden footstep")
	await use_key()
	await ticks(25)
	expect(game.progress.get("indoor_evidence",[]).has("ticket:ledger"),"main interaction records physical ferry ledger")
	expect(game.ui.toast_label.text.contains("๒๑.๑๘") and game.screen=="play","Thai clue renders as short readable in-world result, no modal")
	game._title();game._continue()
	expect(game.progress.get("indoor_evidence",[]).has("ticket:ledger") and room.ledger.rotation.z>1.5,"normal title and continue preserve evidence and the opened ledger")
	game._new(true)
	expect(not game.progress.has("indoor_evidence") and game.interiors.collected.is_empty(),"normal fresh expedition clears prior evidence")
	await verify_school_walk(game)
	var save_path:String=game.rpg.save_path
	for channel in game.sound.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
			channel.stream=null
	game.queue_free()
	await process_frame;await process_frame
	if FileAccess.file_exists(save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
func run() -> void:
	var container:=Node3D.new();root.add_child(container)
	var world:=W.new();container.add_child(world);world.build_world()
	var sites:=S.new();container.add_child(sites);sites.build_sites(23917)
	var halls:=IN.new();container.add_child(halls);halls.build()
	var player:=P.new();container.add_child(player)
	player.active=true
	await ticks(6)
	expect(halls.rooms.size()==2 and halls.props.size()==6,"exactly two distinct authored locations and six usable fixtures")
	expect(halls.map_entries("en").size()==2 and halls.map_entries("th")[1].title.contains("โรงเรียน"),"both language atlas entries")
	for id:String in IN.ROOM_DATA:
		var room:Dictionary=halls.rooms[id]
		var frame:Node3D=room.root
		var depth:float=float(room.d)*.5
		var center:=frame.to_global(Vector3(0,0,0))
		var approach:=frame.to_global(Vector3(0,.025,depth+1.22))
		player.global_position=approach;player.yaw=frame.rotation.y
		player.velocity=Vector3.ZERO
		await ticks(8)
		expect(halls.room_at(player.global_position)=="",id+": continuous exterior before entering")
		expect(halls.hint_at(player.global_position,"en").get("title","")=="Open door",id+": no guesswork at entry")
		player.touch_move=Vector2(0,-.60)
		await ticks(52)
		player.touch_move=Vector2.ZERO
		await ticks(6)
		var local:Vector3=frame.to_local(player.global_position)
		expect(local.z>depth+.15 and local.z<depth+.64,id+": solid closed door reached without outside path collision ("+str(local)+")")
		var use:=halls.use_at(player.global_position,"th")
		expect(use.get("id","")==id+":door" and use.get("message","")=="เปิดประตู",id+": interaction opens visible hinged door")
		await ticks(27)
		expect(bool(room.door_open) and room.door.rotation.y>1.5 and room.stop.disabled,id+": open door ray gap with correct animated angle")
		player.touch_move=Vector2(0,-.60)
		await ticks(53)
		player.touch_move=Vector2.ZERO
		await ticks(10)
		local=frame.to_local(player.global_position)
		expect(halls.room_at(player.global_position)==id and local.z<depth-1.1 and absf(local.y)<.10,id+": actual avatar crossed threshold on same map ("+str(local)+")")
		var physics:=player.get_world_3d().direct_space_state
		# Mid-height rays from the center hit side/back walls and do not hit a solid
		# cube inside; furniture itself is also collidable close to table legs.
		for v:Vector3 in [Vector3(-float(room.w)*.5-.25,2.38,0),Vector3(0,2.38,-depth-.23)]:
			var ray:=PhysicsRayQueryParameters3D.create(center+Vector3.UP*2.38,frame.to_global(v),1,[player.get_rid()])
			var hit:=physics.intersect_ray(ray)
			expect(not hit.is_empty() and hit.get("collider")==room.body,id+": interior shell has dedicated side/back collision")
		var at:=frame.to_global(Vector3(1.35,0,depth-.31))
		var lights:=halls.use_at(at,"en")
		expect(lights.get("id","")==id+":lamp" and not room.bulb.visible and room.cold.visible,id+": feasible wall switch turns actual lamp off")
		expect(halls.use_at(at,"th").get("message","")=="เปิดโคมไฟ" and room.bulb.visible,id+": Thai switch restores actual light")
		var clue:="ticket:ledger" if id=="ticket" else "annex:drawer"
		var clue_pos:Vector3=halls.props[clue].at
		var result:=halls.use_at(frame.to_global(clue_pos),"en")
		expect(result.get("evidence","")==clue and result.get("message","").length()>35,id+": original story-world evidence discovered")
		await ticks(35)
		if id=="ticket":expect(room.ledger.rotation.z>1.5,"ticket ledger opens as a physical prop")
		else:expect(room.drawer.position.z>.12,"school map drawer physically slides toward player")
		expect(halls.use_at(frame.to_global(clue_pos),"th").get("evidence","x")=="",id+": reading has no repeat reward")
		expect(halls.hint_at(frame.to_global(Vector3(float(room.w)*.5+.30,0,0)),"en").is_empty(),id+": cannot reach an object through the wall")
		expect(halls.use_at(frame.to_global(Vector3(0,0,depth+.25)),"en").get("message","")=="Step clear of the door.",id+": closing guards the nearby player")
		# Move back the same way (no teleport from inside to outside).
		player.touch_move=Vector2(0,.60)
		await ticks(80)
		player.touch_move=Vector2.ZERO
		await ticks(10)
		local=frame.to_local(player.global_position)
		expect(halls.room_at(player.global_position)=="" and local.z>depth+.46,id+": avatar can exit along the same walkable path")
		use=halls.use_at(frame.to_global(Vector3(0,0,depth+1.05)),"en")
		expect(use.get("message","")=="Close door",id+": safe exterior closes the door")
		await ticks(28)
		expect(not bool(room.door_open) and not room.stop.disabled and absf(room.door.rotation.y)<.01,id+": closed valve restores original collider")
	var restored:=IN.new();container.add_child(restored);restored.build()
	restored.restore_evidence(["ticket:ledger","annex:drawer","malformed"])
	expect(restored.collected.size()==2 and restored.rooms.ticket.ledger.rotation.z>1.5 and restored.rooms.annex.drawer.position.z>.12,"save evidence restores only recognized object visuals")
	restored.restore_evidence([])
	expect(restored.collected.is_empty() and restored.rooms.ticket.ledger.rotation.z==0.0 and restored.rooms.annex.drawer.position.z<0.,"fresh expedition does not inherit previously read evidence")
	container.queue_free()
	await process_frame;await process_frame
	await verify_main()
	print("INTERIOR CHECKS ",t," FAILURES ",f)
	quit(1 if f else 0)
