extends SceneTree
const W := preload("res://src/core/world.gd")
const GROUNDS := preload("res://src/world/school_grounds.gd")
var errors:=0
var n:=0
func ck(condition:bool,reason:String)->void:
	n+=1
	if not condition:errors+=1;printerr("FAIL: ",reason)
func _initialize()->void:run.call_deferred()
func run()->void:
	var world:=W.new();root.add_child(world);world.build_world()
	var yard:=GROUNDS.build(world)
	ck(GROUNDS.build(world)==yard,"the yard cannot be spawned twice")
	var batches:=yard.find_children("*","MeshInstance3D",true,false)
	ck(batches.size()==3,"three static opaque material batches")
	var count:=0
	var road_clear:=INF;var nearest:=Vector2.ZERO
	var bound:=AABB();var first:=true
	for object:MeshInstance3D in batches:
		ck(object.mesh.get_surface_count()==1 and object.visibility_range_end<=80.,"bounded opaque draws")
		var bounds:=object.global_transform*object.mesh.get_aabb()
		bound=bounds if first else bound.merge(bounds);first=false
		count+=object.mesh.surface_get_array_index_len(0)/3
		var collision_sign:=false
		var vertices:=object.mesh.get_faces()
		for i in range(0,vertices.size(),3):
			var a:=object.to_global(vertices[i]);var b:=object.to_global(vertices[i+1]);var c:=object.to_global(vertices[i+2])
			if Geometry3D.segment_intersects_triangle(Vector3(90.8,1.6,-94.),Vector3(93.4,1.43,-97.19),a,b,c)!=null:collision_sign=true
			for v:Vector3 in [a,b,c]:
				var at:=Vector2(v.x,v.z)
				for road:Array in world.roads:
					var distance:=Geometry2D.get_closest_point_to_segment(at,road[0],road[1]).distance_to(at)-float(road[2])*.5
					if distance<road_clear:road_clear=distance;nearest=at
		ck(not collision_sign,"no yard geometry interrupts the leader's marked camera-to-wayboard line")
	ck(road_clear>1.15,"rendered leaves/stonework also clear the full existing walk")
	ck(count<6500,"near-ground geometry triangle budget")
	ck(bound.size.x>12. and bound.size.y>3.,"near jars, low bank and distant banana canopy produce distinct silhouette heights/depths")
	await physics_frame;await physics_frame
	var solid:=yard.get_node("SolidYardFittings")
	ck(solid.get_child_count()==3,"only jars and screen have collision")
	for hull:CollisionShape3D in solid.get_children():
		var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(hull.global_position+Vector3.UP*2.,hull.global_position))
		ck(not hit.is_empty() and hit.collider==solid,"actual physics hit on each rigid fitting")
	for road:Array in world.roads:
		var length:float=road[0].distance_to(road[1])
		var steps:=maxi(2,ceili(length/.40))
		var free:=true
		for j in steps+1:
			var at:Vector2=road[0].lerp(road[1],float(j)/steps)
			if at.x<90 or at.x>117 or at.y < -107 or at.y > -87:continue
			var side:Vector2=road[0].direction_to(road[1]).orthogonal()
			for offset:float in [-1.,0.,1.]:
				var p:=at+side*(offset*float(road[2])*.5)
				var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,2.,p.y),Vector3(p.x,.2,p.y)))
				if not hit.is_empty() and hit.collider==solid: free=false
		ck(free,"walk edges and center physically clear the fittings")
	print("SCHOOL YARD: ",n," checks; ",errors," failures; triangles=",count,"; world AABB=",bound,"; minimum vertex-to-road-edge=",road_clear," @ ",nearest)
	world.free();quit(1 if errors else 0)
