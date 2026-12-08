extends SceneTree
const W=preload("res://src/core/world.gd")
const D=preload("res://src/world/district_detail.gd")
var n:=0
var errors:=0
func ck(ok:bool,msg:String)->void:
	n+=1
	if not ok:errors+=1;printerr("FAIL: ",msg)
func _initialize()->void:run.call_deferred()
func run()->void:
	var world:=W.new();root.add_child(world);world.build_world()
	var tableaux:Node3D=world.get_node("DistrictTableaux")
	var market:Node3D=tableaux.get_node("FishMarket")
	var boat:Node3D=tableaux.get_node("RelayReliefPier")
	var tri_total:=0
	for district:Node3D in [market,boat]:
		var mesh:MeshInstance3D=district.get_children().filter(func(v):return v is MeshInstance3D).back()
		var count:int=mesh.mesh.surface_get_array_index_len(0)/3
		ck(mesh.mesh.get_surface_count()==1 and count>600 and count<4600,"single opaque authored batch per district")
		print(district.name,": ",count," original body triangles")
		tri_total+=count
		var lamp:Node3D=district.get_node("PowerCutLantern")
		var models:=lamp.find_children("*","MeshInstance3D",true,false)
		ck(models.size()==1,"single mesh/placement")
		if not models.is_empty():
			var m:MeshInstance3D=models[0]
			ck(m.mesh.get_surface_count()==1 and m.mesh.surface_get_array_index_len(0)/3<=2050,"one PBR material and measured LOD0 budget")
			ck(m.visibility_range_end==27.,"near-field only")
			var mat:=m.mesh.surface_get_material(0) as StandardMaterial3D
			ck(mat!=null and mat.albedo_texture!=null and mat.normal_texture!=null,"albedo and normal survive GLB import")
	for s:CollisionShape3D in boat.get_node("BoatHull").get_children():
		for road:Array in world.roads:
			var at:=Vector2(s.global_position.x,s.global_position.z)
			var nearest:=Geometry2D.get_closest_point_to_segment(at,road[0],road[1]).distance_to(at)
			ck(nearest-road[2]*.5-maxf(s.shape.size.x,s.shape.size.z)*.5>1.0,"rescue hull outside walkable road")
	await physics_frame;await physics_frame
	var space:=root.world_3d.direct_space_state
	var pos:=boat.to_global(Vector3.ZERO)
	var hull:=space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*1.6,pos+Vector3.UP*.1))
	ck(not hull.is_empty() and hull.collider==boat.get_node("BoatHull"),"boat stops the player rather than letting them walk through")
	# Use rendered triangles, not physics: this lamp is static set dressing.
	# From the usual close approach, a face-height segment must reach the counter.
	var street:=world.get_node("PaintedVillage") as MeshInstance3D
	var faces:=world.painted_mesh_faces()
	var eye:=Vector3(-3.37,1.54,6.59);var face:=Vector3(-3.40,1.54,5.24)
	var blocked:=false
	for i in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(eye,face,faces[i],faces[i+1],faces[i+2])!=null:
			blocked=true;break
	ck(not blocked,"Mali close approach is not hidden by a roadside post")
	print("RELIEF PIER ",n," checks; ",errors," failures; ",tri_total," batch triangles across two districts")
	world.free();quit(1 if errors else 0)
