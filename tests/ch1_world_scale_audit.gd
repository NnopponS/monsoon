extends SceneTree
## Chapter 1 metrology on the instantiated game: actual rendered vertices and collision shapes,
## not dimensions copied out of a design sheet. Width/height/depth are in world metres.
var count:=0
var failures:=0
var g
var world:Node3D

func _initialize()->void:call_deferred("run")
func ck(ok:bool,subject:String)->void:
	count+=1
	if not ok:
		failures+=1
		push_error(subject)
func v3(v:Vector3)->String:return "(%.3f, %.3f, %.3f)"%[v.x,v.y,v.z]
func mesh_named(label:String)->MeshInstance3D:return world.find_child(label,true,false) as MeshInstance3D
func local_surface(n:MeshInstance3D,material_name:String)->AABB:
	for i in n.mesh.get_surface_count():
		var m:=n.mesh.surface_get_material(i)
		if m and m.resource_name==material_name:
			var v:PackedVector3Array=n.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var a:=AABB(v[0],Vector3.ZERO)
			for p in v:a=a.expand(p)
			return a
	return AABB()
func components(n:MeshInstance3D)->Array:
	# Weld by position for measuring each plank or bundle. Tiny 0.1 mm
	# snapping avoids splitting material seams; original mesh is never modified.
	var verts:PackedVector3Array=n.mesh.get_faces()
	var ids:={};var parents:PackedInt32Array=[];var points:Array[Vector3i]=[]
	for v in verts:
		var k:=Vector3i((v*10000).round())
		if not ids.has(k):ids[k]=points.size();parents.append(points.size());points.append(k)
	for i in range(0,verts.size(),3):
		var a:int=ids[Vector3i((verts[i]*10000).round())]
		while parents[a]!=a:a=parents[a]
		for j in [1,2]:
			var b:int=ids[Vector3i((verts[i+j]*10000).round())]
			while parents[b]!=b:b=parents[b]
			parents[b]=a
	var bounds:={}
	for i in points.size():
		var a:=i
		while parents[a]!=a:a=parents[a]
		var pt:=Vector3(points[i])/10000.
		bounds[a]=bounds[a].expand(pt) if bounds.has(a) else AABB(pt,Vector3.ZERO)
	return bounds.values()
func point_blocked(tris:PackedVector3Array,x:float,y:float)->bool:
	var f:=Vector3(x,y,-.4);var t:=Vector3(x,y,.4)
	for i in range(0,tris.size(),3):
		if Geometry3D.segment_intersects_triangle(f,t,tris[i],tris[i+1],tris[i+2])!=null:return true
	return false
func nearest_box(point:Vector3)->CollisionShape3D:
	var best:CollisionShape3D
	var distance:=INF
	for n in world.find_children("*","CollisionShape3D",true,false):
		var shape:=n as CollisionShape3D
		if not shape.shape is BoxShape3D:continue
		var ds:=shape.global_position.distance_to(point)
		if ds<distance:distance=ds;best=shape
	return best
func check_workbench(stall:MeshInstance3D)->void:
	var deck:=AABB();var seen:=0
	for piece:AABB in components(stall):
		if piece.size.x>2.45 and piece.size.x<3.3 and piece.size.z>.13 and piece.size.z<.27 and piece.size.y<.10 and piece.end.y> .85 and piece.end.y<1.10:
			deck=piece if seen==0 else deck.merge(piece);seen+=1
	ck(seen==4,str(stall.name)+" has four distinct worktop boards")
	print("furniture ",stall.name," worktop W/HaboveGround/D ",v3(Vector3(deck.size.x,deck.end.y,deck.size.z)))
	ck(deck.end.y>.85 and deck.end.y<1.10 and deck.size.z>.60,"counter is service-height in actual stall mesh")
func check_human(id:String)->float:
	var actor:Node3D=g.actors[id]
	var mi:=actor.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var sk:=mi.get_node(mi.skeleton) as Skeleton3D
	ck(sk!=null and mi.skin!=null,"installed rig and bind skin "+id)
	if not sk or not mi.skin:return 0.
	var transforms:Array[Transform3D]=[]
	for i in mi.skin.get_bind_count():
		var bone:=sk.find_bone(mi.skin.get_bind_name(i))
		if bone<0:bone=mi.skin.get_bind_bone(i)
		if bone<0:
			ck(false,id+" bind has no matching bone")
			return 0.
		transforms.append(sk.global_transform*sk.get_bone_global_pose(bone)*mi.skin.get_bind_pose(i))
	var ymin:=INF;var ymax:=-INF;var original_ymin:=INF;var original_ymax:=-INF
	for i in mi.mesh.get_surface_count():
		var a:=mi.mesh.surface_get_arrays(i)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var influences:=int(bones.size()/maxi(1,verts.size()))
		for j in verts.size():
			var raw:Vector3=mi.global_transform*verts[j]
			original_ymin=minf(original_ymin,raw.y);original_ymax=maxf(original_ymax,raw.y)
			var y:=0.;var total:=0.
			for k in influences:
				var pos:=j*influences+k;var weight:=weights[pos]
				if weight<=0.:continue
				y+=(transforms[bones[pos]]*verts[j]).y*weight;total+=weight
			y=raw.y if total<.001 else y/total
			ymin=minf(ymin,y);ymax=maxf(ymax,y)
	var bind_height:=original_ymax-original_ymin;var posed_height:=ymax-ymin
	print("human ",id," world vertex stature (bind/standing with current skin pose) %.3f/%.3fm; loaded mesh scale "%[bind_height,posed_height],v3(mi.global_basis.get_scale()))
	ck(mi.global_basis.get_scale().is_equal_approx(Vector3.ONE),id+" no silent model scale multiplier")
	ck(posed_height>1.40 and posed_height<2.05 and absf(posed_height-bind_height)<.15,id+" human standing against world metres")
	return posed_height
func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g)
	world=g.world
	if not world:ck(false,"world did not instantiate");quit(1);return
	await physics_frame;await physics_frame
	var player:CharacterBody3D=g.p
	var body:CollisionShape3D=player.find_children("*","CollisionShape3D",true,false)[0]
	var cap:=body.shape as CapsuleShape3D
	var h:float=cap.height*body.global_basis.y.length()
	var w:float=cap.radius*2.*body.global_basis.x.length()
	var eye:float=g.p.cam.position.y*g.p.global_basis.y.length()
	print("player capsule width/height %.3f/%.3fm; eye %.3fm"%[w,h,eye])
	ck(h>1.50 and h<2 and w>.40 and w<.8 and eye>1.35 and eye<h,"player is adult sized; camera below crown")
	var statures:Array[float]=[]
	for id in ["mali","party_khim","party_aom","party_ek"]:statures.append(check_human(id))
	ck(statures.max()-statures.min()>.13,"four adults not accidentally normalized to one size")
	var shop:=world.find_child("MaliGroceryHouse",true,false) as Node3D
	var plinth:=mesh_named("Floors_and_supports")
	ck(plinth.global_basis.get_scale().is_equal_approx(Vector3.ONE),"model has no inherited unit conversion")
	print("inhabited grocery floors mesh, width/depth locally along facade/inwards ",v3(plinth.get_aabb().size))
	var left:=shop.get_node("Facade_-270").get_child(0) as CollisionShape3D
	var right:=shop.get_node("Facade_84").get_child(0) as CollisionShape3D
	var header:=shop.get_node("Facade_above_door").get_child(0) as CollisionShape3D
	var gap:float=shop.to_local(right.global_position).x-(right.shape as BoxShape3D).size.x*.5-shop.to_local(left.global_position).x-(left.shape as BoxShape3D).size.x*.5
	var headroom:float=shop.to_local(header.global_position).y-(header.shape as BoxShape3D).size.y*.5
	print("Mali clear collision doorway %.3fm W x %.3fm H"%[gap,headroom])
	var tris:=mesh_named("Facade_and_folding_shutters").mesh.get_faces()
	var x_left:float=0.;var x_right:float=0.;var top:float=0.
	for side in [-1,1]:
		for i in range(1,170):
			var x:float=side*.01*i
			if point_blocked(tris,x,1.40):
				if side<0:x_left=x
				else:x_right=x
				break
	for i in range(175,350):
		if point_blocked(tris,0.,i*.01):top=i*.01;break
	print("Mali clear mesh doorway %.2fm W x %.2fm H at centre (1cm probe increments)"%[x_right-x_left,top])
	ck(gap>w*2 and headroom>h+.25,"shop doorway clears two capsules side by side")
	ck(x_right-x_left>w*2 and top>h+.2,"actual visible doorway agrees with useful clearance")
	var counter:=mesh_named("Counter_and_ledger")
	var top_board:=local_surface(counter,"countertop")
	var book:=local_surface(counter,"bookcloth");var sign_rect:=local_surface(mesh_named("Canopy_and_shop_sign"),"sign")
	print("Mali counter %.3fm above floor, eating/writing surface W/D %.3f/%.3fm; book cover W/D %.3f/%.3fm; sign W/H %.3f/%.3fm"%[top_board.end.y,top_board.size.x,top_board.size.z,book.size.x,book.size.z,sign_rect.size.x,sign_rect.size.y])
	ck(top_board.end.y>.80 and top_board.end.y<1.10 and top_board.size.z<1.05,"counter not chest-high or >1m deep")
	ck(book.size.x>.25 and book.size.x<.55 and book.size.z>.18 and book.size.z<.4,"bound ledger is hand-manageable")
	ck(sign_rect.size.x<plinth.get_aabb().size.x and sign_rect.size.y>.25,"facade sign fits actual structure")
	for title in ["Dech_Catfish","Noi_GardenProduce","ChangRat_RadioRepair","LungPiak_BoatNoodles","Somphon_Basketry"]:
		var stall:=mesh_named(title);var s:=stall.get_aabb().size*stall.global_basis.get_scale()
		print("original stall ",title," W/H/D ",v3(s))
		ck(s.x>2.9 and s.x<5.6 and s.y>2.05 and s.y<4.35 and s.z>1.8,"occupied "+title+" has credible independent footprint")
	check_workbench(mesh_named("Dech_Catfish"));check_workbench(mesh_named("ChangRat_RadioRepair"))
	var ss:=components(mesh_named("RiceFreightBundles"))
	ck(ss.size()==3,"three separately measured rice bags")
	for b:AABB in ss:
		print("freight sack W/H/D ",v3(b.size))
		ck(b.size.x>.4 and b.size.x<1. and b.size.z>.33 and b.size.y>.20 and b.size.y<.45,"single freight bag is a load rather than a building")
	for at in [Vector3(-5.45,.315,-12.79),Vector3(-6.38,.275,-13.19),Vector3(-.18,-.19,-13.75)]:
		var shape:=nearest_box(at)
		ck(shape.global_position.distance_to(at)<.05,"located actual collision at "+v3(at))
		print("freight box / dock at ",v3(at)," W/H/D ",v3((shape.shape as BoxShape3D).size))
	# The full collision foundation includes stalls, and a horizontal ray can run
	# clear through Mali's open doorway: neither is the walking pavement width.
	# Probe the actual top of the concrete apron before it drops into the gully.
	var lane:=mesh_named("KhlongTan_Canal_Drains_and_Landing")
	var lane_tris:=PackedVector3Array()
	for i in lane.mesh.get_surface_count():
		var mat:=lane.mesh.surface_get_material(i)
		if not mat or mat.resource_name!="KhlongTan_market_concrete":continue
		var arr:=lane.mesh.surface_get_arrays(i)
		var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		var positions:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		for idx in indices:lane_tris.append(positions[idx])
	var space:=world.get_world_3d().direct_space_state
	for z:float in [3.,-2.9,-7.]:
		var total:float=0.
		for side in [-1,1]:
			var found:=false
			for sample in range(75,120):
				var x:float=sample*.02*side
				var a:=Vector3(x,.028,z);var b:=Vector3(x,-.003,z)
				var solid:=false
				for t in range(0,lane_tris.size(),3):
					if Geometry3D.segment_intersects_triangle(a,b,lane_tris[t],lane_tris[t+1],lane_tris[t+2])!=null:
						solid=true;break
				if not solid:
					total+=absf(x);found=true;break
			ck(found,"drain-side edge found at "+str(z)+" side "+str(side))
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1.05,z),Vector3(1.45*side,1.05,z),1))
			ck(hit.is_empty(),"central 2.90m route has no chest-height collider at "+str(z))
		print("clear concrete aisle at z=",z,": %.2fm (2cm probes)"%total)
		ck(total>3.65 and total<4.35,"normal-width market route inside the two drains")
	print("Chapter 1 world scale: ",count," checks, ",failures," failed")
	quit(1 if failures else 0)
