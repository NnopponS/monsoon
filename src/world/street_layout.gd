extends RefCounted
## Authored parcel schedule for the ferry-to-market frontage. These are
## optional landing assets, not collision obstacles or quest coordinates.
##
## Diagram, facing north from the start:
##   west river forecourt    clear lane     east repairs/fish drying
##   Mali's counter          clear lane     covered ticket desk
##   dye stall          lamp/string overhead grain shutters
##   teak stair setback      clear lane     high verandah
##   seed cart pocket ---- sightline ---- post/intersection
##
## x/z are used as x/y below. For any mesh recipe, position art inside its
## plot or give checked eave-only overhang above the 2.65 m head-clearance.
const FIRST_VIEW := Vector3(0.,1.63,12.)
const CLEAR_PATH := Rect2(-2.42,-47.,4.84,74.)
const ENTRY_LANDING := Rect2(-4.4,4.75,8.8,9.5)
const BENCHMARK_AIM := Vector3(0.,1.66,-28.)
const QUALITY_CAMERA := Vector3(3.45,1.83,-4.15)
const QUALITY_AIM := Vector3(4.79,1.27,-8.08)
const QUALITY_VERTICAL_FOV := 77.
# Current WORLD roots for the camera comparison. These are not a second
# generation recipe. Root and the street artist can match their own IDs.
const EXISTING_ROOTS := {
	"east_gate_shed":{"root":Vector3(7.7,0.,-6.4),"plot":Rect2(4.875,-7.95,5.65,3.1),"roof":Rect2(4.49,-8.355,6.42,3.91),"behavior":"open-frame"},
	"west_gate_shed":{"root":Vector3(-7.6,0.,-10.1),"plot":Rect2(-10.425,-11.65,5.65,3.1),"roof":Rect2(-10.81,-12.055,6.42,3.91),"behavior":"open-frame"},
	"landing_home_w":{"root":Vector3(-22.,0.,-2.),"plot":Rect2(-26.5,-6.5,9.,9.),"behavior":"collidable"},
	"landing_home_e":{"root":Vector3(22.,0.,3.),"plot":Rect2(18.,-2.5,8.,11.),"behavior":"collidable"},
	"deep_teal_store":{"root":Vector3(10.9,0.,-34.5),"plot":Rect2(7.2,-38.05,7.4,7.1),"behavior":"collidable"},
	"deep_teak_store":{"root":Vector3(-10.9,0.,-31.6),"plot":Rect2(-14.25,-34.8,6.7,6.4),"behavior":"collidable"},
	"landing_twin_dial":{"root":Vector3(4.8,0.,-8.10),"plot":Rect2(4.465,-8.355,.67,.51),"behavior":"foreground accent"}
}

const FACADES := [
	{"id":"landing_salt_store","use":"salt_store","plot":Rect2(5.45,-4.18,6.60,7.42),"height":4.81,"eave":.68,"awning":1.30,"depth":"entry"},
	{"id":"mali_counter","use":"food_counter","plot":Rect2(-12.04,-1.47,6.35,6.44),"height":3.54,"eave":.58,"awning":1.22,"depth":"entry"},
	{"id":"dye_awning","use":"cloth_dye","plot":Rect2(-11.42,-10.42,6.01,6.34),"height":3.89,"eave":.69,"awning":1.20,"depth":"near"},
	{"id":"grain_shutters","use":"grain_store","plot":Rect2(4.82,-17.23,7.24,8.29),"height":5.04,"eave":.68,"awning":1.34,"depth":"near"},
	{"id":"small_machine_shop","use":"repair","plot":Rect2(-12.03,-21.03,7.02,7.54),"height":4.28,"eave":.68,"awning":1.38,"depth":"middle"},
	{"id":"residence_high","use":"stilt_house","plot":Rect2(5.92,-25.45,6.11,8.23),"height":5.51,"eave":.72,"awning":.94,"depth":"middle"},
	{"id":"rice_paper_store","use":"rice_paper","plot":Rect2(-12.75,-34.24,7.28,10.43),"height":5.77,"eave":.80,"awning":1.50,"depth":"middle"},
	{"id":"basket_trade","use":"baskets","plot":Rect2(4.84,-35.92,6.15,7.39),"height":4.06,"eave":.64,"awning":1.28,"depth":"far"},
	{"id":"pump_supply_store","use":"repair","plot":Rect2(-12.09,-44.77,6.95,8.52),"height":4.78,"eave":.66,"awning":1.18,"depth":"far"},
	{"id":"ice_delivery_office","use":"ice_store","plot":Rect2(5.66,-47.98,7.31,8.23),"height":5.53,"eave":.70,"awning":1.25,"depth":"far"},
]
## Tray, seat, or rain pot pockets. Keep a stepped-height outline rather than
## copying fixtures on either side; +Z end leads toward the ferry.
const FOREGROUND_SEATS := [
	{"use":"bamboo_rail","at":Vector3(4.16,0,7.55),"size":Vector2(1.02,1.78),"yaw":-.09},
	{"use":"rain_urn","at":Vector3(4.51,0,3.31),"size":Vector2(.89,.84),"yaw":.10},
	{"use":"rice_basket","at":Vector3(-5.14,0,2.17),"size":Vector2(.73,.79),"yaw":.36},
	{"use":"chalk_crate","at":Vector3(-3.99,0,-4.09),"size":Vector2(.68,1.08),"yaw":-.32},
	{"use":"bicycle_lean","at":Vector3(4.34,0,-12.48),"size":Vector2(1.72,.72),"yaw":.02},
	{"use":"rain_urn","at":Vector3(-3.74,0,-14.61),"size":Vector2(.84,.84),"yaw":.18},
	{"use":"tally_stand","at":Vector3(-4.37,0,-27.12),"size":Vector2(.69,.71),"yaw":-.22},
	{"use":"cloth_rack","at":Vector3(4.39,0,-25.64),"size":Vector2(1.13,.79),"yaw":.28},
]
## Positions remain past either curb; roof support posts can be tested
## independently against walking and puzzle anchors.
const LIGHT_CROSSES := [
	[Vector3(-5.02,4.87,-2.34),Vector3(5.42,4.74,-4.05),.62],
	[Vector3(-4.89,5.26,-12.45),Vector3(5.35,5.21,-16.32),.58],
	[Vector3(-5.30,5.76,-25.38),Vector3(5.49,5.48,-26.51),.76],
	[Vector3(-4.82,5.31,-36.92),Vector3(5.27,5.14,-35.70),.69],
]

static func frontages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in FACADES:
		var copy := row.duplicate(true)
		var r: Rect2 = copy.plot
		var mid := r.get_center()
		copy.position=Vector3(mid.x,0,mid.y)
		copy.front=Vector3(-signf(mid.x),0.,0.)
		copy.size=Vector2(r.size.x,r.size.y)
		copy.awning_edge_x= (r.position.x-copy.awning) if mid.x>0 else (r.end.x+copy.awning)
		out.append(copy)
	return out

static func reaches_corridor(q: Rect2, route_width: float=4.84) -> bool:
	var half := route_width*.5
	return q.position.x<half and q.end.x>-half and q.end.y>-47. and q.position.y<27.

static func route_overlap(q: Rect2, roads: Array, margin: float=.35) -> bool:
	# Road half-width plus buffer; test against the grown AABB. Conservative
	# for bends/diagonals but more accurate than a single radial clearance.
	for road: Array in roads:
		if road.size()<3: continue
		var r := q.grow(float(road[2])*.5+margin)
		var a: Vector2 = road[0]
		var b: Vector2 = road[1]
		if r.has_point(a) or r.has_point(b): return true
		var p: Array[Vector2] = [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(a,b,p[i],p[(i+1)%4]) != null: return true
	return false


static func benchmark_frontages() -> Array[Dictionary]:
	var origin := Vector2(QUALITY_CAMERA.x,QUALITY_CAMERA.z)
	var direction := (Vector2(QUALITY_AIM.x,QUALITY_AIM.z)-origin).normalized()
	var half_fov := atan(tan(deg_to_rad(QUALITY_VERTICAL_FOV)*.5)*16./9.)
	var output: Array[Dictionary] = []
	for row: Dictionary in frontages():
		var r: Rect2 = row.plot
		var rays: Array[Vector2] = [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
		var angles := Vector2(INF,-INF)
		for point: Vector2 in rays:
			var delta := point-origin
			if delta.dot(direction)<=0.: continue
			var angle := direction.angle_to(delta)
			angles=Vector2(minf(angles.x,angle),maxf(angles.y,angle))
		if angles.x<half_fov and angles.y>-half_fov:
			row.horizontal_degrees=Vector2(rad_to_deg(angles.x),rad_to_deg(angles.y))
			row.camera_distance=origin.distance_to(r.get_center())
			output.append(row)
	output.sort_custom(func(a:Dictionary,b:Dictionary) -> bool: return float(a.camera_distance)<float(b.camera_distance))
	return output
