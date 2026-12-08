extends RefCounted
## Canonical analytic water volumes. The same cross-section drives visuals,
## collision, placement, locomotion and tests; no Area3D overlap is authoritative.

const LEGACY_CANALS := [[-46.0,7.0],[147.0,10.0]]
const Z_MIN := -200.0
const Z_MAX := 200.0
const BOARDWALK_TOP := 0.118
const CROSSING_TOP := 0.065
const EAST_DECK_TOP := 0.058
const CAPSULE_HEIGHT := 1.70
const CAPSULE_CENTER_Y := 0.88
const CAPSULE_BOTTOM_OFFSET := 0.03
const CAPSULE_TOP_OFFSET := 1.73
const CAMERA_HEIGHT := 1.61
const SWIM_DEPTH := 0.98
const SURFACE_CLEARANCE := 0.46

var specs: Array[Dictionary] = []

func _init() -> void:
	for row: Array in LEGACY_CANALS:
		var x := float(row[0])
		var width := float(row[1])
		specs.append({
			"id":"west_canal" if x < 0.0 else "east_canal",
			"x":x,
			"width":width,
			"z_min":Z_MIN,
			"z_max":Z_MAX,
			"water_y":-0.22,
			"shore_bed_y":-0.22,
			"mid_fraction":0.60,
			"mid_bed_y":-0.75,
			"deep_shoulder_fraction":0.10,
			"deep_shoulder_y":-2.18,
			"bed_center_y":-2.35,
			"bank_width":2.4,
			"crest_width":1.1,
			"current":Vector2(0.0,0.55),
			"overhead_obstructions":[],
			"exits":[]
		})
	_author_east_decks()
	_author_boardwalk_exits()

static func legacy_projection() -> Array:
	var out: Array = []
	for row: Array in LEGACY_CANALS: out.append(row.duplicate())
	return out

static func control_distances(spec: Dictionary) -> Array[float]:
	var half := float(spec.width)*0.5
	return [
		0.0,
		half*float(spec.deep_shoulder_fraction),
		half*float(spec.mid_fraction),
		half,
		half+float(spec.crest_width),
		half+float(spec.bank_width)
	]

static func cross_section_height(spec: Dictionary, distance_from_center: float) -> float:
	var d := absf(distance_from_center)
	var half := float(spec.width)*0.5
	var points: Array[Vector2] = [
		Vector2(0.0,float(spec.bed_center_y)),
		Vector2(half*float(spec.deep_shoulder_fraction),float(spec.deep_shoulder_y)),
		Vector2(half*float(spec.mid_fraction),float(spec.mid_bed_y)),
		Vector2(half,float(spec.shore_bed_y)),
		Vector2(half+float(spec.crest_width),0.10),
		Vector2(half+float(spec.bank_width),0.0)
	]
	if d >= points.back().x: return 0.0
	for i in range(points.size()-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		if d <= b.x:
			var u := 0.0 if is_equal_approx(a.x,b.x) else (d-a.x)/(b.x-a.x)
			return lerpf(a.y,b.y,clampf(u,0.0,1.0))
	return 0.0

func corridor_halfwidth(spec: Dictionary, margin: float=0.0) -> float:
	return float(spec.width)*0.5+float(spec.bank_width)+margin

func spec_at(x: float, z: float, margin: float=0.0) -> Dictionary:
	for spec: Dictionary in specs:
		if z < float(spec.z_min) or z > float(spec.z_max): continue
		if absf(x-float(spec.x)) <= corridor_halfwidth(spec,margin): return spec
	return {}

func water_spec_at(x: float, z: float) -> Dictionary:
	for spec: Dictionary in specs:
		if z < float(spec.z_min) or z > float(spec.z_max): continue
		if absf(x-float(spec.x)) <= float(spec.width)*0.5: return spec
	return {}

func find_spec(id: String) -> Dictionary:
	for spec: Dictionary in specs:
		if String(spec.id)==id: return spec
	return {}

func terrain_height(x: float, z: float) -> float:
	var spec := spec_at(x,z)
	if spec.is_empty(): return 0.0
	return cross_section_height(spec,x-float(spec.x))

func water_depth(x: float, z: float) -> float:
	var spec := water_spec_at(x,z)
	if spec.is_empty(): return 0.0
	return maxf(0.0,float(spec.water_y)-cross_section_height(spec,x-float(spec.x)))

func overhead_y(x: float, z: float) -> float:
	var best := INF
	for spec: Dictionary in specs:
		for row: Dictionary in spec.get("overhead_obstructions",[]):
			if x<float(row.x_min) or x>float(row.x_max) or z<float(row.z_min) or z>float(row.z_max): continue
			best=minf(best,float(row.y))
	return best

func sample_water(pos: Vector3) -> Dictionary:
	var spec := spec_at(pos.x,pos.z)
	if spec.is_empty():
		return {"volume_id":"","water_y":0.0,"bed_y":0.0,"depth":0.0,"current":Vector2.ZERO,"bank_distance":INF,"in_volume":false,"overhead_y":INF,"exit_candidate":{}}
	var dx := absf(pos.x-float(spec.x))
	var half := float(spec.width)*0.5
	var bed := cross_section_height(spec,pos.x-float(spec.x))
	var inside := pos.z>=float(spec.z_min) and pos.z<=float(spec.z_max) and dx<=half
	var depth := maxf(0.0,float(spec.water_y)-bed) if inside else 0.0
	return {
		"volume_id":String(spec.id),
		"water_y":float(spec.water_y),
		"bed_y":bed,
		"depth":depth,
		"current":spec.current,
		"bank_distance":dx-half,
		"in_volume":inside,
		"overhead_y":overhead_y(pos.x,pos.z),
		"exit_candidate":nearest_exit(pos,1.45)
	}

func nearest_exit(pos: Vector3, radius: float) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	for spec: Dictionary in specs:
		for exit: Dictionary in spec.get("exits",[]):
			var anchor: Vector3 = exit.get("approach",exit.position)
			var d := Vector2(pos.x-anchor.x,pos.z-anchor.z).length()
			if d<best_distance:
				best_distance=d
				best=exit
	if best.is_empty() or best_distance>radius: return {}
	var out := best.duplicate(true)
	out["distance"]=best_distance
	return out

func register_exit(volume_id: String, exit: Dictionary) -> void:
	var spec := find_spec(volume_id)
	if spec.is_empty(): return
	var id := String(exit.get("id",""))
	for old: Dictionary in spec.exits:
		if String(old.get("id",""))==id: return
	exit["volume_id"]=volume_id
	spec.exits.append(exit)

func register_overhead(volume_id: String, row: Dictionary) -> void:
	var spec := find_spec(volume_id)
	if spec.is_empty(): return
	var id := String(row.get("id",""))
	for old: Dictionary in spec.overhead_obstructions:
		if String(old.get("id",""))==id: return
	spec.overhead_obstructions.append(row)

static func dive_window(bed_y: float, water_y: float, underside_y: float, whole_capsule: bool=false) -> Dictionary:
	var floor_origin := bed_y-CAPSULE_BOTTOM_OFFSET
	var water_limit := water_y-(CAPSULE_TOP_OFFSET if whole_capsule else CAMERA_HEIGHT)
	var ceiling_origin := minf(underside_y-CAPSULE_TOP_OFFSET,water_limit)
	return {"min_y":floor_origin,"max_y":ceiling_origin,"width":ceiling_origin-floor_origin}

func surface_swim_clear(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(2,ceili(a.distance_to(b)/0.5))
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		var sample := sample_water(Vector3(p.x,0.0,p.y))
		if not bool(sample.in_volume) or float(sample.depth)<SWIM_DEPTH: return false
		var overhead := float(sample.overhead_y)
		if overhead<float(sample.water_y)+SURFACE_CLEARANCE: return false
	return true

func dive_passage_clear(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(2,ceili(a.distance_to(b)/0.5))
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		var sample := sample_water(Vector3(p.x,0.0,p.y))
		if not bool(sample.in_volume) or float(sample.depth)<SWIM_DEPTH: return false
		var overhead := float(sample.overhead_y)
		if overhead==INF: continue
		var window := dive_window(float(sample.bed_y),float(sample.water_y),overhead)
		if float(window.width)<=0.02: return false
	return true

func _deep_approach_x(spec: Dictionary, deck_x: float) -> float:
	# Boardwalks sit on the crest outside the nominal shoreline. Their exit
	# trigger therefore uses a separate water-side anchor in genuinely swimmable
	# water; `position`/`stand_position` remain on the physical deck.
	var center := float(spec.x)
	var half := float(spec.width)*.5
	var side := signf(deck_x-center)
	for i in 400:
		var dx := half*(1.0-float(i)/400.0)
		if float(spec.water_y)-cross_section_height(spec,dx)>=1.15:
			return center+side*dx
	return center+side*half*.5

func _author_east_decks() -> void:
	var spec := find_spec("east_canal")
	if spec.is_empty(): return
	for z: float in [-122.0,104.0]:
		spec.overhead_obstructions.append({"id":"east_crossing_"+str(int(z)),"x_min":138.5,"x_max":156.0,"z_min":z-1.45,"z_max":z+1.45,"y":0.0})
		for x: float in [139.05,155.95]:
			var side := signf(x-float(spec.x))
			var approach_x := _deep_approach_x(spec,x)
			spec.exits.append({
				"id":"east_deck_%d_%d"%[int(z),int(x*100.0)],
				"kind":"deck",
				"position":Vector3(x,EAST_DECK_TOP,z),
				"stand_position":Vector3(x,EAST_DECK_TOP-CAPSULE_BOTTOM_OFFSET,z),
				"approach":Vector3(approach_x,float(spec.water_y),z),
				"radius":1.15
			})

func _author_boardwalk_exits() -> void:
	var plank_x := {"west_canal":[-50.6,-41.2],"east_canal":[140.6,153.8]}
	var rows: Array[float] = [-47.0,-36.0,-25.0,-18.0,-7.0,4.0,11.0,16.0,23.0,32.0,43.0]
	for spec: Dictionary in specs:
		for x: float in plank_x.get(String(spec.id),[]):
			var side := signf(x-float(spec.x))
			for z: float in rows:
				var ladder := String(spec.id)=="west_canal" and int(z) in [-7,4,11]
				var approach_x := _deep_approach_x(spec,x)
				spec.exits.append({
					"id":"%s_boardwalk_%d_%d"%[String(spec.id),int(round(x*10.0)),int(z)],
					"kind":"ladder" if ladder else "deck",
					"position":Vector3(x,BOARDWALK_TOP,z),
					"stand_position":Vector3(x,BOARDWALK_TOP-CAPSULE_BOTTOM_OFFSET,z),
					"approach":Vector3(approach_x,float(spec.water_y),z),
					"radius":1.15
				})
