extends SceneTree
## Canonical water volume, carved terrain and playable water locomotion regression.
const WORLD:=preload("res://src/core/world.gd")
const PLAYER:=preload("res://src/core/player.gd")
const WATERWAYS:=preload("res://src/systems/waterways.gd")
const ROUTE:=preload("res://src/systems/field_route.gd")
var checks:=0
var failures:=0
var world:Node3D
var player:CharacterBody3D
var space:PhysicsDirectSpaceState3D

func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=30:printerr("FAIL: "+label)
func frames(n:int)->void:
	for i in n:await physics_frame
func x_for_depth(spec:Dictionary,depth:float,z:float,side:float=1.0)->float:
	var best_x:=float(spec.x);var best_err:=INF
	for i in 500:
		var dx:=float(i)/500.0*float(spec.width)*.5
		var err:=absf(world.waterways.water_depth(float(spec.x)+dx,z)-depth)
		if err<best_err:best_err=err;best_x=float(spec.x)+dx
	return best_x if side>=0.0 else float(spec.x)-absf(best_x-float(spec.x))
func place_depth(depth:float,z:float=180.0,side:float=1.0)->void:
	var spec: Dictionary = world.waterways.find_spec("west_canal")
	var x:=x_for_depth(spec,depth,z,side)
	var bed: float = world.waterways.terrain_height(x,z)
	player.position=Vector3(x,bed-WATERWAYS.CAPSULE_BOTTOM_OFFSET,z)
	player.velocity=Vector3.ZERO
func surface_pos(x:float,z:float)->Vector3:
	return Vector3(x,-1.50,z)

func validate_exit(exit:Dictionary)->bool:
	var cap:=CapsuleShape3D.new();cap.radius=.28;cap.height=1.7
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.exclude=[player.get_rid()]
	var stand:Vector3=exit.stand_position
	q.transform=Transform3D(Basis.IDENTITY,stand+Vector3.UP*(WATERWAYS.CAPSULE_CENTER_Y+.01))
	if not space.intersect_shape(q,1).is_empty():return false
	var ray:=PhysicsRayQueryParameters3D.create(stand+Vector3.UP*.2,stand+Vector3.DOWN*.1,1,[player.get_rid()])
	return not space.intersect_ray(ray).is_empty()

func run()->void:
	world=WORLD.new();root.add_child(world);world.build_world()
	player=PLAYER.new();root.add_child(player);player.active=true;player.reduced_motion=true
	await frames(3)
	space=root.world_3d.direct_space_state
	var sampler=world.waterways
	ck(WORLD.CANALS==WATERWAYS.LEGACY_CANALS,"legacy x/width projection remains available")
	ck(sampler.specs.size()==2,"two canonical canal specs")
	for spec:Dictionary in sampler.specs:
		var half:=float(spec.width)*.5
		ck(String(spec.id) in ["west_canal","east_canal"],"canonical id "+String(spec.id))
		ck(float(spec.z_min)==-200.0 and float(spec.z_max)==200.0,"canonical z range")
		ck(spec.current==Vector2(0.0,.55),"canonical current")
		var datums:=[[0.0,-2.35],[half*.1,-2.18],[half*.6,-.75],[half,-.22],[half+1.1,.10],[half+2.4,0.0]]
		for row:Array in datums:
			ck(absf(WATERWAYS.cross_section_height(spec,float(row[0]))-float(row[1]))<.0005,"datum "+String(spec.id)+" "+str(row))
		for side:float in [-1.0,1.0]:
			for frac:float in [.04,.23,.48,.82,1.08,1.36]:
				var dx:=half*frac
				var x:=float(spec.x)+side*dx
				var analytic: float = sampler.terrain_height(x,180.0)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,4,180),Vector3(x,-4,180)))
				ck(not hit.is_empty(),"collision exists under interpolated bank "+str(Vector2(x,180)))
				if not hit.is_empty():ck(absf(hit.position.y-analytic)<.025,"terrain/collision parity "+str(Vector2(x,180))+" hit "+str(hit.position.y)+" analytic "+str(analytic))
		var center_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(spec.x,4,180),Vector3(spec.x,-4,180)))
		ck(not center_hit.is_empty() and absf(center_hit.position.y+2.35)<.02,"no y=0 lid survives at canal center")
		ck(absf(sampler.water_depth(float(spec.x),180.0)-2.13)<.01,"center depth is 2.13 m")
		for seam:float in [-1.0,1.0]:
			var x:=float(spec.x)+seam*(half+2.4)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,4,180),Vector3(x,-.5,180)))
			ck(not hit.is_empty(),"outer bank seam raycast "+str(x))
	# Dive-gate arithmetic from the documented capsule/camera offsets.
	for spec:Dictionary in sampler.specs:
		var window:=WATERWAYS.dive_window(float(spec.bed_center_y),float(spec.water_y),0.0)
		var whole:=WATERWAYS.dive_window(float(spec.bed_center_y),float(spec.water_y),0.0,true)
		ck(absf(float(window.width)-.55)<.015,"camera dive-gate tolerance .55 m")
		ck(absf(float(whole.width)-.43)<.015,"fully submerged dive-gate tolerance .43 m")
	var east: Dictionary = sampler.find_spec("east_canal")
	ck(not sampler.surface_swim_clear(Vector2(east.x,99.0),Vector2(east.x,109.0)),"low east deck blocks surface swimming")
	ck(sampler.dive_passage_clear(Vector2(east.x,99.0),Vector2(east.x,109.0)),"deep centerline is a legal dive passage")
	ck(not sampler.dive_passage_clear(Vector2(east.x+4.2,99.0),Vector2(east.x+4.2,109.0)),"shallow shoulder is not a dive passage")
	# Exit metadata resolves near a ladder and authored stand positions are capsule-free.
	var near: Dictionary = sampler.nearest_exit(Vector3(-44.66,-1.4,4.0),1.45)
	ck(not near.is_empty() and String(near.get("kind",""))=="ladder","nearest_exit finds skiff ladder within radius")
	ck(sampler.nearest_exit(Vector3.ZERO,1.45).is_empty(),"nearest_exit respects radius")
	var validated:=0
	for spec:Dictionary in sampler.specs:
		for exit:Dictionary in spec.exits:
			if String(exit.kind)=="ladder" or String(exit.id).begins_with("east_deck"):
				ck(validate_exit(exit),"capsule-free exit landing "+String(exit.id))
				validated+=1
	ck(validated>=10,"multiple ladder/deck exits validated")
	# State hysteresis and wading thresholds on the real carved bed.
	place_depth(.04);await frames(8)
	ck(player.water_state==PLAYER.WaterState.DRY,"depth below .06 remains DRY")
	place_depth(.20);await frames(8)
	ck(player.water_state==PLAYER.WaterState.WADING,"depth .13+ enters WADING")
	player.velocity.y=0.0;player.leap()
	ck(player.velocity.y>4.0,"knee-shallow wading still permits a jump")
	place_depth(.50);await frames(8)
	ck(player.water_state==PLAYER.WaterState.WADING,"waist-shallow water remains WADING")
	player.velocity.y=0.0;player.leap()
	ck(player.velocity.y<1.0,"normal jump is disallowed above knee depth")
	player.last_dash=0.0;player.fast=0.0;player.sprint(Vector2(0,-1))
	ck(player.fast>0.0,"dash remains available below waist depth")
	place_depth(.85);await frames(8)
	ck(player.water_state==PLAYER.WaterState.WADING,"supported .85 m depth stays WADING")
	player.last_dash=0.0;player.fast=0.0;player.sprint(Vector2(0,-1))
	ck(player.fast==0.0,"dash disabled above waist depth")
	place_depth(1.20);await frames(10)
	ck(player.water_state==PLAYER.WaterState.SWIMMING,"depth over .98 enters SWIMMING")
	place_depth(1.05);await frames(8)
	ck(player.water_state==PLAYER.WaterState.SWIMMING,"swim/wade hysteresis holds when even the shallow foot is over .78 m")
	place_depth(.70);await frames(8)
	ck(player.water_state==PLAYER.WaterState.WADING,"supported depth below .78 returns to WADING")
	place_depth(.04);await frames(8)
	ck(player.water_state==PLAYER.WaterState.DRY,"depth below .06 leaves WADING")
	# Natural bank exit: swim from the center toward the east bank at z=180.
	player.position=surface_pos(-46.0,180.0);player.velocity=Vector3.ZERO;player.pitch=0.0;player.yaw=-PI*.5;player.rotation.y=player.yaw
	await frames(5)
	ck(player.water_state==PLAYER.WaterState.SWIMMING,"surface swimmer starts in deep west canal")
	player.touch_move=Vector2(0,-1)
	var saw_wading:=false;var saw_dry:=false
	for i in 330:
		await physics_frame
		if player.water_state==PLAYER.WaterState.WADING:saw_wading=true
		if player.water_state==PLAYER.WaterState.DRY:saw_dry=true
		if saw_dry:break
	if saw_dry:
		# The state transition occurs at the shoreline; keep the same input long
		# enough to prove that ordinary walking can continue up the outer slope.
		for extra in 40:await physics_frame
	player.touch_move=Vector2.ZERO
	ck(saw_wading and saw_dry,"natural sloped bank exits SWIMMING through WADING to DRY")
	ck(player.position.x>-41.5,"player physically climbs the east bank")
	# Current is a target velocity term in open water.
	player.position=surface_pos(-46.0,180.0);player.velocity=Vector3.ZERO;player.touch_move=Vector2.ZERO
	await frames(6)
	var z0:=player.position.z
	await frames(90)
	ck(player.position.z-z0>.45,"canal current displaces an unpowered swimmer downstream")
	# Stamina/oxygen tuning is exposed and deterministic even outside physics.
	player.position=surface_pos(-46.0,180.0);player.velocity=Vector3(1,0,0);player.water_state=PLAYER.WaterState.SWIMMING
	player.stamina=100.0;player.water_gameplay_tick(1.0)
	ck(absf(player.stamina-95.5)<.25,"moving swim drains 4.5 stamina/s")
	player.velocity=Vector3.ZERO;player.stamina=100.0;player.water_gameplay_tick(1.0)
	ck(absf(player.stamina-98.8)<.25,"treading drains 1.2 stamina/s")
	player.position=Vector3(-46,-2.10,180);player.velocity=Vector3.ZERO;player.oxygen=100.0
	player.water_gameplay_tick(1.0)
	ck(absf(player.oxygen-90.0)<.25,"submerged head drains 10 oxygen/s")
	player.oxygen=5.0;player.water_gameplay_tick(1.0)
	ck(player.oxygen==0.0 and player.drowning_damage_rate==7.0,"oxygen depletion exposes 7 hp/s drowning")
	player.position=surface_pos(-46.0,180.0);player.oxygen=50.0;player.water_gameplay_tick(1.0)
	ck(player.oxygen>=71.9,"surface oxygen recovers at 22/s")
	player.water_state=PLAYER.WaterState.DRY;player.position=Vector3(0,.03,0);player.stamina=50.0;player.water_gameplay_tick(1.0)
	ck(absf(player.stamina-68.0)<.25,"dry ground recovers 18 stamina/s")
	# Validated ladder mantle assist, using the authored water approach.
	player.position=Vector3(-44.66,-1.50,4.0);player.velocity=Vector3.ZERO
	await frames(5)
	player.water_state=PLAYER.WaterState.SWIMMING
	var began: bool = player._try_water_exit(true)
	ck(began,"ladder mantle starts from nearby water")
	await frames(32)
	ck(player.water_state==PLAYER.WaterState.DRY and player.position.distance_to(Vector3(-41.2,.088,4.0))<.28,"ladder mantle lands on boardwalk")
	# The aligned EastCrossing transparent deck has underside 0/top .058.
	var bridge:=ROUTE.EastCrossing.new();bridge.depth=104.0;root.add_child(bridge)
	await frames(3)
	var deck_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(147,2,104),Vector3(147,-1,104)))
	ck(not deck_hit.is_empty() and absf(deck_hit.position.y-.058)<.01,"EastCrossing deck collision aligned to visible top")
	var underside:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(147,-.5,104),Vector3(147,.8,104)))
	ck(not underside.is_empty() and absf(underside.position.y)<.012,"EastCrossing underside is the y=0 dive-gate datum")
	var gate_cap:=CapsuleShape3D.new();gate_cap.radius=.28;gate_cap.height=1.7
	for row:Array in [[-1.50,true,"surface capsule is physically stopped by deck"],[-2.10,false,"deep capsule physically fits below deck"]]:
		var gate_query:=PhysicsShapeQueryParameters3D.new();gate_query.shape=gate_cap;gate_query.exclude=[player.get_rid()]
		gate_query.transform=Transform3D(Basis.IDENTITY,Vector3(147,float(row[0]),104)+Vector3.UP*WATERWAYS.CAPSULE_CENTER_Y)
		ck((not space.intersect_shape(gate_query,1).is_empty())==bool(row[1]),String(row[2]))
	# Pitch-directed swimming: a downward-looking forward stroke physically descends.
	player.position=surface_pos(-46.0,180.0);player.velocity=Vector3.ZERO;player.yaw=0.0;player.rotation.y=0.0;player.pitch=-.72;player.touch_move=Vector2(0,-1);player.stamina=100.0;player.oxygen=100.0
	await frames(5)
	var dive_y0:=player.position.y
	await frames(45)
	player.touch_move=Vector2.ZERO;player.pitch=0.0
	ck(player.position.y<dive_y0-.20,"downward pitch stroke moves swimmer deeper start "+str(dive_y0)+" end "+str(player.position.y)+" state "+str(player.water_state))
	bridge.queue_free()
	world.queue_free();player.queue_free()
	await process_frame
	print("WATERWAYS CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
