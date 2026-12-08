extends RefCounted
## A pocket route-card from the village dispatch desk. Nothing moves the player.
## World-surveyed roads supply canal crossings; a sparse walk graph checks
## connectors and the next suggested segment against Godot static collision.

const STEP:=12.
const JOIN:=22.
const ARRIVED:=3.1
const SNAP:=2.0
const EXPANSIONS:=480
const TURN:=.31
const BOUNDS:=192.
var enabled:=true  # Guidance is on by default; guide_toggle still lets players dismiss it.
var target_id:=""
var points:Array[Vector2]=[]
var edges:Dictionary={}
var bins:Dictionary={}
var edge_cache:Dictionary={}
var route:Array[Vector2]=[]
var roads:Array=[]
var canals:Array=[]
var origin:=Vector2.INF
var destination:=Vector2.INF
var owner:CharacterBody3D
var ready:=false

func install(body:CharacterBody3D,road_segments:Array,canal_bands:Array)->void:
	owner=body
	roads=road_segments
	canals=canal_bands

func load_choice(data:Variant={}) -> void:
	# Fresh expeditions (empty data) default guidance ON for new players;
	# a saved explicit choice always wins, including a saved false.
	enabled=true
	target_id=""
	if data is Dictionary:
		enabled=bool(data.get("enabled",true))
		var val:Variant=data.get("target")
		if val is String and val.length()<=44:target_id=val
	clear_route()

func choice()->Dictionary:
	return {"enabled":enabled,"target":target_id}

func pin(id:String)->void:
	target_id=id
	enabled=true
	clear_route()

func clear_route()->void:
	route.clear()
	origin=Vector2.INF
	destination=Vector2.INF

func _key(p:Vector2)->Vector2i:
	return Vector2i(floori(p.x/JOIN),floori(p.y/JOIN))

func _put(p:Vector2)->int:
	var k:=_key(p)
	if not bins.has(k):bins[k]=[]
	for i:int in bins[k]:
		if points[i].distance_squared_to(p)<.001:return i
	var idx:=points.size()
	points.append(p)
	bins[k].append(idx)
	return idx

func _edge(a:int,b:int)->void:
	if not edges.has(a):edges[a]=[]
	if not edges.has(b):edges[b]=[]
	if b not in edges[a]:edges[a].append(b)
	if a not in edges[b]:edges[b].append(a)

func _build()->void:
	ready=true
	for x:int in range(-192,193,int(STEP)):
		for z:int in range(-192,193,int(STEP)):
			var at:=Vector2(x,z)
			if not _canal_at(at):_put(at)
	# The central market has genuine narrow side passages beside the garden.
	# Keep the coarse search out in the fields, sample these bends at footpath scale.
	for x in range(-24,28,3):
		for z in range(-18,25,3):_put(Vector2(x,z))
	for road:Array in roads:
		var a:Vector2=road[0]
		var b:Vector2=road[1]
		var n:=maxi(1,ceili(a.distance_to(b)/8.0))
		var i:=_put(a)
		for r in range(1,n+1):
			var j:=_put(a.lerp(b,float(r)/n))
			if j!=i:_edge(i,j)
			i=j

func _near(p:Vector2,radius:float)->Array[int]:
	var result:Array[int]=[]
	var bin_size:=ceili(radius/JOIN)
	var k:=_key(p)
	var r2:=radius*radius
	for x in range(-bin_size,bin_size+1):
		for z in range(-bin_size,bin_size+1):
			for i:int in bins.get(k+Vector2i(x,z),[]):
				if p.distance_squared_to(points[i])<=r2:result.append(i)
	result.sort_custom(func(a:int,b:int):return p.distance_squared_to(points[a])<p.distance_squared_to(points[b]))
	return result

func _canal_at(p:Vector2)->bool:
	for lane:Array in canals:
		if absf(p.x-float(lane[0]))<float(lane[1])*.5+.11:return true
	return false

func _over_road(p:Vector2)->bool:
	for known:Array in roads:
		if float(known[2])<1.0:continue
		var a:Vector2=known[0]
		var b:Vector2=known[1]
		if Geometry2D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)<pow(float(known[2])*.5-.44,2.):return true
	return false

func walkable(a:Vector2,b:Vector2)->bool:
	if a.distance_squared_to(b)<.01:return true
	if absf(b.x)>197. or absf(b.y)>197.:return false
	# Curbs / shallows cut the simple compass shortcut. Allow only sampled
	# tight centreline crossings inside the lane already surveyed by the map.
	for lane:Array in canals:
		var x:=float(lane[0]);var edge:=float(lane[1])*.5+.10
		var lo:=maxf(minf(a.x,b.x),x-edge);var hi:=minf(maxf(a.x,b.x),x+edge)
		if hi<lo:continue
		var delta:=b.x-a.x
		if absf(delta)<.001:
			var n:=maxi(2,ceili(a.distance_to(b)/1.5))
			for j in n+1:
				if not _over_road(a.lerp(b,float(j)/n)):return false
		else:
			var t0:=(lo-a.x)/delta;var t1:=(hi-a.x)/delta
			var n:=maxi(2,ceili(absf(t1-t0)*a.distance_to(b)/1.5))
			for j in n+1:
				if not _over_road(a.lerp(b,lerpf(t0,t1,float(j)/n))):return false
	var right:Vector2=(b-a).normalized().orthogonal()
	var space:=owner.get_world_3d().direct_space_state
	for shift:float in [-.35,0.,.35]:
		for height:float in [.34,.93]:
			var p:=a+right*shift;var q:=b+right*shift
			var cast:=PhysicsRayQueryParameters3D.create(Vector3(p.x,height,p.y),Vector3(q.x,height,q.y),1,[owner.get_rid()])
			cast.hit_from_inside=true
			if not space.intersect_ray(cast).is_empty():return false
	return true

func _checked_edge(a:int,b:int)->bool:
	var key:=Vector2i(mini(a,b),maxi(a,b))
	# Cache graph-only geometry; moving player/target connectors are always checked live.
	if not edge_cache.has(key):edge_cache[key]=walkable(points[a],points[b])
	return bool(edge_cache[key])

func path(from:Vector2,to:Vector2)->Array[Vector2]:
	if not ready:_build()
	if from.distance_to(to)<2.6 and walkable(from,to):return [to]
	var start:Array[int]=_near(from,JOIN)
	var finish:Array[int]=_near(to,JOIN)
	var end:Dictionary={}
	for i:int in finish:
		if walkable(points[i],to):end[i]=points[i].distance_to(to)
		if end.size()>=7:break
	if end.is_empty():return []
	var costs:Dictionary={}
	var prev:Dictionary={}
	var open:Array[int]=[]
	var closed:Dictionary={}
	for i:int in start:
		if not walkable(from,points[i]):continue
		costs[i]=from.distance_to(points[i])
		prev[i]=-1
		open.append(i)
		if open.size()>=7:break
	var best:=INF
	var best_node:=-1
	var visits:=0
	while not open.is_empty() and visits<EXPANSIONS:
		var at:=0
		var score:=INF
		for i in open.size():
			var v:float=float(costs[open[i]])+points[open[i]].distance_to(to)
			if v<score:score=v;at=i
		if score>best:break
		var here:=open[at]
		open.remove_at(at)
		closed[here]=true
		visits+=1
		var c:float=costs[here]
		if end.has(here) and c+float(end[here])<best:
			best=c+float(end[here]);best_node=here
		var near:Array[int]=_near(points[here],17.4)
		for i:int in edges.get(here,[]):
			if i not in near:near.append(i)
		for other:int in near:
			if other==here or closed.has(other):continue
			var used:=c+points[here].distance_to(points[other])+(0. if other in edges.get(here,[]) else .55)
			if used>=float(costs.get(other,INF)) or not _checked_edge(here,other):continue
			costs[other]=used
			prev[other]=here
			if other not in open:open.append(other)
	if best_node<0:return []
	var out:Array[Vector2]=[to]
	while best_node>=0:
		out.push_front(points[best_node])
		best_node=int(prev.get(best_node,-1))
	return out

func describe(from:Vector2,yaw:float,location:Vector3,title:String,reduced:bool,lang:String)->Dictionary:
	var th:=lang=="th"
	var to:=Vector2(location.x,location.z)
	var out:={"enabled":enabled,"pin":target_id,"target":title,"arrival":false,"available":false,"reduced":reduced,"distance":0,"text":"","heading_delta":0.,"path":[]}
	if not enabled:return out
	if from.distance_to(to)<ARRIVED and walkable(from,to):
		out["arrival"]=true
		out["text"]="ถึงจุดหมายแล้ว" if th else "You’re here"
		return out
	# Distances are horizontal; only use a step currently clear for this body.
	if destination!=to or not origin.is_finite() or from.distance_squared_to(origin)>36. or (not route.is_empty() and not walkable(from,route[0])):
		destination=to;origin=from;route=path(from,to)
	while not route.is_empty() and from.distance_squared_to(route[0])<SNAP*SNAP:route.pop_front()
	var next:=0
	for i in range(mini(4,route.size())-1,0,-1):
		if from.distance_squared_to(route[i])<441. and walkable(from,route[i]):
			next=i
			break
	if route.is_empty() or not walkable(from,route[next]):
		out["text"]="กลับมาที่ทางเดินก่อน" if th else "Return to a clear path"
		return out
	for _i in next:route.pop_front()
	var bearing:=from.direction_to(route[0])
	var delta:=wrapf(atan2(-bearing.x,-bearing.y)-yaw,-PI,PI)
	var dist:=maxi(1,roundi(from.distance_to(route[0])))
	out["heading_delta"]=delta
	out["distance"]=dist
	out["available"]=true
	out["path"]=[from]+route
	out["text"]=("กลับตัว" if th else "Turn around") if absf(delta)>2.23 else (
		(("เลี้ยวซ้าย" if th else "Turn left") if delta>0. else ("เลี้ยวขวา" if th else "Turn right")) if absf(delta)>TURN else ("ตรงไป" if th else "Go straight"))
	return out

class Trail extends Node3D:
	var stamps:Array[MeshInstance3D]=[]
	func _ready()->void:
		# Brass-strip chevrons modeled as one shared small mesh, only visible
		# on the verified next floor segment. Not a baked screen overlay.
		var shape:=SurfaceTool.new()
		shape.begin(Mesh.PRIMITIVE_TRIANGLES)
		shape.set_color(Color.WHITE)
		for p:Vector3 in [
			Vector3(-.28,0,.17),Vector3.ZERO+Vector3(0,0,-.17),Vector3(-.085,0,.16),
			Vector3(.28,0,.17),Vector3(.085,0,.16),Vector3(0,0,-.17),
			Vector3(-.085,0,.16),Vector3(0,0,-.17),Vector3(.085,0,.16)
		]:shape.add_vertex(p)
		var mesh:=shape.commit()
		var metal:=StandardMaterial3D.new()
		metal.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		metal.albedo_color=Color("#d6b46f")
		metal.cull_mode=BaseMaterial3D.CULL_DISABLED
		metal.emission_enabled=true
		metal.emission=Color("#6a5734")
		metal.emission_energy_multiplier=.20
		for i in range(9):
			var stamp:=MeshInstance3D.new()
			stamp.mesh=mesh
			stamp.material_override=metal
			stamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stamp.visible=false
			add_child(stamp)
			stamps.append(stamp)
	func show_route(row:Dictionary,card:RefCounted,space:PhysicsDirectSpaceState3D,ignore:RID)->void:
		for stamp in stamps:stamp.hide()
		if not bool(row.get("available",false)):return
		var segments:Array=row.get("path",[])
		var index:=0
		var covered:=0.
		var next_at:=1.
		for i in range(1,mini(segments.size(),4)):
			var start:Vector2=segments[i-1]
			var end:Vector2=segments[i]
			if not card.walkable(start,end):break
			var leg:=start.direction_to(end)
			var length:=start.distance_to(end)
			while index<stamps.size() and next_at<covered+length and next_at<14.:
				var at:=start+leg*(next_at-covered)
				var ray:=PhysicsRayQueryParameters3D.create(Vector3(at.x,.31,at.y),Vector3(at.x,-.24,at.y),1,[ignore])
				var down:=space.intersect_ray(ray)
				if down.is_empty() or down.normal.y<.8:return
				stamps[index].position=Vector3(at.x,float(down.position.y)+.073,at.y)
				stamps[index].rotation.y=atan2(-leg.x,-leg.y)
				stamps[index].show()
				next_at+=1.35;index+=1
			covered+=length
			if index>=stamps.size() or next_at>=14.:break

class EastCrossing extends Node3D:
	## Authored shoulder-height timber rails, no invented water shortcut.
	const WEST:=138.5
	const EAST:=156.
	const WIDTH:=2.9
	const STOCK:=Color("#766246")
	var depth:=104.
	var _wood:SurfaceTool
	func lane()->Array:
		return [Vector2(WEST,depth),Vector2(EAST,depth),WIDTH,false]
	func _ready()->void:
		var center:=(WEST+EAST)*.5
		var span:=EAST-WEST
		_wood=SurfaceTool.new();_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		# A low deck meets the existing walking plane, with dark decking seams.
		for index in range(33):
			var x:=WEST+span*(float(index)+.5)/33.
			var wood:=STOCK.lightened(float(posmod(index*23,7)-3)*.031)
			_box(Vector3(x,.029,depth),Vector3(span/33.-.022,.058,WIDTH),wood)
		_box(Vector3(center,.012,depth),Vector3(span,.060,WIDTH),Color.TRANSPARENT,true)
		for side in [-1,1]:
			var z:=depth+WIDTH*.5*float(side)
			_box(Vector3(center,.71,z),Vector3(span-.4,.091,.094),STOCK)
			_box(Vector3(center,.34,z),Vector3(span-.46,.061,.074),STOCK.darkened(.24))
			_box(Vector3(center,.41,z),Vector3(span-.35,.8,.10),Color.TRANSPARENT,true)
			for i in range(7):
				var x:=lerpf(WEST+.30,EAST-.3,float(i)/6.)
				_box(Vector3(x,.39,z),Vector3(.13,.78,.15),STOCK.darkened(.26))
				for collar in [.13,.59]:_box(Vector3(x,collar,z),Vector3(.15,.039,.17),Color("#b9a17b"))
		var mesh:=MeshInstance3D.new();mesh.mesh=_wood.commit()
		var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.89
		mesh.material_override=mat
		add_child(mesh)
	func _box(at:Vector3,size:Vector3,tone:Color,solid:bool=false)->void:
		if solid:
			var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=1
			var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=size;c.shape=b
			add_child(body);body.position=at;body.add_child(c)
			return
		var q:=size*.5
		var corners:=[
			Vector3(-q.x,-q.y,-q.z),Vector3(q.x,-q.y,-q.z),Vector3(q.x,q.y,-q.z),Vector3(-q.x,q.y,-q.z),
			Vector3(-q.x,-q.y,q.z),Vector3(q.x,-q.y,q.z),Vector3(q.x,q.y,q.z),Vector3(-q.x,q.y,q.z)]
		var normals:=[Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN]
		var dims:=[[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]
		for face in 6:
			for i:int in [0,1,2,0,2,3]:
				_wood.set_color(tone);_wood.set_normal(normals[face])
				_wood.add_vertex(at+corners[dims[face][i]])
