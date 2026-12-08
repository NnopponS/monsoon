extends SceneTree
## Geography of a real scene: collision, wet records, lighting and focus.
const LAND:=preload("res://src/world/landing_services.gd")
var g
var checks:=0
var failures:=0

func _initialize()->void: run.call_deferred()

func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func at(feet:Vector3,aim:Vector3)->void:
	g.player.global_position=feet
	var direction:Vector3=(feet+Vector3.UP*1.61).direction_to(aim)
	g.player.yaw=atan2(-direction.x,-direction.z);g.player.pitch=asin(direction.y)
	g.player.rotation.y=g.player.yaw;g.player.camera.rotation.x=g.player.pitch
	await physics_frame

func press(code:Key)->void:
	for pressed:bool in [true,false]:
		var ev:=InputEventKey.new();ev.pressed=pressed;ev.keycode=code;ev.physical_keycode=code
		root.push_input(ev,true)

func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g)
	await process_frame
	g.rpg.save_path="user://mali-stall-set-%d.json"%OS.get_process_id()
	g._new(true);g.player.set_physics_process(false)
	await physics_frame;await physics_frame
	var space:=root.world_3d.direct_space_state
	var query:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new();capsule.height=1.7;capsule.radius=.28
	query.shape=capsule;query.exclude=[g.player.get_rid()]
	for x:float in [-3.68,-3.37,-2.98,-2.67,-2.34]:
		for z:float in [8.10,7.85,7.60,7.35,7.02,6.66]:
			query.transform=Transform3D(Basis.IDENTITY,Vector3(x,1.06,z))
			ck(space.intersect_shape(query,1).is_empty(),"counter approach open "+str(Vector2(x,z)))
	var stock:Node3D=g.world.get_node_or_null("MaliWetRecords")
	ck(is_instance_valid(stock),"weathered work area is in the actual world")
	if is_instance_valid(stock):
		ck(stock.get_child_count()==3,"one existing world batch with three measured fixture anchors")
		ck(stock.get_node_or_null("HighWaterPlate")!=null,"authored tide benchmark is beside Mali's counter")
		var point:Vector3=stock.get_node("RecordsLamp").global_position
		await at(Vector3(-3.37,.034,6.59),LAND.MALI_AIM)
		g.valley_light._choose_practicals(g.player.camera)
		var hits:=0
		for lamp:OmniLight3D in g.valley_light.light_pools:
			if lamp.visible and lamp.global_position.is_equal_approx(point):
				hits+=1
				ck(lamp.omni_range<4.5 and not lamp.shadow_enabled,"warm work strip doesn't relight the village or add shadows")
		ck(hits==1 and g.valley_light.light_pools.size()==4,"real records lamp selected under existing four-light cap")
		var path:=PhysicsRayQueryParameters3D.create(Vector3(-5.45,.70,4.03),Vector3(-4.30,.70,4.03),1,[g.player.get_rid()])
		ck(space.intersect_ray(path).get("collider")==stock.get_node("StormStock"),"visible cargo cabinet has real body at the periphery")
		var plate:Vector3=stock.get_node("HighWaterPlate").global_position
		var cloth_ray:=PhysicsRayQueryParameters3D.create(Vector3(-3.80,1.61,6.65),plate,1,[g.player.get_rid(),g.merchant.get_node("ShopCounterCollision").get_rid()])
		ck(space.intersect_ray(cloth_ray).is_empty(),"player side view can see original waterline marker without foreign collider")
	await at(Vector3(-3.37,.034,6.59),LAND.MALI_AIM)
	ck(g._interaction_focus().get("id")=="mali","new prop arrangement keeps actual clerk focus")
	press(KEY_E)
	ck(g.screen=="shop","real E at the desk opens Mali, unchanged")
	ck(g.progress.market.read.is_empty(),"environment cues do not create evidence or bypass player work")
	var p:String=g.rpg.save_path
	g.queue_free()
	for i in range(7):await process_frame
	for s:String in ["",".bak",".tmp"]:
		var f:=p+s
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("MALI WORKING STALL CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))
