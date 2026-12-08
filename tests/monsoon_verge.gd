extends SceneTree
const W=preload("res://src/core/world.gd")
const V=preload("res://src/world/monsoon_verge.gd")
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails+=1;printerr("FAIL ",label)
func run()->void:
	var w:=W.new();root.add_child(w);w.build_world()
	var v:=V.new();root.add_child(v);v.build(w)
	var count:=v.get_child_count();v.build(w)
	check(v.get_child_count()==count,"Idempotent")
	check(v.stats.grass>=40 and v.stats.sedge>=45 and v.stats.taro>=4 and v.stats.tree>=4,"Botanical forms present")
	check(v.stats.triangles<32000 and count<=20,"Bounded triangle and batch budget")
	var mesh_tri:=0;var nearest:=INF;var unsafe:=0;var bank:=0;var board_overlap:=0
	for child:MeshInstance3D in v.get_children():
		var m:ArrayMesh=child.mesh
		check(m.get_surface_count()==1 and child.visibility_range_end==75. and child.get_child_count()==0,"One culled opaque draw")
		check(m.get_aabb().size.y>.28,"Actual vertical geometry")
		mesh_tri+=m.surface_get_array_index_len(0)/3
	for blob:Dictionary in v.instances:
		var p:Vector2=blob.at
		for road:Array in w.roads:
			nearest=minf(nearest,Geometry2D.get_closest_point_to_segment(p,road[0],road[1]).distance_to(p)-float(road[2])*.5)
		for bx:float in [-41.2,-50.6,140.6,153.8]:
			if absf(p.x-bx)>.855:continue
			for span:Vector2 in [Vector2(-18.,16.),Vector2(23.,43.),Vector2(-47.,-25.)]:
				if p.y>=span.x and p.y<=span.y:board_overlap+=1
		for rect:Rect2 in V.BOUNDS:
			if rect.has_point(p):unsafe+=1
		if blob.kind==V.SEDGE:
			var d:=INF
			for canal:Array in w.CANALS:d=minf(d,absf(absf(p.x-float(canal[0]))-float(canal[1])*.5))
			if d<=1.15:bank+=1
	check(mesh_tri==v.stats.triangles,"Submitted triangle count matches emitted geometry")
	check(board_overlap==0,"No grass or reeds grow through the raised planks")
	check(bank==v.stats.sedge,"Sedge actually follows the two waterlines")
	check(nearest>.80 and unsafe==0,"Road and doorway clear")
	print("VERGE: ",checks," checks, ",fails," failures; ",v.stats,"; road margin ",nearest)
	w.free();v.free();quit(1 if fails else 0)
