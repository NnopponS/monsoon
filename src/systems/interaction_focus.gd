extends RefCounted
## A single, modest aim cone for intended, near, unoccluded interactions.
## Warm context text is UI; the world keeps its real signs and physical props.

static func pick(from:Vector3,forward:Vector3,feet:Vector3,space:PhysicsDirectSpaceState3D,ignore:RID,choices:Array)->Dictionary:
	if not from.is_finite() or not forward.is_finite() or space==null:return {}
	var winning:Dictionary={}
	var best:=INF
	for option:Dictionary in choices:
		var target:Vector3=option.aim
		var v:=target-from
		if v.length_squared()<.002 or feet.distance_squared_to(Vector3(target.x,feet.y,target.z))>pow(float(option.get("range",3.75)),2):continue
		var dot_value:=forward.dot(v.normalized())
		if dot_value<float(option.get("min_facing",.91)):continue
		var weight:float=sqrt(maxf(0.,1.-dot_value))*2.9+v.length()*.039
		if weight<best:winning=option;best=weight
	if winning.is_empty():return winning
	# A blocked centre target does not pass E to a different peripheral object.
	var aim:Vector3=winning.aim
	var line:=aim-from
	var end:=aim-line.normalized()*minf(line.length()*.3,float(winning.get("front",.105)))
	var ray:=PhysicsRayQueryParameters3D.create(from,end,1,[ignore])
	ray.hit_from_inside=true
	return winning if space.intersect_ray(ray).is_empty() else {}
