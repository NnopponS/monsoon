extends SceneTree
## Use actual rendered triangles, not a generic cylinder or fingertip anchors.
## Radial probes inside the handle measure opposed pad clearance at the start,
## midpoint and end of the bolt motion.
var checked:=0
var failed:=0

func _initialize():call_deferred("run")

func triangles(mesh:MeshInstance3D,frame:Node3D)->PackedVector3Array:
	var points:=PackedVector3Array()
	for v in mesh.mesh.get_faces():
		points.append(frame.to_local(mesh.to_global(v)))
	return points

func radius(points:PackedVector3Array,center:Vector3,d:Vector3)->float:
	var near:=INF
	for i in range(0,points.size(),3):
		var e1:=points[i+1]-points[i]
		var e2:=points[i+2]-points[i]
		var h:=d.cross(e2)
		var det:=e1.dot(h)
		if absf(det)<1e-10:continue
		var v0:=center-points[i]
		var u:=v0.dot(h)/det
		if u<0. or u>1.:continue
		var q:=v0.cross(e1)
		var v:=d.dot(q)/det
		if v<0. or v+u>1.:continue
		var gap:=e2.dot(q)/det
		if gap>0.:near=minf(near,gap)
	return near

func ck(ok:bool,label:String)->void:
	checked+=1
	if not ok:failed+=1;printerr("Latch contact ",label)

func run()->void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g);current_scene=g
	await process_frame
	var hold:=g.world.find_child("FieldGripCenter",true,false) as Marker3D
	var handle:=g.world.find_child("MarketGateForgedGrip",true,false) as MeshInstance3D
	var arm:=g.world.find_child("TonUnifiedRightHand",true,false) as Node3D
	var skin:=arm.find_children("*","MeshInstance3D",true,false).front() as MeshInstance3D
	var marker_start:=hold.position
	var start:=hold.global_position
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g);g.interact();g.act("lift")
	var wanted:=[.016,.064,.105]
	var n:=0
	for tick:int in range(55):
		await process_frame
		if n>=wanted.size() or start.x-hold.global_position.x<wanted[n]:continue
		ck(hold.position.is_equal_approx(marker_start) and skin.get_blend_shape_value(0)<.02,"bolt moving with closed hand")
		var bar:=triangles(handle,hold)
		var digits:=triangles(skin,hold)
		for zone in [["index",-.028,0.],["middle",-.010,0.],["ring",.012,0.],["small",.032,12.],["thumb",-.022,170.]]:
			var closest:=INF
			# Three samples across each pad avoid a pass from a neighboring digit.
			for dx:float in [-.001,0.,.001]:
				var a:=deg_to_rad(float(zone[2]))
				var center:=Vector3(float(zone[1])+dx,0,0)
				var direction:=Vector3(0,cos(a),sin(a))
				var gap:=radius(digits,center,direction)-radius(bar,center,direction)
				if is_finite(gap):closest=minf(closest,gap)
			var accepted_max:=.003 if zone[0]=="small" else .0028
			ck(closest>=-.0015 and closest<=accepted_max,"%s at %d mm: %.2f mm"%[str(zone[0]),roundi((start.x-hold.global_position.x)*1000),closest*1000])
			if is_finite(closest): print("%s @ %d mm: %.2f mm"%[str(zone[0]),roundi((start.x-hold.global_position.x)*1000),closest*1000])
		n+=1
	ck(n==wanted.size(),"checked three phases of actual bolt movement")
	g.free()
	print("Latch actual triangle contact: ",checked-failed,"/",checked)
	quit(int(failed>0))
