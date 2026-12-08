extends SceneTree
## Independent building envelopes, strong proof of closed collision and scoped
## input-driven assessment of the relocated survey. Attached soffits and
## arcades are deliberately part of their parent building.
const SITES:=preload("res://areas.gd")
var checks:=0
var errs:=0
var g

func _initialize()->void:run.call_deferred()

func expect(ok:bool,message:String)->void:
	checks+=1
	if not ok: errs+=1;printerr("FAIL: "+message)

func press(code:Key)->void:
	var key:=InputEventKey.new()
	key.physical_keycode=code;key.keycode=code;key.pressed=true
	root.push_input(key,true)

func aim_from(pos:Vector3,target:Vector3)->void:
	g.player.set_physics_process(false)
	g.player.position=pos
	g.player.camera.look_at(target,Vector3.UP)
	await physics_frame;await physics_frame

func walk(start:Vector3,move:Vector2,frames:int)->void:
	g.player.touch_move=Vector2.ZERO;g.player.position=start
	g.player.yaw=0.;g.player.rotation.y=0.;g.player.velocity=Vector3.ZERO
	g.player.set_physics_process(true)
	for i in 6:await physics_frame
	g.player.touch_move=move
	for i in frames: await physics_frame
	g.player.touch_move=Vector2.ZERO
	g.player.set_physics_process(false)

func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g)
	await process_frame
	g.rpg.save_path="user://parcel-audit-iso-"+str(OS.get_process_id())+".json"
	g._new(true);g.set_process(false);g.player.set_physics_process(false)
	await physics_frame;await physics_frame
	var shells:Array=g.world.independent_shells.duplicate(true)
	expect(shells.size()>=40,"all native world structural shells represented; not a table of just the fixes")
	# Additional authored independent shells outside World. These envelopes
	# include the roof trim and conservative rotated plan of the street models.
	shells.append({"id":"ferry office","wall":Rect2(-16.16,2.57,6.32,6.86),"roof":Rect2(-16.63,2.04,7.67,7.92)})
	shells.append({"id":"school records annex","wall":Rect2(94.69,-108.18,7.62,6.77),"roof":Rect2(94.16,-108.60,8.69,8.16)})
	shells.append({"id":"street net loft","wall":Rect2(-12.98,-19.7,6.33,5.02),"roof":Rect2(-13.68,-20.48,7.79,6.52)})
	shells.append({"id":"radio repair shop","wall":Rect2(5.75,-24.87,7.32,6.4),"roof":Rect2(5.63,-25.20,7.58,7.27)})
	for i in shells.size():
		var a:Dictionary=shells[i]
		for j in range(i+1,shells.size()):
			var b:Dictionary=shells[j]
			expect(not a.wall.intersects(b.wall),"distinct building walls clear: %s / %s"%[a.id,b.id])
			expect(not a.roof.intersects(b.roof),"distinct roofs and veranda eaves clear: %s / %s"%[a.id,b.id])
	var school:Rect2=shells.filter(func(o):return String(o.id).begins_with("house@(85.0, -118."))[0].wall
	var bad:=0
	var faces:PackedVector3Array=g.areas.get_node("StageCraft").mesh.get_faces()
	for v:Vector3 in faces:
		if v.y>.30 and v.y<5.9 and school.grow(-.015).has_point(Vector2(v.x,v.z)):bad+=1
	expect(bad==0,"not one wall-height point from any surveyed yard intrudes into school shell: %d"%bad)

	await walk(Vector3(-52.0,.04,-38.56),Vector2(-1.,0.),173)
	expect(g.player.position.x<-66.0 and absf(g.player.position.z+38.56)<.2,"real player walks through west-bank alley: "+str(g.player.position))
	await walk(Vector3(113.43,.04,-4.35),Vector2(0.,-1.),215)
	expect(g.player.position.z<-23.0 and absf(g.player.position.x-113.43)<.2,"real player walks through east rice parcels: "+str(g.player.position))
	var yard:Dictionary=SITES.site_data("rainlab")
	var center:Vector3=yard.position
	var trigger:=center+Vector3.UP*.65
	await aim_from(center+Vector3(1.28,.035,1.78),trigger)
	if g.has_method("_interaction_focus"):
		expect(g._interaction_focus().get("id")=="rainlab","near aimed cue points to actual relocated Rain Gauge Garden")
	press(KEY_E)
	expect(g.active_area=="rainlab" and g._alive_at("rainlab")==2,"actual E begins relocated survey and its two foes")
	# Fight both using the real signal pulse event, not a direct defeat or
	# setting a progression bit. Pause AI movement for deterministic aiming.
	for threat:Node3D in g.live.duplicate():
		if not is_instance_valid(threat) or threat.get_meta("area","")!="rainlab":continue
		threat.set_physics_process(false)
		var t:=threat.global_position+Vector3.UP*.86
		var offset:=center-threat.global_position;offset.y=0
		await aim_from(threat.global_position+offset.normalized()*2.45,t)
		for j in 6:
			if not is_instance_valid(threat) or threat.get_meta("dead",false):break
			press(KEY_F)
			g._process(.45)
			await physics_frame
	expect(g._alive_at("rainlab")==0,"aimed pulses clear both actual survey foes")
	for i in yard.stations.size():
		var s:=SITES.station_position("rainlab",i)
		var t:=s+Vector3.UP*.65
		await aim_from(s+Vector3(.08,.035,1.37),t)
		if g.has_method("_interaction_focus"):
			expect(g._interaction_focus().get("id")==("rainlab-station-%d"%i),"relocated station %d can be aimed at safely"%i)
		press(KEY_E)
	expect(g.progress.districts.get("rainlab",{}).get("done",false), "all three relocated physical readings complete the survey")
	g._write();g._title();g._continue()
	expect(g.progress.districts.get("rainlab",{}).get("done",false),"unchanged survey id preserves completion on actual Continue")
	g.queue_free();for i in 7:await process_frame
	print("BUILDING PARCEL CHECKS ",checks," FAILURES ",errs," SHELLS ",shells.size())
	quit(int(errs>0))
