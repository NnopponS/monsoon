extends RefCounted
## Survey real building-sized terrain colliders just once per village, not a second layout.
var source_id:=0
var outlines:Array[PackedVector2Array]=[]
func footprints(blockers:Node3D)->Array[PackedVector2Array]:
	if not is_instance_valid(blockers):return []
	if source_id==blockers.get_instance_id():return outlines
	outlines.clear();source_id=blockers.get_instance_id()
	for n in blockers.get_children():
		if not n is CollisionShape3D or not n.shape is BoxShape3D:continue
		var s:Vector3=n.shape.size
		if minf(s.x,s.z)<3.2 or maxf(s.x,s.z)>48. or s.y<2.25:continue
		var arr:=PackedVector2Array()
		for corner:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var p:Vector3=n.to_global(Vector3(corner.x*s.x*.5,0,corner.y*s.z*.5))
			arr.append(Vector2(p.x,p.z))
		outlines.append(arr)
	return outlines
