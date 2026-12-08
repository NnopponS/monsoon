extends SceneTree
## Inspect the built village's physics and the same graph exposed to the atlas.
const WORLD = preload("res://src/core/world.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	check_routes.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20: printerr("FAIL: route ",label)

func clear_floor(space: PhysicsDirectSpaceState3D, world: Node3D, at: Vector2) -> bool:
	var p := Vector3(at.x,0.0,at.y)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*8.,p+Vector3.DOWN*3.2))
	if hit.is_empty(): return false
	var terrain: float = world.waterways.terrain_height(at.x,at.y)
	if absf(hit.position.y-terrain)<.025: return true
	# Across carved water the supporting road surface is the thin timber deck,
	# not the old continuous y=0 lid.
	var sample: Dictionary = world.waterways.sample_water(Vector3(at.x,0.0,at.y))
	return (bool(sample.in_volume) or float(sample.overhead_y)<1.0) and absf(hit.position.y-0.065)<.012

func check_routes() -> void:
	var world := WORLD.new()
	root.add_child(world)
	world.build_world()
	await physics_frame
	await physics_frame
	var share := {Vector2.ZERO:true}
	for n in world.roads.size():
		for r in world.roads:
			if share.has(r[0]) or share.has(r[1]):
				share[r[0]]=true
				share[r[1]]=true
	var space := root.world_3d.direct_space_state
	for spot:Vector2 in WORLD.ZONES:
		verify(share.has(spot),"landmark is reachable from shelter on atlas: "+str(spot))
		verify(clear_floor(space,world,spot),"landmark has clear floor: "+str(spot))
	var directions_from_shelter := 0
	var crossings := 0
	for r:Array in world.roads:
		var a:Vector2=r[0]
		var b:Vector2=r[1]
		var width:float=r[2]
		verify(a.distance_to(b)>0.1 and width>=2.25 and width<=5.0,"valid village lane width")
		if a==Vector2.ZERO or b==Vector2.ZERO: directions_from_shelter += 1
		for canal:Array in WORLD.CANALS:
			var x:float=canal[0]
			if (a.x-x)*(b.x-x)<0.:
				crossings+=1
				verify(absf((b-a).normalized().x)>.88,"canal crossing is essentially perpendicular")
		for i in 101:
			var t:=i/100.0
			var p:=a.lerp(b,t)
			verify(clear_floor(space,world,p),"clear lane center near "+str(p))
			if i>2 and i<98 and i%4==0:
				var tangent:Vector2=(b-a).normalized().orthogonal()*width*.28
				verify(clear_floor(space,world,p+tangent) and clear_floor(space,world,p-tangent),"walking clearance near "+str(p))
	verify(directions_from_shelter==2,"shelter road is a through street, not a radial junction")
	verify(crossings==2,"two deliberate cross-bank connections")
	world.queue_free()
	await process_frame
	print("VILLAGE ROUTE CHECKS ",checks," FAILURES ",failures)
	quit(int(failures>0))
