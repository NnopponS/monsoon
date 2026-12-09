extends Node3D
## Moonlit floodplain. Geometry, signs and scenery are original, generated locally.
## Canal corridors are carved from the canonical waterway cross-section; dry land,
## decks, hulls and banks are real collision while the shader surface stays visual.
const INTERIORS := preload("res://src/world/district_interiors.gd")
const DISTRICT_DETAILS := preload("res://src/world/district_detail.gd")
const VERGE := preload("res://src/world/monsoon_verge.gd")
const FLOODWORKS := preload("res://src/world/floodworks.gd")
const LANDING_SERVICES := preload("res://src/world/landing_services.gd")
const MALI_SHOP_SET := preload("res://src/world/mali_shop_set.gd")
const MARKET_RUNOFF := preload("res://src/world/market_runoff.gd")
const STREET := preload("res://src/world/street_art.gd")
const STAGE_LAYOUT := preload("res://src/core/areas.gd")
const WATERWAYS := preload("res://src/systems/waterways.gd")
const SITE_CLEARANCE := 22.5 # 14 m clear footprint plus bent trunk and full leaflet reach
const HALF := 200.0
const ZONES := [Vector2(0,0), Vector2(-85,-85), Vector2(85,-95), Vector2(-95,80), Vector2(95,95), Vector2(0,-155)]
# Legacy consumers read these x/width pairs directly; the canonical specs own
# every other water property and project the same centerlines/widths.
const CANALS := WATERWAYS.LEGACY_CANALS
const SOIL := Color("#34504c")
const ROAD := Color("#70665a")
const WOOD := Color("#794e34")
const DARKWOOD := Color("#51342e")
const LIGHTWOOD := Color("#bf9161")
const TILE := Color("#af523c")
const INK := Color("#273941")
const MINT := Color("#7bcab8")
const GOLD := Color("#e3b85d")
const LAMP := Color("#ffcc77")
const RED := Color("#b45a54")
const WATER := Color("#286769")
const WARM := Color("#fde2ac")
# Each material cell lives in a single repeatable painted atlas. Terrain,
# buildings and foliage still share one draw; only unshaded lamps draw apart.
enum SurfaceSkin { PLASTER, TEAK, TILEWORK, ASPHALT, RIVER, TURF, LEAF, TIN }
const PAINT_SHADER := preload("res://assets/world/valley_surfaces.gdshader")
const PAINT_ATLAS := preload("res://assets/world/valley_surfaces.jpg")
const SKIN_SCALE := [.87, .57, .64, .54, .50, .57, .64, .81]
const SURFACE_CHANNELS := preload("res://assets/world/ultra-world-surface.webp")
var street_structures: Array[Vector2] = []
var skin: int = SurfaceSkin.PLASTER
var st := SurfaceTool.new()
var glow := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var blockers := StaticBody3D.new()
var built := false
var roads: Array = []
var waterways := WATERWAYS.new()
var market_runoff:Node3D
var independent_shells: Array[Dictionary] = []
var _st_dirty := false
var _glow_dirty := false
var _mesh_part := 0
var _paint_material: ShaderMaterial
var surface_detail := true
var _glow_material: StandardMaterial3D

func painted_mesh_faces() -> PackedVector3Array:
	# Geometry-level view of the village batch across every committed slice.
	# Tests and tools read this rather than coupling to how the mesh is partitioned.
	var all := PackedVector3Array()
	for kid in get_children():
		if kid is MeshInstance3D and String(kid.name).begins_with("PaintedVillage") and kid.mesh != null:
			all.append_array(kid.mesh.get_faces())
	return all

func build_world() -> void:
	# Synchronous path for headless tooling and native tests. The browser boot
	# drives the same units through build_steps() across several frames.
	for step in build_steps():
		step.call()

func build_steps() -> Array[Callable]:
	# Ordered construction units. Mesh flushes commit the accumulated village
	# in slices so a staged boot can show progress and the renderer can cull
	# districts outside the view. Order is load-bearing: later districts use
	# roads and zone data from earlier ones, so rearranging is not free.
	if built: return []
	built = true
	rng.seed = 4179
	blockers.name = "GroundAndBuildings"
	add_child(blockers)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	return [
		_environment, _ground, _water_terrain, _route_network, _flush_meshes,
		_harbour, _market, _flush_meshes,
		_school, _pump_station, _flush_meshes,
		_radio, _finale, _flush_meshes,
		_hinterland, _composed_neighborhoods, _signal_fittings, _contoured_verges, _flush_meshes,
		func(): FLOODWORKS.street(self),
		func(): LANDING_SERVICES.build(self),
		func(): MALI_SHOP_SET.build(self),
		func(): FLOODWORKS.pump(self),
		_build_runoff, _flush_meshes,
		_build_street_art, _build_district_details, _build_verge, _build_meadow,
		func(): _flush_meshes(true)
	]

func _build_runoff() -> void:
	market_runoff=MARKET_RUNOFF.new()
	add_child(market_runoff)
	market_runoff.build(self)

func _build_street_art() -> void:
	var street:=STREET.new()
	add_child(street)
	street.build()

func _build_district_details() -> void:
	var details:=DISTRICT_DETAILS.new()
	add_child(details)
	details.build()

func _build_verge() -> void:
	var verge:=VERGE.new()
	add_child(verge)
	verge.build(self)

func _build_meadow() -> void:
	var meadow:=preload("res://src/world/monsoon_meadow.gd").new()
	add_child(meadow)
	meadow.build(self)

func _flush_meshes(final: bool=false) -> void:
	# Commits whatever the accumulated SurfaceTools hold and reopens them for
	# the next slice. Empty slices cost nothing.
	if _st_dirty or final:
		_finish_mesh(st, false, "PaintedVillage")
		_st_dirty = false
	if _glow_dirty or final:
		_finish_mesh(glow, true, "LitWindowsAndLanterns")
		_glow_dirty = false
	if not final:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		glow.begin(Mesh.PRIMITIVE_TRIANGLES)

func set_market_restored(done:bool,reduced_motion:bool=false)->void:
	if is_instance_valid(market_runoff): market_runoff.set_restored(done,reduced_motion)

func set_detail_density(value:float) -> void:
	surface_detail=value>=.55
	if is_instance_valid(_paint_material): _paint_material.set_shader_parameter("use_surface_channels",surface_detail)
	var tableaux:=get_node_or_null("DistrictTableaux")
	if is_instance_valid(tableaux) and tableaux.has_method("set_detail_density"): tableaux.set_detail_density(value)

func _finish_mesh(tool: SurfaceTool, emissive: bool, title: String) -> void:
	if emissive:
		if _glow_material == null:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.roughness = 0.92
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_glow_material = mat
		tool.set_material(_glow_material)
	else:
		if _paint_material == null:
			var painted := ShaderMaterial.new()
			painted.shader = PAINT_SHADER
			painted.set_shader_parameter("painted_atlas", PAINT_ATLAS)
			painted.set_shader_parameter("surface_channels", SURFACE_CHANNELS)
			painted.set_shader_parameter("use_surface_channels", surface_detail)
			painted.set_shader_parameter("river_plates", load("res://assets/world/river-plates.jpg"))
			_paint_material = painted
		tool.set_material(_paint_material)
	var packed := tool.commit()
	if packed == null: return
	var visible_mesh := MeshInstance3D.new()
	_mesh_part += 1
	visible_mesh.name = title if _mesh_part == 1 else title+str(_mesh_part)
	visible_mesh.mesh = packed
	visible_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visible_mesh)

func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color,lit: bool=false) -> void:
	var tool := glow if lit else st
	if lit: _glow_dirty = true
	else: _st_dirty = true
	var norm := (b-a).cross(c-a).normalized()
	if norm.length_squared() < 0.5: return
	var ay := absf(norm.y)
	var ax := absf(norm.x)
	var az := absf(norm.z)
	var meter: float = SKIN_SCALE[skin]
	var atlas_cell := Vector2(skin%4, 1 if skin>=4 else 0)
	for p: Vector3 in [a,c,b]:
		if not lit:
			# Roof tiles run downslope, rather than mirroring across the ridge.
			var uv := Vector2(p.x, p.z)
			if skin==SurfaceSkin.TILEWORK:
				uv = Vector2(p.x, -p.z if norm.z>0.0 else p.z)
			elif ay < maxf(ax,az):
				uv = Vector2(p.z if ax>az else p.x, -p.y)
			tool.set_uv(uv*meter)
			tool.set_uv2(atlas_cell)
		tool.set_normal(norm)
		tool.set_color(col)
		tool.add_vertex(p)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,lit: bool=false) -> void:
	_tri(a,b,c,col,lit)
	_tri(a,c,d,col,lit)

func _box(p: Vector3,size: Vector3,col: Color,yaw: float=0.0,lit: bool=false) -> void:
	var h := size * .5
	var pts: Array[Vector3] = []
	for v: Vector3 in [Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(-h.x,h.y,-h.z),Vector3(-h.x,-h.y,h.z),Vector3(h.x,-h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z)]:
		pts.append(p + v.rotated(Vector3.UP,yaw))
	for f: Array in [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]]:
		_quad(pts[f[0]],pts[f[1]],pts[f[2]],pts[f[3]],col,lit)

func _frustum(base: Vector3,top: Vector3,r0: float,r1: float,col: Color,sides: int=7,lit: bool=false) -> void:
	var axis := (top-base).normalized()
	var ref := Vector3.FORWARD if absf(axis.dot(Vector3.UP)) > .85 else Vector3.UP
	var u := ref.cross(axis).normalized()
	var v := axis.cross(u).normalized()
	for i in sides:
		var a := TAU*i/sides
		var b := TAU*(i+1)/sides
		var da := cos(a)*u+sin(a)*v
		var db := cos(b)*u+sin(b)*v
		var aa := base+da*r0
		var bb := base+db*r0
		var cc := top+db*r1
		var dd := top+da*r1
		_quad(aa,bb,cc,dd,col,lit)
		_tri(top,dd,cc,col,lit)
		_tri(base,bb,aa,col,lit)

func _beam(a: Vector3,b: Vector3,r: float,col: Color,lit: bool=false) -> void:
	_frustum(a,b,r,r,col,4,lit)

func _collider(p: Vector3,size: Vector3,yaw: float=0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = p
	col.rotation.y = yaw
	blockers.add_child(col)

func _flat(x: float,z: float,w: float,d: float,col: Color,y: float=0.025) -> void:
	var a := Vector3(x-w/2,y,z-d/2)
	_quad(a,a+Vector3(0,0,d),a+Vector3(w,0,d),a+Vector3(w,0,0),col)

func _path(a: Vector2,b: Vector2,w: float,col: Color,y: float) -> void:
	var side := (b-a).normalized().orthogonal()*(w/2)
	var p := Vector3(a.x,y,a.y)
	var q := Vector3(b.x,y,b.y)
	var v := Vector3(side.x,0,side.y)
	_quad(p-v,q-v,q+v,p+v,col)

func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#1d2949")
	sky_mat.sky_horizon_color = Color("#8b7786")
	sky_mat.ground_horizon_color = Color("#8b7786")
	sky_mat.ground_bottom_color = Color("#273f42")
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b7c3d9")
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color("#767481")
	env.fog_density = .00165
	var e := WorldEnvironment.new()
	e.environment = env
	add_child(e)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#e2d8ca")
	moon.light_energy = 1.04
	moon.rotation_degrees = Vector3(-48,-36,0)
	moon.shadow_enabled = false
	add_child(moon)

func _canal_cuts() -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	for spec: Dictionary in waterways.specs:
		var reach := float(spec.width)*.5+float(spec.bank_width)
		cuts.append(Vector2(float(spec.x)-reach,float(spec.x)+reach))
	cuts.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.x<b.x)
	return cuts

func _land_intervals(extent: float) -> Array[Vector2]:
	# The carved strip owns the exact outer-bank line. Flat land overlaps it by
	# six centimetres so downward queries never find a razor seam at the join.
	var out: Array[Vector2] = []
	var left := -extent
	for cut: Vector2 in _canal_cuts():
		out.append(Vector2(left,cut.x+.06))
		left=cut.y-.06
	out.append(Vector2(left,extent))
	return out.filter(func(span: Vector2) -> bool: return span.y-span.x>.01)

func _ground() -> void:
	skin = SurfaceSkin.TURF
	for span: Vector2 in _land_intervals(220.0):
		_flat((span.x+span.y)*.5,0,span.y-span.x,440,SOIL,-.006)
	for cut: Vector2 in _canal_cuts():
		for zside: float in [-1.0,1.0]:
			var z0 := 200.0*zside
			var z1 := 220.0*zside
			_flat((cut.x+cut.y)*.5,(z0+z1)*.5,cut.y-cut.x,absf(z1-z0),SOIL,-.006)
	for span: Vector2 in _land_intervals(210.0):
		_collider(Vector3((span.x+span.y)*.5,-.75,0),Vector3(span.y-span.x,1.5,420))
	for cut: Vector2 in _canal_cuts():
		for zside: float in [-1.0,1.0]:
			var z0 := 200.0*zside
			var z1 := 210.0*zside
			_collider(Vector3((cut.x+cut.y)*.5,-.75,(z0+z1)*.5),Vector3(cut.y-cut.x,1.5,absf(z1-z0)))
	for side in [-1,1]:
		_collider(Vector3(side*201,2,0),Vector3(2,7,402))
		_collider(Vector3(0,2,side*201),Vector3(402,7,2))
	_karst_backdrop()

func _canal_offsets(spec: Dictionary) -> Array[float]:
	var distances := WATERWAYS.control_distances(spec)
	var offsets: Array[float] = []
	for i in range(distances.size()-1,0,-1): offsets.append(-distances[i])
	offsets.append(0.0)
	for i in range(1,distances.size()): offsets.append(distances[i])
	return offsets

func _water_terrain() -> void:
	# Low-triangle extruded cross-sections. Collision chunks are short along z
	# for broadphase/raycast precision, while every vertex height comes from the
	# same sampler used by movement, placement and tests.
	var prior_skin := skin
	for spec: Dictionary in waterways.specs:
		var offsets := _canal_offsets(spec)
		var chunk := 16.0
		var z := float(spec.z_min)
		var part := 0
		while z<float(spec.z_max)-.001:
			var z1 := minf(z+chunk,float(spec.z_max))
			var faces := PackedVector3Array()
			for i in range(offsets.size()-1):
				var o0: float = offsets[i]
				var o1: float = offsets[i+1]
				var x0 := float(spec.x)+o0
				var x1 := float(spec.x)+o1
				var y00 := WATERWAYS.cross_section_height(spec,o0)
				var y01 := WATERWAYS.cross_section_height(spec,o1)
				var a := Vector3(x0,y00,z)
				var b := Vector3(x0,y00,z1)
				var c := Vector3(x1,y01,z1)
				var d := Vector3(x1,y01,z)
				faces.append_array(PackedVector3Array([a,c,b,a,d,c]))
				var middle := (absf(o0)+absf(o1))*.5
				var half := float(spec.width)*.5
				var bed := WATERWAYS.cross_section_height(spec,(o0+o1)*.5)
				if middle<=half:
					skin=SurfaceSkin.RIVER
					var depth := maxf(0.0,float(spec.water_y)-bed)
					var tone := WATER.darkened(clampf(depth/2.35,0.0,1.0)*.36)
					_quad(a,b,c,d,tone)
				else:
					skin=SurfaceSkin.TURF
					var bank_tone := Color("#737353") if middle<half+float(spec.crest_width) else SOIL.lightened(.035)
					_quad(a,b,c,d,bank_tone)
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			var col := CollisionShape3D.new()
			col.name="CanalBed_%s_%02d"%[String(spec.id),part]
			col.shape=shape
			blockers.add_child(col)
			part+=1
			z=z1
	skin=prior_skin

func _karst_backdrop() -> void:
	# The floodplain is enclosed visually by separate ranges, not a polygon
	# cone curtain. Tall western limestone above the pump and an east-facing
	# saddle above the ferry are independently authored. No collision needed
	# here: ridge tops lie beyond the existing playable envelope.
	skin=SurfaceSkin.PLASTER
	var profiles := [
		[29.,48.,54.,78.,62.,48.,73.,32.,64.,53.,81.,60.,41.,69.,34.,32.],
		[27.,42.,35.,57.,29.,25.,43.,32.,49.,23.,34.,35.,46.,24.,42.,30.],
		[18.,16.,22.,12.,22.,34.,24.,28.,15.,27.,15.,24.,19.,13.,11.,20.]
	]
	var heights := [1.07,1.14,.98]
	var masses := [Color("#57627a"),Color("#47596a"),Color("#364d4c")]
	var foots := [.91,.91,.94]
	for tier in 3:
		var r:=float([358.,326.,293.][tier])
		var profile:Array=profiles[tier]
		var ridge:Array[Vector3]=[]
		var base_col:Color=masses[tier]
		for tick in 289:
			var angle:=float(tick)*TAU/288.0
			var band:=float(tick)*16./288.
			var i:=int(floorf(band))%16
			var u:=fposmod(band,1.)
			# Catmull-Rom offset avoids triangle peaks. Mixed wavelength
			# irregularity reads as individually eroded limestone shoulders.
			var broad:=cubic_interpolate(float(profile[i]),float(profile[(i+1)%16]),float(profile[(i+15)%16]),float(profile[(i+2)%16]),u)
			var cleft:=maxf(0.0,cos(angle*13.0+.27*tier))
			var y:=broad*float(heights[tier])+4.1*sin(angle*7.0+.6*tier)-6.7*pow(cleft,7.)
			y+=1.48*sin(angle*31.0+.36*tier)+.60*cos(angle*75.0-.42*tier)+.30*sin(angle*97.0)
			var rr:=r+(sin(angle*9.0+.46*tier)*5.9+sin(angle*17.0)*.67)
			ridge.append(Vector3(cos(angle)*rr,maxf(9.,y),sin(angle)*rr))
		for i in range(ridge.size()-1):
			var p:=ridge[i];var q:=ridge[i+1]
			var bevel:=.945+.014*sin(i*.112+tier)
			var after:=.945+.014*sin((i+1)*.112+tier)
			var cliff_p:=Vector3(p.x*bevel,p.y*(.58+.11*sin(i*.072)),p.z*bevel)
			var cliff_q:=Vector3(q.x*after,q.y*(.58+.11*sin((i+1)*.072)),q.z*after)
			var foot:=float(foots[tier])
			var land_p:=Vector3(p.x*foot,-7.0,p.z*foot)
			var land_q:=Vector3(q.x*foot,-7.0,q.z*foot)
			var strata:=.024*sin(i*.143)+.039*sin(i*.091+.6*tier)
			_quad(land_p,land_q,cliff_q,cliff_p,base_col.darkened(.14+strata))
			_quad(cliff_p,cliff_q,q,p,base_col.lightened(.035+strata))

func _canal_paint_gaps(a: Vector2,b: Vector2) -> Array[Vector2]:
	var gaps: Array[Vector2] = []
	var dx := b.x-a.x
	if absf(dx)<.001: return gaps
	for spec: Dictionary in waterways.specs:
		var x := float(spec.x)
		if (a.x-x)*(b.x-x)>=0.0: continue
		var reach := float(spec.width)*.5+1.15
		var t0 := (x-reach-a.x)/dx
		var t1 := (x+reach-a.x)/dx
		if t0>t1:
			var swap := t0;t0=t1;t1=swap
		t0=clampf(t0,0.0,1.0);t1=clampf(t1,0.0,1.0)
		if t1-t0>.001: gaps.append(Vector2(t0,t1))
	gaps.sort_custom(func(left: Vector2,right: Vector2) -> bool: return left.x<right.x)
	return gaps

func _path_canal_safe(a: Vector2,b: Vector2,width: float,col: Color,y: float) -> void:
	var cursor := 0.0
	for gap: Vector2 in _canal_paint_gaps(a,b):
		if gap.x>cursor+.001:
			var u0 := a.lerp(b,cursor)
			var u1 := a.lerp(b,gap.x)
			if u0.distance_to(u1)>.03: _path(u0,u1,width,col,y)
		cursor=maxf(cursor,gap.y)
	if cursor<.999:
		var u0 := a.lerp(b,cursor)
		if u0.distance_to(b)>.03: _path(u0,b,width,col,y)

func _in_canal_paint_gap(a: Vector2,b: Vector2,p: Vector2) -> bool:
	var length2 := a.distance_squared_to(b)
	if length2<.001: return false
	var t := (p-a).dot(b-a)/length2
	for gap: Vector2 in _canal_paint_gaps(a,b):
		if t>=gap.x-.01 and t<=gap.y+.01: return true
	return false

func _add_road(a: Vector2,b: Vector2,w: float,primary: bool) -> void:
	roads.append([a,b,w,primary])
	skin = SurfaceSkin.ASPHALT
	_path_canal_safe(a,b,w+.72,Color("#666953"),.033)
	_path_canal_safe(a,b,w,ROAD if primary else Color("#68604c"),.039)
	var segments := int(a.distance_to(b)/10.0)
	for i in range(1,segments):
		var t := float(i)/segments
		var p := a.lerp(b,t)
		var dir := (b-a).normalized()
		var side := dir.orthogonal()
		# A chalk seam with a three-point irregular repair; beside the grade a
		# catchpit has an actual frame and six visible iron slots.
		var in_water_gap := _in_canal_paint_gap(a,b,p)
		if i%2==1 and not in_water_gap:
			var q := p-side*w*.27
			_path(q,q+side*.85+dir*.14,.042,Color("#4b514e"),.047)
			_path(q+side*.85+dir*.14,q+side*1.62-dir*.09,.046,Color("#4b514e"),.047)
		if primary and i%3==0 and not in_water_gap:
			var edge := p-side*(w*.5-.28)
			_path(edge-dir*.58,edge+dir*.58,.55,Color("#343e3e"),.05)
			for k in 6:
				var slot := edge+dir*(k-2.5)*.16
				_path(slot-side*.22,slot+side*.22,.055,Color("#a29d87"),.055)
			# Broken glancing highlight along the shallow stone gutter, never
			# a long white painted lane stripe.
			_path(edge+dir*.88,edge+dir*2.35,.11,Color("#92978b"),.0475)
	skin = SurfaceSkin.TEAK
	# Low crossings over water: a real thin deck, underside y=0, with rail
	# blockers. The opening beneath is a deliberate dive gate, never a curtain.
	for spec: Dictionary in waterways.specs:
		var x := float(spec.x)
		if (a.x-x)*(b.x-x)<0:
			var p := a.lerp(b,(x-a.x)/(b.x-a.x))
			var axis := (b-a).normalized()
			var crosswide := (float(spec.width)*.5+1.15)/maxf(.25,absf(axis.x))
			var reach := maxi(1,ceili(crosswide))
			var deck_half := float(reach)+.49
			var deck_width := w+.6
			for j in range(-reach,reach+1):
				var v := p+axis*j
				_path(v-axis*.49,v+axis*.49,deck_width,WOOD.lightened(float(posmod(j,3))*.06),WATERWAYS.CROSSING_TOP)
			var yaw := atan2(-axis.y,axis.x)
			_collider(Vector3(p.x,WATERWAYS.CROSSING_TOP*.5,p.y),Vector3(deck_half*2.0,WATERWAYS.CROSSING_TOP,deck_width),yaw)
			var end_a := p-axis*deck_half
			var end_b := p+axis*deck_half
			var lateral := axis.orthogonal()*(deck_width*.5)
			var minx := minf(minf(end_a.x+lateral.x,end_a.x-lateral.x),minf(end_b.x+lateral.x,end_b.x-lateral.x))-.05
			var maxx := maxf(maxf(end_a.x+lateral.x,end_a.x-lateral.x),maxf(end_b.x+lateral.x,end_b.x-lateral.x))+.05
			var minz := minf(minf(end_a.y+lateral.y,end_a.y-lateral.y),minf(end_b.y+lateral.y,end_b.y-lateral.y))-.05
			var maxz := maxf(maxf(end_a.y+lateral.y,end_a.y-lateral.y),maxf(end_b.y+lateral.y,end_b.y-lateral.y))+.05
			waterways.register_overhead(String(spec.id),{"id":"road_deck_"+str(roads.size()),"x_min":minx,"x_max":maxx,"z_min":minz,"z_max":maxz,"y":0.0})
			for end_sign: float in [-1.0,1.0]:
				var end_point := p+axis*deck_half*end_sign
				var approach := end_point-axis*(end_sign*.72)
				waterways.register_exit(String(spec.id),{
					"id":"road_deck_%d_%d"%[roads.size(),int(end_sign)],
					"kind":"deck",
					"position":Vector3(end_point.x,WATERWAYS.CROSSING_TOP,end_point.y),
					"stand_position":Vector3(end_point.x,WATERWAYS.CROSSING_TOP-WATERWAYS.CAPSULE_BOTTOM_OFFSET,end_point.y),
					"approach":Vector3(approach.x,float(spec.water_y),approach.y),
					"radius":1.15
				})
			for sign_i in [-1,1]:
				var l: Vector2 = axis.orthogonal()*(w*.5+.42)*sign_i
				var start: Vector2 = p-axis*deck_half+l
				var end: Vector2 = p+axis*deck_half+l
				var s := Vector3(start.x,0,start.y)
				var e := Vector3(end.x,0,end.y)
				_beam(s+Vector3.UP*.85,e+Vector3.UP*.85,.11,LIGHTWOOD)
				var rail_center := (s+e)*.5
				_collider(Vector3(rail_center.x,.51,rail_center.z),Vector3(deck_half*2.0,1.02,.14),yaw)
				for k in 4:
					var v := s.lerp(e,k/3.0)
					_box(v+Vector3.UP*.52,Vector3(.32,1.04,.32),DARKWOOD)

func _link_lane(points: Array, width: float, primary: bool=false) -> void:
	for i in range(points.size()-1): _add_road(points[i],points[i+1],width,primary)
	# Fill the sliver between adjoining straight sections without widening the lane.
	skin = SurfaceSkin.ASPHALT
	for i in range(1,points.size()-1):
		var pt: Vector2 = points[i]
		_road_joint(pt,width,Color("#68604c") if not primary else ROAD)

func _road_joint(p: Vector2,w: float,col: Color) -> void:
	var center:=Vector3(p.x,.0394,p.y)
	for i in 12:
		var a:=TAU*i/12.0
		var b:=TAU*(i+1)/12.0
		_tri(center,center+Vector3(cos(a),0,sin(a))*w*.5,center+Vector3(cos(b),0,sin(b))*w*.5,col)

func _route_network() -> void:
	# One legible village street from arrival; separate north and south
	# junctions replace the six-way asphalt intersection around the shelter.
	_link_lane([Vector2(0,27),Vector2.ZERO,Vector2(0,-46),Vector2(-6,-68),Vector2(-7,-103),Vector2(0,-155)],4.8,true)
	_link_lane([Vector2(0,-46),Vector2(-18,-54),Vector2(-36,-53),Vector2(-55,-53),Vector2(-73,-62),ZONES[1]],3.2)
	_link_lane([Vector2(-7,-103),Vector2(21,-109),Vector2(54,-106),Vector2(68,-100),ZONES[2]],3.2)
	_link_lane([Vector2(0,27),Vector2(-20,36),Vector2(-35,58),Vector2(-56,58),Vector2(-78,64),ZONES[3]],3.15)
	_link_lane([Vector2(0,27),Vector2(24,30),Vector2(48,46),Vector2(73,69),ZONES[4]],3.15)
	# Outer levee footpath between market and pump, on the same bank.
	_link_lane([ZONES[1],Vector2(-102,-62),Vector2(-108,-17),Vector2(-109,33),Vector2(-103,65),ZONES[3]],2.3)
	# Purpose-built forecourts. Narrow entrances meet the roads rather than
	# painting the same giant outlined box beneath every landmark.
	for i in ZONES.size():
		var z: Vector2 = ZONES[i]
		var apron: Vector2 = [Vector2(7.5,6),Vector2(15,12),Vector2(13,12),Vector2(10,8),Vector2(10,10),Vector2(13,10)][i]
		var base: Color = [Color("#6e6858"),Color("#816b52"),Color("#77766a"),Color("#63685b"),Color("#686960"),Color("#746c59")][i]
		_flat(z.x,z.y,apron.x,apron.y,base,.042)
	_school_records_walk()
	preload("res://src/world/school_grounds.gd").build(self)

# A small public school would pour the court walkway in bays. The edges
# miter around the corner: no stacked road rectangles or raised invisible
# steps, and the field atlas receives precisely the same three centre lines.
func _school_records_walk() -> void:
	var prior_skin:=skin
	var porch:=INTERIORS.entrance_stand("annex")
	var pts:Array[Vector2]=[ZONES[2],Vector2(95.5,-95),Vector2(98.5,-98),Vector2(porch.x,porch.z)]
	var edges:Array[Vector2]=[]
	const WIDTH:=2.30
	for i in pts.size():
		var incoming:Vector2=(pts[i]-pts[i-1]).normalized() if i>0 else pts[0].direction_to(pts[1])
		var outgoing:Vector2=pts[i].direction_to(pts[i+1]) if i+1<pts.size() else incoming
		var bisector:Vector2=(incoming.orthogonal()+outgoing.orthogonal()).normalized()
		edges.append(bisector*(WIDTH*.5)/bisector.dot(incoming.orthogonal()))
	skin=SurfaceSkin.ASPHALT
	for i in range(pts.size()-1):
		var a:=pts[i];var b:=pts[i+1]
		roads.append([a,b,WIDTH,false])
		var bays:=maxi(1,ceili(a.distance_to(b)/1.48))
		for j in bays:
			var u:=float(j)/bays;var v:=float(j+1)/bays
			var la:Vector2=(a-edges[i]).lerp(b-edges[i+1],u)
			var lb:Vector2=(a-edges[i]).lerp(b-edges[i+1],v)
			var ra:Vector2=(a+edges[i]).lerp(b+edges[i+1],u)
			var rb:Vector2=(a+edges[i]).lerp(b+edges[i+1],v)
			var tone:=Color("#a49e89").darkened(.027*posmod(i+j,4))
			_quad(Vector3(la.x,.059,la.y),Vector3(lb.x,.059,lb.y),Vector3(rb.x,.059,rb.y),Vector3(ra.x,.059,ra.y),tone)
			if i+j!=0:_path(ra,la,.021,Color("#635f55"),.061)
	# Enamel wayboard on two creosoted posts beside (not in) the walk.
	# It faces approaching pupils. A bent arrow painted on the plate points
	# along the walkway; no HUD or glowing quest symbol is necessary.
	var at:=Vector3(93.4,1.43,-97.19)
	var yaw:=-.67;var basis:=Basis(Vector3.UP,yaw)
	skin=SurfaceSkin.TEAK
	for x:float in [-.76,.76]:
		var post:=at+basis*Vector3(x,-.62,-.050)
		_box(post,Vector3(.097,1.63,.12),DARKWOOD,yaw)
		_collider(post,Vector3(.14,1.63,.15))
	skin=SurfaceSkin.TIN
	_box(at,Vector3(2.11,.63,.065),Color("#344d47"),yaw)
	for y:float in [-.284,.284]:
		_box(at+basis*Vector3(0,y,.039),Vector3(2.01,.018,.009),Color("#d3cbb0"),yaw)
	for x:float in [-.95,.95]:
		_box(at+basis*Vector3(x,0,.040),Vector3(.014,.55,.008),Color("#d3cbb0"),yaw)
	var sign:=Label3D.new()
	sign.name="SchoolRecordsWayboard"
	sign.font=preload("res://assets/NotoSansThai-Regular.ttf")
	sign.text="ห้องทะเบียน";sign.font_size=68;sign.outline_size=0
	sign.pixel_size=.0046;sign.modulate=Color("#f2e9c5")
	sign.shaded=false;sign.double_sided=false;sign.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	sign.position=at+basis*Vector3(-.16,.056,.043);sign.rotation.y=yaw
	add_child(sign)
	var caption:=Label3D.new();caption.name="English"
	caption.text="SCHOOL  RECORDS";caption.font=ThemeDB.fallback_font;caption.font_size=32
	caption.outline_size=0;caption.pixel_size=.00335;caption.modulate=Color("#d0d5b9")
	caption.double_sided=false;caption.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	sign.add_child(caption);caption.position=Vector3(0,-.22,.002)
	# Stencilled arrow, not a Unicode glyph: the waymark works even when
	# the Thai font has no diagonal arrows or the camera is too far to read.
	var arrow:=at+basis*Vector3(.63,.029,.046)
	_beam(arrow+basis*Vector3(-.15,-.06,0),arrow+basis*Vector3(.06,.095,0),.026,WARM)
	_tri(arrow+basis*Vector3(.147,.163,0),arrow+basis*Vector3(-.011,.121,0),arrow+basis*Vector3(.101,-.017,0),WARM)
	skin=prior_skin

func _roof(p: Vector3,w: float,d: float,h: float,col: Color,ornate: bool=false) -> void:
	# Northern Thai two-pitch roofs: eaves, ridge and gable boards are distinct.
	var prev := skin
	skin = SurfaceSkin.TILEWORK
	var a := p+Vector3(-w/2,0,-d/2)
	var b := p+Vector3(w/2,0,-d/2)
	var c := p+Vector3(w/2,0,d/2)
	var e := p+Vector3(-w/2,0,d/2)
	var u := p+Vector3(-w/2,h,0)
	var v := p+Vector3(w/2,h,0)
	_quad(a,u,v,b,col)
	_quad(e,c,v,u,col.darkened(.12))
	skin = SurfaceSkin.TEAK
	_tri(a,e,u,WOOD)
	_tri(c,b,v,WOOD)
	_beam(u,v,.115,GOLD if ornate else DARKWOOD)
	for edge: Array in [[a,b],[e,c],[a,u],[e,u],[b,v],[c,v]]:
		_beam(edge[0],edge[1],.095,GOLD if ornate else LIGHTWOOD)
	# Dark roof soffits have actual depth along the drip line. Sculpted
	# gable bargeboards enclose a radial timber fan with a punched eye.
	for side: float in [-1.0,1.0]:
		var xg := p.x+side*(w*.5+.055)
		var ctr := Vector3(xg,p.y+.12,p.z)
		var crown := ctr+Vector3(0,h*.78,0)
		for j in [-2,-1,0,1,2]:
			var end := ctr+Vector3(0,.12,j*d*.145)
			_beam(crown,end,.06,LIGHTWOOD)
		_frustum(crown+Vector3(side*.012,0,0),crown+Vector3(side*.09,0,0),.18,.14,GOLD.darkened(.13),8)
		var front := p+Vector3(0,-.09,side*d*.5)
		_box(front,Vector3(w,.23,.18),DARKWOOD)
		_box(front+Vector3(0,-.14,side*.035),Vector3(w-.08,.045,.14),GOLD if ornate else LIGHTWOOD.darkened(.18))
	# Raised finials and trailing eave tips for landmark roofs.
	if ornate:
		for s in [-1,1]:
			var peak := p+Vector3(s*w/2,h,0)
			_beam(peak,peak+Vector3(s*.55,.9,0),.17,GOLD)
			_frustum(peak+Vector3(s*.55,.9,0),peak+Vector3(s*.85,1.65,0),.16,0,GOLD,5)
	skin = prev

func _house(x: float,z: float,w: float,d: float,h: float,wall: Color,roof: Color,stilts: bool=false) -> void:
	_record_shell("house",Vector2(x,z),Vector2(w,d),Vector2(w+1.70,d+1.70))
	var prev := skin
	skin = SurfaceSkin.TEAK if stilts else SurfaceSkin.PLASTER
	var floor_height := 1.05 if stilts else .2
	var center := Vector3(x,0,z)
	var top := floor_height+h
	_box(center+Vector3.UP*(floor_height+h/2),Vector3(w,h,d),wall)
	_collider(center+Vector3.UP*top*.5,Vector3(w,top,d))
	skin = SurfaceSkin.TEAK
	_box(center+Vector3.UP*floor_height,Vector3(w+.6,.28,d+.6),WOOD)
	_roof(center+Vector3.UP*top,w+1.5,d+1.5,h*.45,roof)
	# Posts frame each board bay. Chamfered corbels are skinned in section,
	# not an opaque facade decal; negative spaces show through near the eaves.
	for sz: float in [-1.0,1.0]:
		var fascia := center+Vector3(0,top-.21,sz*(d*.5+.09))
		_box(fascia,Vector3(w,.24,.2),DARKWOOD)
		for sx: float in [-1.0,1.0]:
			var post := center+Vector3(sx*(w*.5-.13),floor_height,sz*(d*.5+.075))
			_box(post+Vector3.UP*h*.49,Vector3(.22,h,.22),LIGHTWOOD.darkened(.33))
			_beam(post+Vector3.UP*(h-.75),post+Vector3(-sx*.54,h-.2,0),.077,LIGHTWOOD)
	var n := maxi(2,int(w/3.2))
	for s in [-1,1]:
		for i in n:
			var xx := (i+.5)*w/n-w/2
			var loc := center+Vector3(xx,floor_height+h*.58,s*(d*.5+.04))
			_box(loc,Vector3(w/n*.55,h*.43,.13),DARKWOOD)
			_box(loc+Vector3(0,0,s*.085),Vector3(w/n*.44,h*.34,.06),LAMP.darkened(.17+.14*posmod(i,3)),0,true)
			_box(loc+Vector3(0,0,s*.13),Vector3(.12,h*.38,.09),DARKWOOD)
			var offset := Vector3(0,0,s*.155)
			_box(loc+offset+Vector3.UP*h*.09,Vector3(w/n*.48,.058,.07),DARKWOOD)
			_box(loc+offset-Vector3.UP*h*.22,Vector3(w/n*.62,.13,.21),LIGHTWOOD)
	if w > 6.0:
		# Deep gable lattice and shellac slats, with a continuous dark sill.
		for sz: float in [-1.0,1.0]:
			var front := center+Vector3(0,floor_height+h*.84,sz*(d*.5+.15))
			_box(front,Vector3(w*.92,.21,.12),DARKWOOD)
			for j in range(1,7):
				var lx := (j-3.5)*w*.123
				var a := front+Vector3(lx,-.087,.01*sz)
				_beam(a,a+Vector3(.142,.175,0),.022,WOOD.lightened(.15))
			for i in n:
				var cx := (i+.5)*w/n-w/2
				for sg: float in [-1.0,1.0]:
					var sh := center+Vector3(cx+sg*w/n*.32,floor_height+h*.56,sz*(d*.5+.206))
					_box(sh,Vector3(w/n*.14,h*.35,.078),wall.darkened(.27),sg*sz*.19)
					for j in 5:
						var y := (j-2)*h*.064
						var a := sh+Vector3(-w/n*.052,y,.045*sz).rotated(Vector3.UP,sg*sz*.19)
						var b := sh+Vector3(w/n*.052,y,.045*sz).rotated(Vector3.UP,sg*sz*.19)
						_ribbon(a,b,Vector3.UP*.012,LIGHTWOOD.darkened(.40))
	if stilts:
		for dx in [-1,1]:
			for dz in [-1,1]:
				var footing := center+Vector3(dx*(w*.43),floor_height*.5,dz*(d*.43))
				_box(footing,Vector3(.47,floor_height,.47),DARKWOOD)
				_box(footing-Vector3.UP*(floor_height*.5-.12),Vector3(.56,.24,.56),Color("#627073"))
				var jamb := footing+Vector3(0,.32,dz*.1)
				_beam(jamb,jamb+Vector3(-dx*w*.185,-.72,0),.091,LIGHTWOOD.darkened(.2))
	skin = prev

func _lantern(p: Vector3,co: Color=LAMP) -> void:
	_frustum(p+Vector3.UP*.0,p+Vector3.UP*.17,.12,.45,INK,6)
	_frustum(p+Vector3.UP*.17,p+Vector3.UP*.96,.45,.38,co,6,true)
	_frustum(p+Vector3.UP*.96,p+Vector3.UP*1.09,.42,.16,INK,6)
	# Fine vertical cane ribs and a flared paper shade frame the light.
	for i in 6:
		var d := Vector3(cos(i*TAU/6.0),0,sin(i*TAU/6.0))
		_beam(p+Vector3.UP*.17+d*.453,p+Vector3.UP*.96+d*.382,.018,WOOD)
	_frustum(p+Vector3.UP*.53,p+Vector3.UP*.558,.429,.426,WOOD,6)

func _lamp_post(p: Vector3) -> void:
	# Broken bands on the wet street, aligned directly under this lamp head.
	skin = SurfaceSkin.ASPHALT
	var spill := Vector2(p.x+1.12,p.z)
	for i in 4:
		var q := spill+Vector2(sin(i*2.45)*.24,(i-1.5)*.29)
		_path(q-Vector2(.62-i*.07,0),q+Vector2(.62-i*.07,0),.075,Color("#b3a18a"),.087)
	skin = SurfaceSkin.TEAK
	_box(p+Vector3.UP*2.45,Vector3(.26,4.9,.26),DARKWOOD)
	_beam(p+Vector3(0,4.72,0),p+Vector3(1.28,4.72,0),.1,LIGHTWOOD)
	_lantern(p+Vector3(1.12,3.5,0))

func _bunting(a: Vector3,b: Vector3,count: int) -> void:
	var last := a
	var palette := [MINT,RED,GOLD,Color("#90a7bc")]
	for i in range(1,count+1):
		var f := float(i)/count
		var p := a.lerp(b,f)-Vector3.UP*sin(PI*f)*1.15
		_beam(last,p,.04,INK)
		if i<count:
			var side := (b-a).normalized()*.33
			_tri(p-side,p+side,p-Vector3.UP*.95,palette[i%4])
		last = p

func _sign(p: Vector3,i: int,w: float=5.4) -> void:
	var h := w/3.0
	skin = SurfaceSkin.TEAK
	_box(p,Vector3(w+.22,h+.10,.2),DARKWOOD)
	_box(p+Vector3(0,-h*.5,.115),Vector3(w+.23,.081,.052),GOLD.darkened(.34))
	var cell := Vector2(i%4,int(i/4))
	var prop := p+Vector3(0,0,.11)
	var corners: Array[Vector3] = [
		prop+Vector3(-w*.5,h*.5,0),prop+Vector3(-w*.5,-h*.5,0),
		prop+Vector3(w*.5,-h*.5,0),prop+Vector3(w*.5,h*.5,0)]
	var uv: Array[Vector2] = [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]
	for j: int in [0,2,1,0,3,2]:
		st.set_normal(Vector3.BACK)
		st.set_color(Color.WHITE)
		st.set_uv((cell+(uv[j]*.955)+Vector2(.0225,.0225))/Vector2(4,7))
		st.set_uv2(Vector2(5.,0.))
		st.add_vertex(corners[j])

func _pavilion(p: Vector3,s: float,col: Color) -> void:
	_record_shell("pavilion",Vector2(p.x,p.z),Vector2(s,s),Vector2(s+2.2,s+2.2))
	skin = SurfaceSkin.TEAK
	_box(p+Vector3.UP*.15,Vector3(s+1,.3,s+1),LIGHTWOOD)
	for x in [-1,1]:
		for z in [-1,1]:
			var post := p+Vector3(x*(s*.43),0,z*(s*.43))
			_box(post+Vector3.UP*2.8,Vector3(.45,5.6,.45),DARKWOOD)
			_box(post+Vector3.UP*1.2,Vector3(.55,.22,.55),GOLD)
	_roof(p+Vector3.UP*5.55,s+2,s+2,2.2,col,true)
	_roof(p+Vector3.UP*7.15,s*.76,s*.65,1.55,col,true)

func _harbour() -> void:
	skin = SurfaceSkin.TEAK
	_pavilion(Vector3(0,0,18),10,TILE)
	_house(-22,-2,9,9,4,Color("#638779"),Color("#955242"),true)
	_house(22,3,8,11,4,Color("#937a59"),Color("#416c71"),true)
	for s in [-1,1]: _lamp_post(Vector3(s*11,0,-9))
	_bunting(Vector3(-11,4.45,-9),Vector3(11,4.45,-9),12)
	# Landing's river skiffs, tethered parallel to the bank and waterlined with
	# a shallow draft rather than hovering over the canonical surface.
	var west_water := float(waterways.find_spec("west_canal").water_y)
	for z in [-7,4,11]: _boat(Vector3(-46,west_water-.12,z),_wood_tint(z))
	_sign(Vector3(0,4.48,23.3),20)

func _wood_tint(n: int) -> Color:
	return WOOD if n%2 else Color("#976343")

func _boat(p: Vector3,col: Color) -> void:
	skin = SurfaceSkin.TEAK
	# V-hulled long-tail craft, upswept bow with tied ribbons.
	var nose := p+Vector3(0,1.1,-3.6)
	var tail := p+Vector3(0,.8,3.2)
	var l := p+Vector3(-.85,.42,-1.6)
	var r := p+Vector3(.85,.42,-1.6)
	var ll := p+Vector3(-.84,.43,1.8)
	var rr := p+Vector3(.84,.43,1.8)
	_quad(l,ll,rr,r,col)
	for side in [-1,1]:
		var a := l if side<0 else r
		var b := ll if side<0 else rr
		_tri(nose,a,p+Vector3(0,0,-1.65),col.lightened(.1))
		_quad(a,b,p+Vector3(0,0,1.8),p+Vector3(0,0,-1.65),col)
		_tri(b,tail,p+Vector3(0,0,1.8),col)
		_beam(a,b,.08,GOLD)
	for z in [-1,.4,1.7]: _box(p+Vector3(0,.5,z),Vector3(1.65,.13,.36),LIGHTWOOD)
	_beam(nose,nose+Vector3(0,.75,-.17),.1,WOOD)
	_tri(nose+Vector3(0,.5,-.1),nose+Vector3(-.58,-.12,0),nose+Vector3(.08,-.12,.1),RED)

	# Three carvel-planked strakes catch the waterline; stop before the
	# pinched bow. A long-tail motor is identifiable by its exposed shaft.
	for sg: float in [-1.0,1.0]:
		for i in 3:
			var v := Vector3(sg*(.56+.09*i),.19+i*.082,0)
			_beam(p+v+Vector3(0,0,-1.72),p+v+Vector3(0,0,1.85),.024,LIGHTWOOD.darkened(.30))
	skin = SurfaceSkin.TIN
	var engine := p+Vector3(0,.82,2.25)
	_box(engine,Vector3(.53,.41,.63),Color("#3d6664"))
	for i in 4: _box(engine+Vector3(0,.20,i*.105-.16),Vector3(.43,.04,.036),Color("#b4aea0"))
	_beam(engine+Vector3(.19,.03,.16),engine+Vector3(.62,-.65,2.07),.051,LIGHTWOOD)
	_beam(engine+Vector3(0,.17,0),engine+Vector3(-.46,.37,-.63),.046,INK)
	# Three narrow hull sections follow the rescue-boat precedent: swimmers are
	# stopped by the planked volume without one oversized invisible canal block.
	for station: Array in [[-1.55,.68,1.55],[0.0,1.10,2.10],[1.75,.72,1.55]]:
		_collider(Vector3(p.x,p.y+.22,p.z+float(station[0])),Vector3(float(station[1]),.48,float(station[2])))
	skin = SurfaceSkin.TEAK

func _stall(p: Vector3,col: Color) -> void:
	_record_shell("stall",Vector2(p.x,p.z),Vector2(5.9,3.85),Vector2(6.7,4.4))
	skin = SurfaceSkin.TEAK
	for x in [-1,1]:
		for z in [-1,1]:
			_box(p+Vector3(x*2.66,1.55,z*1.62),Vector3(.2,3.1,.2),DARKWOOD)
	_box(p+Vector3.UP*1.07,Vector3(5.9,.55,3.85),WOOD)
	_collider(p+Vector3.UP*.67,Vector3(5.9,1.34,3.85))
	# Rain-heavy canvas bows between rafters; seams, rolled eave and ropes
	# make the fabric read as a separate surface from the wood frame.
	for i in 6:
		var xx := -3.3+i*1.1
		var cloth := col if i%2==0 else WARM.darkened(.16)
		for j in 6:
			var t0 := float(j)/6.0
			var t1 := float(j+1)/6.0
			var z0 := lerpf(-2.15,2.15,t0)
			var z1 := lerpf(-2.15,2.15,t1)
			var y0 := 3.0+.90*sin(PI*t0)
			var y1 := 3.0+.90*sin(PI*t1)
			for k in 4:
				var u0:=float(k)/4.0
				var u1:=float(k+1)/4.0
				var sag0:=.104*sin(PI*u0)
				var sag1:=.104*sin(PI*u1)
				_quad(p+Vector3(xx+u0*1.1,y0-sag0,z0),p+Vector3(xx+u0*1.1,y1-sag0,z1),p+Vector3(xx+u1*1.1,y1-sag1,z1),p+Vector3(xx+u1*1.1,y0-sag1,z0),cloth.darkened(.048*sin(PI*u0)+.062*t0))
		# Scalloped hems attach to the front/back rails without hanging into movement.
		for sign_z:float in [-1.,1.]:
			for k in 6:
				var u0:=float(k)/6.0
				var u1:=float(k+1)/6.0
				var edge:=p+Vector3(xx,3.0,sign_z*2.15)
				var l:=edge+Vector3(u0*1.1,-.07,0)
				var r:=edge+Vector3(u1*1.1,-.07,0)
				_quad(l,r,r+Vector3(0,-.117-.115*sin(PI*u1),sign_z*.034),l+Vector3(0,-.117-.115*sin(PI*u0),sign_z*.034),cloth.darkened(.17))
			var end:=p+Vector3(xx,2.98,sign_z*2.15)
			_beam(end,end+Vector3.RIGHT*1.10,.026,cloth.lightened(.13))
	for x:float in [-2.66,2.66]:
		var tie:=p+Vector3(x,2.63,1.62)
		_beam(tie,tie+Vector3(0,.42,.473),.022,DARKWOOD)
		_frustum(tie-Vector3.UP*.055,tie+Vector3.UP*.075,.133,.126,LIGHTWOOD.darkened(.22),7)
	for i in 4:
		var q := p+Vector3(-2.15+i*1.4,1.32,.4)
		_frustum(q,q+Vector3.UP*.25,.45,.56,DARKWOOD,10)
		for j in [1,3]:
			_frustum(q+Vector3.UP*(j*.056),q+Vector3.UP*(j*.056+.025),.45+.025*j,.46+.025*j,LIGHTWOOD,10)
		for j in 5:
			var a := TAU*(j+.13*i)/5.0
			var fruit := q+Vector3(cos(a)*.245,.26,sin(a)*.245)
			if i%3==0:
				# Arced overripe banana hand, dark tips separated from the bunch.
				var tip := fruit+Vector3(cos(a)*.21,.14,sin(a)*.21)
				_frustum(fruit,tip,.076,.053,Color("#e2bb53"),5)
				_frustum(tip,tip+Vector3.UP*.093,.055,.018,Color("#cba64c"),5)
			else:
				var cl: Color = Color("#9c6349") if i%3==1 else Color("#91a962")
				var stem := fruit+Vector3.UP*.255
				_frustum(fruit,fruit+Vector3.UP*.13,.095,.16,cl,7)
				_frustum(fruit+Vector3.UP*.13,stem,.16,.047,cl.lightened(.07),7)
				_tri(stem,stem+Vector3(.09,.095,.025),stem+Vector3(.17,.03,.055),Color("#506749"))

func _market() -> void:
	var p := Vector3(-85,0,-85)
	for x in [-1,1]:
		for z in [-9,0,9]:
			_stall(p+Vector3(x*18.5,0,z),[Color("#488784"),Color("#b98940"),RED][(z+9)/9])
	_house(-83,-106,17,9,4,Color("#96765e"),Color("#897357"),true)
	_house(-111,-65,11,12,4,Color("#627f76"),Color("#955d57"),true)
	for dx in [-11,11]: _lamp_post(p+Vector3(dx,0,14))
	_bunting(p+Vector3(-11,4.8,14),p+Vector3(11,4.8,14),16)
	_sign(Vector3(-83,4.2,-101.1),21)

func _school() -> void:
	_house(85,-118,33,10,6,Color("#76958a"),Color("#7b5360"))
	# A repeated timber arcade on the courtyard-facing side.
	_box(Vector3(85,4.8,-111.85),Vector3(33.5,.32,2.7),Color("#52676a"))
	for dx in range(-16,17,4):
		_box(Vector3(85+dx,2.28,-110.7),Vector3(.28,4.55,.28),WARM.darkened(.2))
	_box(Vector3(85,.19,-111.6),Vector3(35,.38,3.5),Color("#9d997b"))
	_sign(Vector3(85,5.58,-112.55),22)
	# Flood-level flag and low practice court.
	_beam(Vector3(103,0,-95),Vector3(103,13,-95),.16,LIGHTWOOD)
	for i in 5:
		var y := 12.6-.31*i
		var co: Color = [RED,WARM,Color("#495581"),WARM,RED][i]
		var a := Vector3(103,y,-95)
		_quad(a,a+Vector3(2.9,-.19,.45),a+Vector3(2.9,-.51,.45),a+Vector3(0,-.32,0),co)
	for s in [-1,1]: _lamp_post(Vector3(85+s*15,0,-77))
	_house(110,-111,9,7,4,Color("#b3a47b"),Color("#586e73"),true)

# Two working intakes curl into a grated flood sump. The third bay is
# bolted shut: unused capacity reads against the old high-water mark.
# All hardware is in the existing decorative pipe envelope, in the village batch.
func _pump_working_face(p: Vector3) -> void:
	var grey := Color("#5b665c")
	var iron := Color("#344d4b")
	var oxide := Color("#9b6445")
	var front := p+Vector3(5.02,0,0)
	skin = SurfaceSkin.PLASTER
	_box(front+Vector3(.03,.58,0),Vector3(.12,1.14,15.94),Color("#576c61"))
	_box(front+Vector3(.102,1.15,0),Vector3(.044,.082,15.94),Color("#ab9978"))
	# Feet and a shallow open culvert, not another walk-blocking deck.
	for z: float in [-4.85,.15]:
		var q := front+Vector3(0,0,z)
		_box(q+Vector3(2.69,.089,0),Vector3(1.99,.15,1.88),Color("#273e3e"))
		for side: float in [-1.,1.]:
			_box(q+Vector3(2.69,.19,.98*side),Vector3(2.12,.34,.17),grey)
		skin = SurfaceSkin.TIN
		for n in 7:
			var off := -.81+.27*n
			_box(q+Vector3(2.65,.196,off),Vector3(1.88,.072,.048),iron)
		var y := 2.29 if z<0. else 1.78
		var radius := .46 if z<0. else .38
		var bend := .94
		var paint := Color("#77a193") if z<0. else Color("#5a847f")
		var end := q+Vector3(2.06,y,0)
		_frustum(q+Vector3(0,y,0),end,radius,radius,paint,12)
		# Quarter torus. Analytic tangents keep the cross-section circular all
		# the way from the exterior wall to the vertical downcomer.
		for step in 6:
			var a := PI*.5*step/6.
			var b := PI*.5*(step+1)/6.
			var ca := end+Vector3(sin(a)*bend,(cos(a)-1.)*bend,0)
			var cb := end+Vector3(sin(b)*bend,(cos(b)-1.)*bend,0)
			var na := Vector3(sin(a),cos(a),0)
			var nb := Vector3(sin(b),cos(b),0)
			for j in 12:
				var u := TAU*j/12.
				var v := TAU*(j+1)/12.
				_quad(ca+radius*(na*cos(u)+Vector3.BACK*sin(u)),
					ca+radius*(na*cos(v)+Vector3.BACK*sin(v)),
					cb+radius*(nb*cos(v)+Vector3.BACK*sin(v)),
					cb+radius*(nb*cos(u)+Vector3.BACK*sin(u)),paint)
		var leg := q+Vector3(2.06+bend,0,0)
		_frustum(leg+Vector3.UP*.22,leg+Vector3.UP*(y-bend),radius*1.08,radius,paint,12)
		_frustum(leg+Vector3.UP*.22,leg+Vector3.UP*.49,radius*1.26,radius*1.08,iron,12)
		var collar := q+Vector3(1.11,y,0)
		_frustum(collar,collar+Vector3.RIGHT*.13,radius*1.29,radius*1.29,oxide,12)
		_frustum(collar+Vector3.RIGHT*.14,collar+Vector3.RIGHT*.19,radius*1.26,radius*1.26,iron,12)
		for k in 6:
			var axis := TAU*k/6.
			var bolt := collar+Vector3(.19,radius*1.12*cos(axis),radius*1.12*sin(axis))
			_frustum(bolt,bolt+Vector3.RIGHT*.055,.045,.045,Color("#b6a38a"),6)
		skin = SurfaceSkin.PLASTER
	skin = SurfaceSkin.TIN
	# The blanked third intake has no downcomer; a folded sheet hood and
	# backward-set slats above it open up the previously featureless facade.
	var cap := front+Vector3(.11,1.68,5.04)
	_frustum(cap,cap+Vector3.RIGHT*.39,.74,.68,iron,16)
	_frustum(cap+Vector3.RIGHT*.39,cap+Vector3.RIGHT*.47,.76,.76,oxide,16)
	_frustum(cap+Vector3.RIGHT*.47,cap+Vector3.RIGHT*.51,.63,.62,grey,16)
	for k in 8:
		var a := TAU*k/8.
		var bolt := cap+Vector3(.475,.68*cos(a),.68*sin(a))
		_frustum(bolt,bolt+Vector3.RIGHT*.06,.057,.057,Color("#b6a38a"),6)
	for z: float in [-4.85,.15,5.04]:
		var vent := front+Vector3(.085,3.53,z)
		_box(vent,Vector3(.14,.94,2.14),iron)
		for j in 4:
			var lip := vent+Vector3(.07,.31-j*.196,-1.)
			_quad(lip,lip+Vector3(0,0,2),lip+Vector3(.16,-.093,2),lip+Vector3(.16,-.093,0),Color("#91a295"))
		_box(vent+Vector3(.21,.51,0),Vector3(.55,.072,2.37),Color("#89938b"))
	# The enamel staff gauge straddles the stain; white and red stay legible
	# to the player without a text panel, emission, or an extra local light.
	var gauge := front+Vector3(.16,1.56,2.47)
	_box(gauge,Vector3(.125,2.66,.34),Color("#edce9d"))
	for j in 12:
		var tick := gauge+Vector3(.08,-1.15+j*.20,0)
		var width := .25 if j%2==0 else .13
		_box(tick+Vector3(0,0,(.25-width)*.5),Vector3(.033,.049,width),Color("#9c463c"))

	# Small operator's shelter above the decommissioned inlet: the mouth of
	# the rolled zinc sheet, its exposed edge and its brackets read from the lane.
	var hood := front+Vector3(.03,3.17,5.04)
	for n in 24:
		var z0 := -1.66+.138*n
		var z1 := z0+.138
		var y0 := .046 if n%2==0 else 0.
		var y1 := 0. if n%2==0 else .046
		var a := hood+Vector3(0,y0,z0)
		var b := hood+Vector3(0,y1,z1)
		var lip := Vector3(1.21,-.37,0)
		var edge := Color("#ad846a") if n%2==0 else Color("#95785d")
		_quad(a,a+lip,b+lip,b,edge)
		_quad(a+lip,a+lip-Vector3.UP*.073,b+lip-Vector3.UP*.073,b+lip,grey)
	for dz: float in [-1.39,1.39]:
		var foot := hood+Vector3(0,-1.05,dz)
		_beam(foot,hood+Vector3(1.09,-.365,dz),.046,iron)
		_beam(hood+Vector3(0,-.1,dz),hood+Vector3(1.12,-.365,dz),.048,iron)
	# Sealed meter box and conduit. Its meter is a real beveled bezel, not a
	# floating quest marker. The amber pilot lends the shelter a warm focal point.
	var panel := front+Vector3(.25,2.12,6.13)
	_box(panel,Vector3(.33,.98,.61),iron)
	_box(panel+Vector3(.17,0,0),Vector3(.038,.86,.51),Color("#919983"))
	var dial := panel+Vector3(.187,.15,0)
	_frustum(dial,dial+Vector3.RIGHT*.05,.197,.168,iron,12)
	_frustum(dial+Vector3.RIGHT*.051,dial+Vector3.RIGHT*.06,.15,.15,Color("#efd5a0"),12)
	_beam(dial+Vector3(.069,-.049,0),dial+Vector3(.071,.068,-.074),.014,oxide)
	var pilot := panel+Vector3(.19,-.225,.104)
	_frustum(pilot,pilot+Vector3.RIGHT*.032,.052,.045,Color("#e5a154"),8,true)
	_beam(panel+Vector3(0,-.46,.07),panel+Vector3(0,-1.43,.07),.032,iron)
	_beam(panel+Vector3(0,-1.43,.07),front+Vector3(.25,.69,4.58),.032,iron)

# The old gallery has a raised 126 mm slab. On level ground the character's
# capsule will not step over its square toe. A shallow concrete trolley apron
# meets the actual sill; the visual surface and convex collider share corners.
func _pump_threshold(origin:Vector3) -> void:
	var old_skin:=skin
	skin=SurfaceSkin.PLASTER
	const HALF_WIDTH:=1.26
	const FAR_Z:=9.40
	const SILL_Z:=7.96
	var left:=origin+Vector3(-HALF_WIDTH,.003,FAR_Z)
	var right:=origin+Vector3(HALF_WIDTH,.003,FAR_Z)
	var high_left:=origin+Vector3(-HALF_WIDTH,.130,SILL_Z)
	var high_right:=origin+Vector3(HALF_WIDTH,.130,SILL_Z)
	var drop:=Vector3.DOWN*.16
	var gray:=Color("#999d8a")
	_quad(left,right,high_right,high_left,gray)
	_quad(right,right+drop,high_right+drop,high_right,gray.darkened(.18))
	_quad(high_left,high_left+drop,left+drop,left,gray.darkened(.20))
	# Shallow broom-finish bands show the direction and perimeter of the rise,
	# with no raised trim that could reintroduce the original threshold snag.
	for i in range(1,8):
		var t:=float(i)/9.
		var a:=left.lerp(high_left,t)+Vector3(.11,.0018,0)
		var b:=right.lerp(high_right,t)+Vector3(-.11,.0018,0)
		var line:=(high_right-right).normalized()*.012
		_quad(a,b,b+line,a+line,gray.darkened(.16 if i%2==0 else .11))
	var hull:=ConvexPolygonShape3D.new()
	hull.points=PackedVector3Array([left-origin,right-origin,high_left-origin,high_right-origin,
		left-origin+drop,right-origin+drop,high_left-origin+drop,high_right-origin+drop])
	var shape:=CollisionShape3D.new();shape.name="PumpServiceApron";shape.position=origin
	shape.shape=hull;blockers.add_child(shape)
	skin=old_skin

func _pump_station() -> void:
	var p := Vector3(-114,0,79)
	_record_shell("pump-gallery",Vector2(p.x,p.z),Vector2(10.0,16.0),Vector2(11.7,17.7))
	# Keep the old skyline, manifold and trial yard; open its service gallery.
	var gallery:=preload("res://src/world/pump_gallery.gd").new()
	gallery.name="StormPumpGallery";gallery.position=p;add_child(gallery);gallery.build()
	_pump_threshold(p)
	_roof(p+Vector3.UP*4.7,11.5,17.5,2.02,Color("#657883"))
	skin = SurfaceSkin.TIN
	_pump_working_face(p)
	var w := p+Vector3(-1,7.0,0)
	var last := w+Vector3(0,2.75,0)
	for i in range(1,17):
		var ang := TAU*i/16
		var v := w+Vector3(0,cos(ang),sin(ang))*2.75
		_beam(last,v,.2,LIGHTWOOD)
		if i%2==0: _beam(w,v,.11,DARKWOOD)
		last = v
	_frustum(Vector3(-113,0,97),Vector3(-113,8.4,97),2.6,2.6,Color("#759c91"),12)
	_frustum(Vector3(-113,8.4,97),Vector3(-113,9.35,97),2.85,.13,INK,12)
	_lamp_post(Vector3(-88,0,94))
	_sign(Vector3(-114,4.55,87.4),23)

func _radio() -> void:
	skin = SurfaceSkin.TIN
	var p := Vector3(111,0,98)
	var top := p+Vector3.UP*24
	for x in [-1,1]:
		for z in [-1,1]:
			var bottom := p+Vector3(x*3.5,0,z*3.5)
			_beam(bottom,top,.32,RED)
			_box(bottom+Vector3.UP*.35,Vector3(1.6,.7,1.6),Color("#a7a58d"))
	for i in 5:
		var y1 := i*4.35
		var y2 := y1+4.35
		var r1 := 3.5*(1-y1/24)
		var r2 := 3.5*(1-y2/24)
		for j in 4:
			var a := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
			var d1: Vector2 = a[j]
			var d2: Vector2 = a[(j+1)%4]
			var a1 := p+Vector3(d1.x*r1,y1,d1.y*r1)
			var a2 := p+Vector3(d2.x*r1,y1,d2.y*r1)
			var b1 := p+Vector3(d1.x*r2,y2,d1.y*r2)
			var b2 := p+Vector3(d2.x*r2,y2,d2.y*r2)
			_beam(a1,b2,.1,Color("#ccc4ad"))
			_beam(a2,b1,.1,Color("#bbb39d"))
			_beam(b1,b2,.13,RED)
	_frustum(top,top+Vector3.UP*3,.13,.08,INK,6)
	_frustum(top+Vector3.UP*3,top+Vector3.UP*3.55,.27,.19,Color("#ff6c5d"),8,true)
	_house(113,114,10,7,3.8,Color("#6d8887"),Color("#5c697d"))
	_sign(Vector3(113,3.92,117.75),24)
	_lamp_post(Vector3(83,0,104))

func _finale() -> void:
	# Evacuation bell hall and layered gilt spire: visible from open mid-valley.
	var p := Vector3(0,0,-177)
	_pavilion(p,17,Color("#87514d"))
	for side in [-1,1]:
		var q := p+Vector3(13*side,0,0)
		for i in 3:
			var y := i*.56
			_box(q+Vector3.UP*(y+.28),Vector3(4.6-.6*i,.56,4.6-.6*i),GOLD.darkened(.22))
		_frustum(q+Vector3.UP*1.68,q+Vector3.UP*4.6,1.63,.86,GOLD,8)
		_frustum(q+Vector3.UP*4.6,q+Vector3.UP*8.1,.85,.03,GOLD,8)
		var v := Vector3(side*9.5,0,-146)
		_box(v+Vector3.UP*3.15,Vector3(.67,6.3,.67),RED)
		_box(v+Vector3.UP*1.3,Vector3(.82,.26,.82),GOLD)
	_roof(Vector3(0,6,-146),20.7,3.6,1.55,Color("#945749"),true)
	_sign(Vector3(0,5.66,-144.05),25,4.2)
	var bell := p+Vector3.UP*2.45
	_frustum(bell,bell+Vector3.UP*2.0,1.14,.77,GOLD,12)
	_frustum(bell+Vector3.UP*2.0,bell+Vector3.UP*2.6,.77,.18,GOLD,12)
	_beam(bell+Vector3.UP*2.4,bell+Vector3.UP*4.4,.14,DARKWOOD)
	for i in range(0,3):
		for s in [-1,1]: _lamp_post(Vector3(s*10,0,-157-5*i))

	# Seasonal runoff beside the evacuation route. A winding shallow scar in
	# the lawn catches the light. Its banks never cross the walking lane.
	_relief_drain(PackedVector2Array([Vector2(-4.9,-136.),Vector2(-5.25,-138.0),Vector2(-5.1,-140.1),Vector2(-6.0,-142.4),Vector2(-5.75,-144.0),Vector2(-6.42,-146.1)]))
	_relief_drain(PackedVector2Array([Vector2(6.7,-141.9),Vector2(7.8,-144.1),Vector2(7.15,-146.2),Vector2(8.22,-148.1),Vector2(8.0,-150.7)]))
	# Storm-deflected palms frame the landing from its approach instead of
	# replacing the important clear central sightline to the pavilion and dish.
	var previous:=rng.state
	rng.seed=281004
	for root:Array in [[-16.6,-157.3,7.9],[-18.7,-162.5,10.3],[18.9,-165.2,8.2],[21.5,-159.8,6.7],[-16.9,-145.0,6.1]]:
		_palm(Vector3(root[0],0,root[1]),root[2])
	rng.state=previous

func _relief_drain(knots:PackedVector2Array)->void:
	var prev_l:=Vector2.ZERO; var prev_r:=Vector2.ZERO
	for i in knots.size():
		var along:Vector2=(knots[mini(i+1,knots.size()-1)]-knots[maxi(i-1,0)]).normalized()
		var normal:=along.orthogonal()
		var w:=.085+sin(PI*i/float(knots.size()-1))*.38
		var left:=knots[i]+normal*w
		var right:=knots[i]-normal*w*.81
		if i>0:
			skin=SurfaceSkin.TURF
			_quad(Vector3(prev_l.x,.020,prev_l.y),Vector3(left.x,.020,left.y),Vector3(right.x,.020,right.y),Vector3(prev_r.x,.020,prev_r.y),Color("#4f4d3d"))
			var wa:Vector2=prev_l.lerp(prev_r,.21); var wb:Vector2=left.lerp(right,.15)
			var wc:Vector2=left.lerp(right,.85); var wd:Vector2=prev_l.lerp(prev_r,.79)
			skin=SurfaceSkin.RIVER
			_quad(Vector3(wa.x,.025,wa.y),Vector3(wb.x,.025,wb.y),Vector3(wc.x,.025,wc.y),Vector3(wd.x,.025,wd.y),Color("#375c5a"))
		prev_l=left; prev_r=right

func _palm(p: Vector3,h: float) -> void:
	skin = SurfaceSkin.TEAK
	var bend := Vector3(rng.randf_range(-.9,.9),0,rng.randf_range(-.9,.9))
	var knee := p+Vector3.UP*h*.53+bend*.18
	var crown := p+Vector3.UP*h+bend
	_frustum(p,knee,.30,.235,Color("#a28462"),6)
	_frustum(knee,crown,.235,.16,Color("#967c5d"),6)
	for k in range(1,6):
		var t := k/6.0
		var loc := p.lerp(knee,t/.53) if t<.53 else knee.lerp(crown,(t-.53)/.47)
		var radius := lerpf(.30,.16,t)
		_frustum(loc,loc+Vector3.UP*.058,radius+.034,radius+.015,Color("#725f48"),7)
	skin = SurfaceSkin.LEAF
	var start := rng.randf()*TAU
	for j in 8:
		var ang := start+TAU*j/8
		var d := Vector3(cos(ang),0,sin(ang))
		var side := Vector3(-d.z,0,d.x)
		var length := h*rng.randf_range(.40,.62)
		var mid := crown+d*length*.49+Vector3.UP*.64
		var tip := crown+d*length-Vector3.UP*rng.randf_range(.85,2.1)
		var wid := rng.randf_range(.36,.66)
		var co := Color("#518161").lerp(Color("#8ca778"),rng.randf_range(.15,.65))
		# Split coconut leaflets follow a bowed, tapered rachis. Small gaps
		# in the outer contour admit sky instead of rendering giant kites.
		_tri(crown,mid-side*wid*.26,mid,co.darkened(.1))
		_tri(crown,mid,mid+side*wid*.26,co)
		for k in 7:
			var t0 := .08+k*.115
			var t1 := minf(1.0,t0+.21)
			var spine := crown.lerp(tip,t0)+Vector3.UP*sin(t0*PI)*1.18
			var toward := crown.lerp(tip,t1)+Vector3.UP*sin(t1*PI)*1.18
			var fan := sin(pow(t0,.84)*PI)*wid
			for sg: float in [-1.0,1.0]:
				var inner := spine+side*sg*fan*.13
				var tooth := toward+side*sg*fan*(1.55-.25*t0)-Vector3.UP*(.38+.20*t0)
				_tri(spine+d*length*.115,inner,tooth,co.darkened(.11) if sg<0 else co)
		_tri(mid,mid+side*wid*.1,tip,co)
	skin = SurfaceSkin.PLASTER

func _hinterland() -> void:
	# Deterministic settlements set away from junctions. East rice parcels
	# (107,-12) and (119.2,-18) leave a break between their fixed roof edges.
	var settlements := [[-155,-132],[-136,-141],[-162,30],[-148,21],[-125,143],[-105,153],[47,151],[66,146],[142,-142],[158,-135],[-161,-14],[107,-12],[119.2,-18],[108,35],[120,40],[-65,-147],[-57,-161]]
	for i in settlements.size():
		var loc: Array = settlements[i]
		if not _parcel_clear(Vector2(loc[0],loc[1]),6.6,false): continue
		_house(loc[0],loc[1],rng.randf_range(6,10),rng.randf_range(6,11),rng.randf_range(2.8,4.4),[Color("#a37a60"),Color("#769080"),Color("#aa9d79")][i%3],[Color("#a75d4e"),Color("#617881"),Color("#94775b")][i%3],true)
	skin = SurfaceSkin.TURF
	# Crops in a few intentional plots, visible even on light hardware.
	for loc: Vector2 in [Vector2(-145,115),Vector2(47,110),Vector2(105,-37),Vector2(-100,-137)]:
		_flat(loc.x,loc.y,25,22,Color("#596b52"),.018)
		for i in 10:
			_flat(loc.x-10+i*2.2,loc.y,.75,19,Color("#89935e"),.027)
	# Keep vegetation out of the centre at destinations AND out of road corridors.
	for i in 260:
		var p := Vector2(rng.randf_range(-196,196),rng.randf_range(-196,196))
		var clear := true
		for z: Vector2 in ZONES:
			if p.distance_to(z)<28: clear = false; break
		if not clear or absf(p.x+46)<5 or absf(p.x-147)<6: continue
		for site: Dictionary in STAGE_LAYOUT.SITES:
			var center: Vector3 = site.position
			if p.distance_squared_to(Vector2(center.x,center.z)) < SITE_CLEARANCE*SITE_CLEARANCE:
				clear = false
				break
		if not clear: continue
		for r: Array in roads:
			if Geometry2D.get_closest_point_to_segment(p,r[0],r[1]).distance_to(p)<float(r[2])*.5+3:
				clear = false
				break
		if not clear: continue
		if absf(p.x)<51.0 and p.y>-72.0 and p.y<57.0: continue
		var point := Vector3(p.x,0,p.y)
		if i%3==0: _palm(point,rng.randf_range(4.8,9.2))
		else:
			var h := rng.randf_range(4.2,8.2)
			_frustum(point,point+Vector3.UP*h*.6,.36,.23,DARKWOOD,5)
			var mid := point+Vector3.UP*h*.72
			var width := h*.34
			skin = SurfaceSkin.LEAF
			var col := Color("#3e6657").lerp(Color("#658469"),rng.randf_range(.15,.7))
			_frustum(point+Vector3.UP*h*.36,mid,width*.45,width,col.darkened(.08),6)
			_frustum(mid,point+Vector3(.5,h,0),width,width*.22,col,8)
			# Drooping sprays break up the edge, with sky between individual
			# clusters rather than a perfectly regular conical silhouette.
			for j in 6:
				var a := TAU*(j+.13*posmod(i,5))/6.0
				var dir := Vector3(cos(a),0,sin(a))
				var tip := mid+dir*width*(1.13+.045*posmod(i+j,4))-Vector3.UP*(.42+.12*(j%3))
				var cross_dir := Vector3(-dir.z,0,dir.x)*width*.40
				var high := mid+dir*width*.71+Vector3.UP*h*.13
				_tri(high,tip,mid+cross_dir,col.lightened(.025*(j%3)))
				_tri(high,mid-cross_dir,tip,col.darkened(.07))
			skin = SurfaceSkin.PLASTER
	skin = SurfaceSkin.PLASTER
	# Sparse overhead wires/light posts at roadside rather than an open empty field.
	for r: Array in roads.slice(0,7):
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var off := (b-a).normalized().orthogonal()*(float(r[2])*.5+1.0)
		for t: float in [.28,.58,.78]:
			var v := a.lerp(b,t)+off
			# Do not put the roadside lamp in front of Mali's face/counter.
			# Keep the light on the same street, past its left front corner.
			if v.distance_to(Vector2(-3.4,5.94))<.10:
				v+=Vector2(-1.65,1.0)
			if absf(v.x+46)>5 and absf(v.x-147)>6: _lamp_post(Vector3(v.x,0,v.y))

func _parcel_clear(p: Vector2, size: float, avoid_road: bool=true) -> bool:
	for row in STAGE_LAYOUT.SITES:
		var v: Vector3 = row.position
		if p.distance_to(Vector2(v.x,v.z)) < SITE_CLEARANCE+size: return false
	if absf(p.x+46)<5.0+size or absf(p.x-147)<6.3+size: return false
	if avoid_road:
		for r: Array in roads:
			if Geometry2D.get_closest_point_to_segment(p,r[0],r[1]).distance_to(p)<float(r[2])*.5+size+.8: return false
	return true

func _near_structure(p: Vector2, d: float) -> bool:
	for v in street_structures:
		if p.distance_to(v)<d: return true
	return false

func _composed_neighborhoods() -> void:
	# Each row is a designed cluster, not a scatter grid. Shopfronts sit close
	# to the old landing; secondary dwellings follow banks and lanes.
	# The two west-bank houses keep a usable alley, including veranda eaves.
	var plan := [
		[-10.9,-31.6,6.7,6.4,4.25,0], [10.9,-34.5,7.4,7.1,4.9,1],
		[-15.4,-59.1,8.5,9.5,5.4,2], [13.3,-52.3,7.6,7.5,3.9,3],
		[-16.4,-45.6,10.5,8.6,4.0,1], [22.4,-73.1,6.1,7.9,5.15,0],
		[-33.6,-12.4,6.5,6.4,3.4,3], [36.4,-15.9,9.0,8.2,4.8,2],
		[-20.5,40.0,7.2,6.8,3.7,1], [18.6,38.9,7.8,8.2,3.75,2],
		[-23.1,54.0,6.1,6.5,4.25,3], [-57.9,29.6,7.7,8.1,4.3,0],
		[-58.2,-33.8,7.3,6.7,4.3,2], [-61.4,-44.75,7.1,6.9,4.9,1],
		[131.0,28.4,8.5,10.2,5.0,0], [169.3,45.2,8.0,7.3,3.6,2],
		[61.8,33.6,9.8,8.6,4.7,3], [54.0,-34.3,7.0,7.8,4.5,0],
		[-109.6,-24.0,8.2,9.1,4.3,2], [-81.7,-20.4,7.1,7.3,4.3,3],
		[107.0,49.8,7.4,8.2,5.1,0], [36.4,64.3,10.8,7.0,5.0,1],
		[-34.3,72.4,6.6,6.2,3.6,0], [32.9,-62.3,7.0,10.8,4.4,3],
	]
	var walls := [Color("#a68668"),Color("#608885"),Color("#8b7267"),Color("#8c8d74")]
	var roofs := [Color("#914b3c"),Color("#586e74"),Color("#77614b"),Color("#777d62")]
	for row: Array in plan:
		var pt := Vector2(row[0],row[1])
		var size: float = Vector2(row[2],row[3]).length()*.5+1.55
		if not _parcel_clear(pt,size): continue
		var tone: int = row[5]
		_house(pt.x,pt.y,row[2],row[3],row[4],walls[tone],roofs[tone],true)
		street_structures.append(pt)
		_shop_veranda(Vector3(pt.x,0,pt.y),row[2],row[3],row[4],tone)
		var shell:Dictionary=independent_shells.back()
		var roof:Rect2=shell.roof
		shell.roof=roof.expand(Vector2(roof.end.x,pt.y+float(row[3])*.5+2.22))
	_gate_shed(Vector3(7.7,0,-6.4),false)
	_gate_shed(Vector3(-7.6,0,-10.1),true)
	_river_approaches()
	_terraced_paddies()
	_hand_placed_plants()
	_landing_apron()
	# Planter bowls and lane lamps help guide eyes through several depth planes.
	for p: Vector3 in [Vector3(-4.98,0,-4.4),Vector3(5.1,0,-10.9),Vector3(-5,0,-23.9),Vector3(5.1,0,-36.7),Vector3(-5.25,0,-45.9),Vector3(5.1,0,-59.8)]:
		_lane_planter(p)
	# Thin overhead wires carry local round-paper lamps; paths stay open beneath.
	for z: float in [-5.1,-19.0,-42.7]:
		_street_lanterns(z)

func _shop_veranda(c: Vector3,w: float,d: float,h: float,tone: int) -> void:
	skin = SurfaceSkin.TEAK
	var p := c+Vector3(0,0,d*.5+.8)
	var ledge := Vector3(w+.3,.17,2.4)
	_box(p+Vector3.UP*.12,ledge,WOOD)
	for i in range(6):
		var z := p.z-1.11+i*.385
		_flat(p.x,z,w+.08,.019,INK,.208)
	for s: float in [-1.,1.]:
		var q := p+Vector3(s*w*.44,0,1.14)
		_box(q+Vector3.UP*1.84,Vector3(.17,3.67,.17),DARKWOOD)
		_beam(q+Vector3.UP*3.42,q+Vector3(-s*.61,3.65,-.09),.045,LIGHTWOOD)
		if tone%2==0: _hanging_paper(q+Vector3(-s*.68,2.6,-.26), Color("#ffd398") if tone==0 else Color("#ef9a67"),.78)
	var aw := w*.55
	var a := p+Vector3(-aw,minf(h,3.65),1.31)
	var b := p+Vector3(aw,minf(h,3.65),1.31)
	var cc := p+Vector3(aw,minf(h,3.65)+.88,-.96)
	var dd := p+Vector3(-aw,minf(h,3.65)+.88,-.96)
	skin = SurfaceSkin.TIN
	var roofcolor: Color = [Color("#6b675d"),Color("#78908c"),Color("#775046"),Color("#8b7e6c")][tone]
	_quad(a,b,cc,dd,roofcolor)
	for i in range(10):
		var t := float(i)/9.0
		var start := a.lerp(b,t)+Vector3.UP*.018
		var end := dd.lerp(cc,t)+Vector3.UP*.018
		_beam(start,end,.026,roofcolor.lightened(.24 if i%3==0 else .075))
	_beam(a,b,.07,INK)

func _hanging_paper(p: Vector3,c: Color,scale: float=1.0) -> void:
	# Ribbed paper lamps with a broad belly and a fine cane grid.
	_frustum(p,p+Vector3.UP*.068*scale,.087*scale,.152*scale,WOOD,7)
	_frustum(p+Vector3.UP*.068*scale,p+Vector3.UP*.34*scale,.15*scale,.29*scale,c,9,true)
	_frustum(p+Vector3.UP*.34*scale,p+Vector3.UP*.61*scale,.29*scale,.165*scale,c.lightened(.08),9,true)
	_frustum(p+Vector3.UP*.61*scale,p+Vector3.UP*.68*scale,.168*scale,.106*scale,DARKWOOD,7)
	for i in 9:
		var a := TAU*i/9.0
		var u := Vector3(cos(a),0,sin(a))*scale
		var belly := p+u*.292+Vector3.UP*.34*scale
		_ribbon(p+u*.152+Vector3.UP*.063*scale,belly,Vector3(-u.z,0,u.x)*.014,WOOD)
		_ribbon(belly,p+u*.167+Vector3.UP*.618*scale,Vector3(-u.z,0,u.x)*.014,WOOD)

func _street_lanterns(z: float) -> void:
	skin = SurfaceSkin.TEAK
	for s in [-1,1]:
		var post := Vector3(s*5.52,0,z)
		_box(post+Vector3.UP*2.47,Vector3(.135,4.94,.135),WOOD.darkened(.19))
		_box(post+Vector3.UP*.28,Vector3(.23,.56,.23),Color("#4c5a55"))
		_beam(post+Vector3.UP*4.71,post+Vector3(-float(s)*.69,4.88,0),.03,LIGHTWOOD)
	var prior := Vector3(-5.52,4.94,z)
	for i in range(1,15):
		var f := i/14.0
		var cur := Vector3(lerpf(-5.52,5.52,f),4.94-.88*sin(f*PI),z+sin(PI*f)*.17)
		_beam(prior,cur,.034,INK)
		if i%3==1 and i<12:
			_beam(cur,cur-Vector3.UP*.24,.023,INK)
			_hanging_paper(cur-Vector3.UP*.9,Color("#ffca81") if i==7 else Color("#faaa64"),.85)
		prior = cur

func _gate_shed(p: Vector3, left: bool) -> void:
	_record_shell("shed",Vector2(p.x,p.z),Vector2(5.65,3.1),Vector2(6.62,4.11))
	# Open workshop shelters at the mouth of the street: recessed posts create
	# near-field parallax without walling the player into a tunnel.
	skin = SurfaceSkin.TEAK
	_box(p+Vector3.UP*.09,Vector3(5.65,.18,3.1),WOOD.darkened(.12))
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var q := p+Vector3(sx*2.42,0,sz*1.15)
			_box(q+Vector3.UP*1.68,Vector3(.17,3.36,.17),DARKWOOD)
			_beam(q+Vector3.UP*2.78,q+Vector3(-sx*.47,3.25,0),.05,LIGHTWOOD)
	var pitch := Color("#6b7675") if left else Color("#834d40")
	_roof(p+Vector3.UP*3.39,6.42,3.91,1.2,pitch,false)
	if left:
		# A narrower, raised vented roof keeps a clear silhouette behind the drip edge.
		var cup := p+Vector3(-1.43,4.26,-.27)
		_box(cup+Vector3.UP*.178,Vector3(1.41,.38,.78),DARKWOOD)
		for i in 5:
			_box(cup+Vector3((i-2)*.273,.173,.415),Vector3(.125,.37,.092),LIGHTWOOD.darkened(.16))
		_roof(cup+Vector3.UP*.365,1.68,1.14,.55,pitch.lightened(.12))
	else:
		var rim:=p+Vector3(0,3.23,1.95)
		skin=SurfaceSkin.TIN
		_beam(rim+Vector3.LEFT*2.80,rim+Vector3.RIGHT*2.82,.075,Color("#5d6762"))
		var elbow:=rim+Vector3(2.60,-.13,.05)
		_beam(rim+Vector3.RIGHT*2.82,elbow,.066,Color("#6f7770"))
		_beam(elbow,elbow-Vector3.UP*2.56,.056,Color("#697570"))
		_beam(elbow-Vector3.UP*2.56,elbow+Vector3(0,-2.75,.18),.057,Color("#697570"))
		skin=SurfaceSkin.TEAK
	_hanging_paper(p+Vector3(-1.38,2.41,1.32),Color("#ffd697"),.93)
	_hanging_paper(p+Vector3(1.38,2.41,1.32),Color("#fed18c"),.93)
	var back := p+Vector3(0,.77,-1.16)
	_box(back,Vector3(4.55,.12,.84),WOOD)
	_shed_workbench(p, left)

func _shed_workbench(p:Vector3,left:bool) -> void:
	# Separate workspaces rather than a mirrored prop kit. The tall screen
	# silhouettes the bench; its open jamb leaves the workshop approachable.
	var warm_teak := Color("#99764f")
	var cold_teak := Color("#5d6256")
	var bench := p+Vector3(-.16,.86,-.83)
	for x:float in [-1.72,1.65]:
		_box(bench+Vector3(x,-.34,0),Vector3(.12,.76,.66),DARKWOOD)
	_box(bench,Vector3(4.2,.11,.81),warm_teak.darkened(.21))
	if left:
		var screen := p+Vector3(-1.20,1.79,-1.34)
		_box(screen+Vector3(0,-.97,0),Vector3(2.62,.18,.13),DARKWOOD)
		_box(screen+Vector3(0,.76,0),Vector3(2.62,.13,.13),DARKWOOD)
		for i in 14:
			var x:=float(i)*.182-1.18
			_box(screen+Vector3(x,-.10,0),Vector3(.128,1.63,.067),warm_teak.darkened(.16+.17*absf(sin(i))))
		_box(bench+Vector3(-1.72,.13,0),Vector3(.47,.21,.40),cold_teak)
		_box(bench+Vector3(-1.72,.253,.034),Vector3(.49,.045,.17),INK)
		# A half-wound net spindle, dark core and worn cane rope.
		var spindle:=bench+Vector3(-.49,.249,.05)
		_frustum(spindle+Vector3.LEFT*.29,spindle+Vector3.RIGHT*.29,.145,.145,DARKWOOD,10)
		for i in 8:
			var rope:=spindle+Vector3((i-3.5)*.059,0,0)
			_frustum(rope,rope+Vector3.RIGHT*.043,.17,.175,warm_teak.lightened(.11 if i%2==0 else .04),10)
		for k:float in [-1.,1.]:
			_frustum(spindle+Vector3.RIGHT*k*.27,spindle+Vector3.RIGHT*k*.32,.198,.198,WOOD,10)
		_ferry_crate(p+Vector3(1.82,.18,-.82),.91,-.09)
	else:
		var jar:=p+Vector3(1.87,.18,-.95)
		_water_jar(jar,1.00)
		_water_jar(jar+Vector3(-.92,0,.21),.64)
		_ferry_crate(p+Vector3(-1.71,.18,-.76),.94,.12)
		_ferry_crate(p+Vector3(-1.62,.558,-.72),.76,-.14)
		# A swept-back corrugated rain screen and a small zinc catch basin.
		skin=SurfaceSkin.TIN
		var back:=p+Vector3(.78,1.83,-1.33)
		_box(back,Vector3(2.98,1.55,.074),cold_teak)
		for i in 14:
			var strip:=back+Vector3((i-6.5)*.203,0,.048)
			_beam(strip+Vector3.DOWN*.75,strip+Vector3.UP*.75,.037,cold_teak.lightened(.18+.09*sin(i)))
		var dish:=bench+Vector3(.09,.084,.075)
		_frustum(dish,dish+Vector3.UP*.122,.22,.35,Color("#596f70"),14)
		_frustum(dish+Vector3.UP*.121,dish+Vector3.UP*.146,.359,.357,Color("#9baba5"),14)
		_frustum(dish+Vector3.UP*.146,dish+Vector3.UP*.148,.311,.311,Color("#233939"),14)
	skin=SurfaceSkin.TEAK

func _contoured_verges()->void:
	# Shallow earthen shoulders make the lane sit inside the ground. Low
	# geometry preserves the exact movement plane and never hides the clues.
	var previous:=skin
	skin=SurfaceSkin.TURF
	var plots:=[
		[Vector2(7.60,-4.0),Vector2(3.25,1.0),.09,1.0],
		[Vector2(9.7,-13.8),Vector2(3.9,3.95),.18,.4],
		[Vector2(-10.8,-20.9),Vector2(4.0,3.35),.16,1.9],
		[Vector2(9.4,-27.7),Vector2(4.1,4.5),.14,.9],
		[Vector2(-10.2,-35.5),Vector2(4.55,4.3),.15,1.4],
		[Vector2(11.6,-43.8),Vector2(5.75,5.3),.13,2.1],
		[Vector2(-77.1,-91.8),Vector2(3.0,3.8),.13,1.9],
		[Vector2(87.3,-102.0),Vector2(3.0,3.1),.11,.6],
		[Vector2(-102.9,85.8),Vector2(2.25,2.5),.10,1.0],
		[Vector2(109.4,90.7),Vector2(3.0,2.5),.13,2.2],
	]
	for row:Array in plots:
		var center:Vector2=row[0];var radius:Vector2=row[1]
		var grade:float=row[2];var phase_shift:float=row[3]
		var prior_inside:=Vector3.ZERO;var prior_outside:=Vector3.ZERO
		var crown:=Vector3(center.x,grade,center.y)
		for side in range(13):
			var theta:=TAU*float(side%12)/12.+phase_shift
			var radial:=Vector2(cos(theta),sin(theta))*radius*(.86+.12*sin(theta*3.0+phase_shift))
			var inside:=Vector3(center.x+radial.x*.58,grade*(.64+.17*cos(theta*2.0)),center.y+radial.y*.58)
			var outer:=Vector3(center.x+radial.x,-.004,center.y+radial.y)
			if side>0:
				var soil:=Color("#424b31").lerp(SOIL,.39+.2*sin(theta))
				_quad(prior_outside,prior_inside,inside,outer,soil.darkened(.07))
				_tri(prior_inside,crown,inside,soil.lightened(.08))
			prior_inside=inside
			prior_outside=outer
	skin=previous

func _ferry_crate(p:Vector3,scale:float,yaw:float)->void:
	skin=SurfaceSkin.TEAK
	for z:float in [-.24,.24]:
		for row in 3:
			var pt:=p+Vector3(0,.076+row*.111,z).rotated(Vector3.UP,yaw)*scale
			_box(pt,Vector3(.73,.084,.055)*scale,WOOD.lightened(.08+.09*row),yaw)
	for x:float in [-.33,.33]:
		for row in 3:
			var pt:=p+Vector3(x,.076+row*.111,0).rotated(Vector3.UP,yaw)*scale
			_box(pt,Vector3(.061,.084,.49)*scale,WOOD.lightened(.041+.065*row),yaw)
	for x:float in [-.315,.315]:
		for z:float in [-.245,.245]:
			var pt:=p+Vector3(x,.185,z).rotated(Vector3.UP,yaw)*scale
			_box(pt,Vector3(.071,.37,.068)*scale,DARKWOOD,yaw)

func _water_jar(p:Vector3,scale:float)->void:
	skin=SurfaceSkin.PLASTER
	var clay := Color("#7e5544")
	var ys:=[0.0,.074,.25,.535,.76,.845,.91,.954]
	var rs:=[.20,.29,.415,.445,.332,.212,.207,.235]
	for k in range(ys.size()-1):
		_frustum(p+Vector3.UP*float(ys[k])*scale,p+Vector3.UP*float(ys[k+1])*scale,float(rs[k])*scale,float(rs[k+1])*scale,clay.lightened(.17-.027*k),16)
	_frustum(p+Vector3.UP*.952*scale,p+Vector3.UP*.981*scale,.236*scale,.243*scale,clay.lightened(.18),16)
	_frustum(p+Vector3.UP*.981*scale,p+Vector3.UP*.983*scale,.196*scale,.196*scale,clay.darkened(.62),16)
	skin=SurfaceSkin.TEAK

func _river_approaches() -> void:
	# Berm-to-boardwalk edges sit just above the canonical bank crest. Their
	# planks are real thin collision surfaces and double as validated exit landings.
	skin = SurfaceSkin.ASPHALT
	for row in STAGE_LAYOUT.SITES:
		var at: Vector3 = row.position
		var p := Vector2(at.x,at.z+12.0)
		var here := p+Vector2(0,5.05)
		var closest := here
		var d := 10000.0
		for r: Array in roads:
			var v := Geometry2D.get_closest_point_to_segment(here,r[0],r[1])
			var same_bank := true
			for canal: Array in CANALS:
				if (here.x-float(canal[0]))*(v.x-float(canal[0]))<=0.0: same_bank=false
			if same_bank and here.distance_to(v)<d:
				closest = v
				d = here.distance_to(v)
		if d>44.: continue
		_path(p,here,2.26,Color("#8c8d75"),.04)
		if d>1.0: _path(here,closest,2.06,Color("#767d6a"),.038)
		var side := (closest-here).normalized().orthogonal()
		for i in range(1,6):
			if d<7.5: break
			var v := here.lerp(closest,float(i)/7.)
			_path(v-side*.68,v+side*.68,.105,Color("#7c806b"),.042)
	skin = SurfaceSkin.TEAK
	for bank_x: float in [-41.2,-50.6,140.6,153.8]:
		for region: Vector2 in [Vector2(-18.,16.),Vector2(23.,43.),Vector2(-47.,-25.)]:
			_flat(bank_x,(region.x+region.y)*.5,1.69,region.y-region.x,WOOD,WATERWAYS.BOARDWALK_TOP)
			_box(Vector3(bank_x,.053,(region.x+region.y)*.5),Vector3(1.71,.107,region.y-region.x),DARKWOOD)
			_collider(Vector3(bank_x,WATERWAYS.BOARDWALK_TOP*.5,(region.x+region.y)*.5),Vector3(1.71,WATERWAYS.BOARDWALK_TOP,region.y-region.x))
			for i in range(int(region.x*2.3),int(region.y*2.3)):
				_flat(bank_x,float(i)/2.3,1.65,.021,INK,.122)
			for y in range(int(region.x)+3,int(region.y)-1,5):
				if not _parcel_clear(Vector2(bank_x+signf(bank_x+46)*2.1,y),.24,false): continue
				var post := Vector3(bank_x,0,y)
				_box(post+Vector3.UP*.22,Vector3(.15,.43,.18),DARKWOOD)
	_water_access_details()

func _water_access_details() -> void:
	# Visible lowered ladders at the three skiff moorings. They are deliberately
	# light geometry; the mantle itself is validated against the solid boardwalk.
	var previous := skin
	skin=SurfaceSkin.TEAK
	for spec: Dictionary in waterways.specs:
		for exit: Dictionary in spec.get("exits",[]):
			if String(exit.get("kind",""))!="ladder": continue
			var deck: Vector3 = exit.position
			var approach: Vector3 = exit.approach
			var dir := signf(approach.x-deck.x)
			if dir==0.0: continue
			var bottom_y := float(spec.water_y)-.55
			for side_z: float in [-1.0,1.0]:
				var z := deck.z+side_z*.28
				_beam(Vector3(deck.x+dir*.58,WATERWAYS.BOARDWALK_TOP+.025,z),Vector3(deck.x+dir*1.36,bottom_y,z),.035,LIGHTWOOD)
			for r in 5:
				var u := (float(r)+1.0)/6.0
				var x := lerpf(deck.x+dir*.67,deck.x+dir*1.31,u)
				var y := lerpf(WATERWAYS.BOARDWALK_TOP-.02,bottom_y+.055,u)
				_beam(Vector3(x,y,deck.z-.31),Vector3(x,y,deck.z+.31),.028,WOOD.lightened(.12))
	skin=previous

func _terraced_paddies() -> void:
	# Contoured high/dry ridges and settled rice rows alternate. The fields
	# stop before all roads/encounters so curbs and crops never hide puzzles.
	var paddies := [
		Vector2(-28.,-63.),Vector2(32.,-87.),Vector2(-99.,22.),Vector2(66.,57.),
		Vector2(177.,-12.),Vector2(-22.,91.),Vector2(10.,82.),Vector2(-112.,120.),
		Vector2(54.,8.),Vector2(-120.,-34.),Vector2(-12.,59.),Vector2(44.,-7.),
		Vector2(-23.,-109.),Vector2(-78.,38.),Vector2(127.,-68.),Vector2(-20.,124.)]
	skin = SurfaceSkin.TURF
	for i in paddies.size():
		var c: Vector2 = paddies[i]
		if not _parcel_clear(c,9.2) or _near_structure(c,12.3): continue
		var d := Vector2(.18*sin(i*2.9),1.).normalized()
		var n := d.orthogonal()
		var long := 20.0+float(i%3)*2.
		var broad := 14.0+float(i%4)
		_path(c-d*long/2.,c+d*long/2.,broad,Color("#344e4c").lightened(.025*(i%3)),.026)
		for r in 11:
			var off := n*(r-5)*broad/11.3
			var a := c-d*(long*.48-.7)+off
			var b := c+d*(long*.48-.7)+off
			_path(a,b,.42,Color("#5f764e").lightened(.042*sin(r*2.12+i)),.05+.006*r)
			for t in 13:
				var v := a.lerp(b,(t+.52)/13.)
				_rice_bunch(Vector3(v.x,.035,v.y),d,n,(t+r+i)%5)
		for side in [-1,1]:
			var offset := n*float(side)*broad*.5
			var a := c-d*long*.5+offset
			var b := c+d*long*.5+offset
			_low_berm(a,b,1.52)
		_low_berm(c-d*long*.5-n*broad*.5,c-d*long*.5+n*broad*.5,1.4)
		_low_berm(c+d*long*.5-n*broad*.5,c+d*long*.5+n*broad*.5,1.4)

func _low_berm(a: Vector2,b: Vector2,w: float) -> void:
	var h := .139
	var n := (b-a).normalized().orthogonal()
	_path(a,b,w*.59,Color("#747b54"),h)
	for k in [-1,1]:
		var v0 := n*w*.295*float(k)
		var v1 := n*w*.50*float(k)
		_quad(Vector3(a.x+v0.x,h,a.y+v0.y),Vector3(b.x+v0.x,h,b.y+v0.y),
			Vector3(b.x+v1.x,.031,b.y+v1.y),Vector3(a.x+v1.x,.031,a.y+v1.y),Color("#697552").darkened(.12))

func _rice_bunch(p: Vector3,d: Vector2,n: Vector2,i: int) -> void:
	for k in 5:
		var h := .25+float((k+i)%5)*.078
		var v := Vector3(d.x,0,d.y)*(k-2.)*.071
		var lateral := Vector3(n.x,0,n.y)*.039
		_tri(p+v-lateral,p+v+lateral,p+v*2.6+Vector3.UP*h,Color("#83a26b").darkened(.06*((k*3+i)%4)))

func _lane_planter(p: Vector3,size: float=1.0) -> void:
	skin = SurfaceSkin.PLASTER
	var r := .44*size
	_frustum(p+Vector3.UP*.04,p+Vector3.UP*.24*size,r*.66,r*.94,Color("#66584c"),10)
	_frustum(p+Vector3.UP*.24*size,p+Vector3.UP*.47*size,r*.94,r,Color("#957362"),10)
	_frustum(p+Vector3.UP*.47*size,p+Vector3.UP*.535*size,r*1.10,r*.99,Color("#b8956d"),12)
	_frustum(p+Vector3.UP*.536*size,p+Vector3.UP*.555*size,r*.91,r*.77,Color("#464b3f"),10)
	skin = SurfaceSkin.LEAF
	for j in 7:
		var ang := j*2.3999+p.x*.13
		var d := Vector3(cos(ang),0,sin(ang))
		var stem := p+Vector3.UP*size*.556
		var bend := stem+Vector3.UP*size*(.25+.09*(j%3))+d*size*.18
		var droop := bend+d*size*.28+Vector3.DOWN*size*.105
		var n := Vector3(-d.z,0,d.x)*size*.10
		var co := Color("#587b64").lightened(.035*(j%4))
		_tri(stem,bend+n,droop,co.darkened(.23))
		_tri(stem,droop,bend-n,co)
		_tri(bend+n,bend+Vector3.UP*.11*size,droop,co.lightened(.17))
		_tri(bend-n,droop,bend+Vector3.UP*.11*size,co)

func _hand_placed_plants() -> void:
	# Silhouettes with different blade profiles: banana along embankments,
	# upright bamboo at posts and taller fruit trees behind riverside roofs.
	for p: Vector2 in [
			Vector2(-8.0,.45),Vector2(8.1,2.8),Vector2(-15.6,13.4),Vector2(12.8,5.8),
			Vector2(-10.2,-17.9),Vector2(8.6,-22.1),Vector2(-17.5,-38.5),Vector2(16.4,-40.4),
			Vector2(-38.9,-6.8),Vector2(-54.5,-18.3),Vector2(-54.1,21.3),Vector2(-41.9,16.2),
			Vector2(-56.6,40.5),Vector2(20.7,46.5),Vector2(17.1,-53.9),
			Vector2(37.,-52.),Vector2(-61.,-77.),Vector2(-65.,93.),Vector2(120.,-57.)]:
		if _parcel_clear(p,1.0,false) and not _near_structure(p,4.0):
			_banana(Vector3(p.x,waterways.terrain_height(p.x,p.y),p.y),1.8+.6*absf(sin(p.x*.8)),p.x*.37)
	for p: Vector2 in [
			Vector2(-16.7,-34.1),Vector2(20.7,-32.1),Vector2(-22.3,-42.1),Vector2(24.0,-47.4),
			Vector2(-21.5,-71.3),Vector2(-34.8,-50.1),Vector2(25.0,-74.5),Vector2(34.9,-49.1),
			Vector2(-31.0,-17.5),Vector2(28.0,-15.6),Vector2(-21.,19.),Vector2(15.5,25.0),
			Vector2(-63.,28.1),Vector2(38.1,36.1),Vector2(-60.,-26.3),Vector2(55.6,-48.3),
			Vector2(-63.,-26.9),Vector2(36.,61.5),Vector2(33.9,47.5),Vector2(-65.8,-11.3),
			Vector2(-59.3,60.),Vector2(166.,31.7),Vector2(123.,22.3),Vector2(136.,59.1),
			Vector2(-63.9,91.),Vector2(-65.7,95.),Vector2(-116.7,97.),Vector2(84.5,53.),
			Vector2(-27.2,9.0),Vector2(-27.9,5.3),Vector2(31.9,12.1),Vector2(34.4,14.2)]:
		if _parcel_clear(p,3.75) and not _near_structure(p,5.5):
			_orchard_tree(Vector3(p.x,waterways.terrain_height(p.x,p.y),p.y),5.2+3.0*absf(sin(p.y*.142)),p.x*.219)
	for i in 48:
		var z := -68.+i*2.9
		for x: float in [-40.4,-51.3,141.,153.0]:
			var pt := Vector2(x+sin(i*2.1)*.55,z)
			if not _parcel_clear(pt,.22) or _near_structure(pt,5.0): continue
			var base := Vector3(pt.x,waterways.terrain_height(pt.x,z),z)
			if i%3==0: _reed_fan(base,.77+absf(sin(i))*1.1)
			elif i%6!=0: _reed_fan(base,.41+absf(sin(i))*.52)

func _reed_fan(p: Vector3,h: float) -> void:
	skin = SurfaceSkin.LEAF
	for i in 9:
		var a := i*2.3999
		var d := Vector3(cos(a),0,sin(a))
		var b := Vector3(-d.z,0,d.x)*.05
		var wide := p+d*.19+Vector3.UP*h*(.41+.1*(i%3))
		var end := wide+d*h*.35+Vector3.UP*h*.43
		var co := Color("#647e56").darkened(.066*(i%4))
		_tri(p+d*.067,wide-b,end,co.darkened(.14))
		_tri(p+d*.067,end,wide+b,co)

func _banana(p: Vector3,h: float,phase: float) -> void:
	skin = SurfaceSkin.LEAF
	var trunk_top := p+Vector3.UP*h*.72+Vector3(.12,0,.09)
	_frustum(p,trunk_top,.15,.072,Color("#69805d"),6)
	var crown := trunk_top+Vector3.UP*h*.055
	for i in 7:
		var a := phase+2.39996*i
		var d := Vector3(cos(a),0,sin(a))
		var b := Vector3(-d.z,0,d.x)
		var tip := crown+d*h*(.58+.12*(i%3))-Vector3.UP*h*(.13+.07*(i%2))
		var col := Color("#668957").darkened(.056*(i%4))
		for k in 6:
			var s := k/6.0
			var t := (k+1.0)/6.0
			var u := crown.lerp(tip,s)+Vector3.UP*sin(PI*s)*h*.53
			var v := crown.lerp(tip,t)+Vector3.UP*sin(PI*t)*h*.53
			var span := h*.196*pow(sin(PI*((s+t)*.5)),.62)
			for side: float in [-1.,1.]:
				var l := u.lerp(v,.33)+b*span*side*(.76 if k==2 else 1.)-Vector3.UP*h*.061
				var r := u.lerp(v,.89)+b*span*side*.89-Vector3.UP*h*.072
				_quad(u,l,r,v,col.lightened(.15) if side<0.0 else col)
			_ribbon(u+Vector3.UP*.016,v+Vector3.UP*.016,b*.018,Color("#97a86d"))

func _orchard_tree(p: Vector3,h: float,phase: float) -> void:
	skin = SurfaceSkin.TEAK
	var knee := p+Vector3(sin(phase)*h*.055,h*.43,cos(phase)*h*.055)
	var center := knee+Vector3(cos(phase)*.32,h*.22,sin(phase)*.25)
	_frustum(p,knee,h*.064,h*.035,Color("#62594a"),8)
	_frustum(knee,center,h*.035,h*.02,Color("#655e4d"),7)
	for i in 5:
		var a := phase+TAU*i/5.
		var d := Vector3(cos(a),0,sin(a))
		var tip := center+d*h*(.26+.043*(i%3))+Vector3.UP*h*.20
		skin = SurfaceSkin.TEAK
		_frustum(center,tip,h*.019,h*.0065,Color("#67624d"),5)
		_frustum(tip-d*h*.15-Vector3.UP*h*.10,tip+d*h*.125+Vector3.UP*h*.079,h*.011,h*.0035,Color("#67624d"),4)
		skin = SurfaceSkin.LEAF
		var co := Color("#4f7261").lightened(.032*float(i%4))
		_leaf_crown(tip+Vector3.UP*h*.105,h*(.17+.038*(i%3)), h*.12,a,co)
		_leaf_crown(tip+d*h*.075,h*.164,h*.07,a+.4,co.darkened(.14))
	_leaf_crown(center+Vector3.UP*h*.40,h*.265,h*.17,phase+.66,Color("#678571"))

func _leaf_crown(c: Vector3,r: float,h: float,phase: float,co: Color) -> void:
	var outer: Array[Vector3] = []
	var low: Array[Vector3] = []
	var inside: Array[Vector3] = []
	for i in 11:
		var a := TAU*i/11.0
		var u := Vector3(cos(a),0,sin(a))
		var w := .94+.17*sin(a*7.0+phase)
		outer.append(c+u*r*w+Vector3.UP*sin(a*5.+phase)*h*.17)
		low.append(c+u*r*(w*.67)+Vector3.DOWN*h*.55)
		inside.append(c+u*r*w*.64+Vector3.UP*h*(.5+.18*sin(a*3.0+phase)))
	for i in 11:
		var j := (i+1)%11
		_quad(low[i],low[j],outer[j],outer[i],co.darkened(.21))
		_quad(outer[i],outer[j],inside[j],inside[i],co.darkened(.055+.054*sin(i*3.41+phase)))
		_tri(inside[i],inside[j],c+Vector3.UP*h,co.lightened(.12))
		var t := outer[i].lerp(outer[j],.5)
		_tri(t.lerp(c,.45),t,t.lerp(c,.26)+Vector3.DOWN*h*.35,co.darkened(.10))
		_tri(c.lerp(t,.69)+Vector3.UP*h*.18,t,c.lerp(t,.81)+Vector3.UP*h*.28,co.lightened(.11))

func _ribbon(a: Vector3,b: Vector3,offset: Vector3,col: Color) -> void:
	_quad(a-offset,b-offset,b+offset,a+offset,col)

func _landing_apron() -> void:
	# Broad plaza still has its original grade; terracotta edging and narrow
	# stone tread aim the eye toward the alley without a billboard arrow.
	skin = SurfaceSkin.ASPHALT
	for lane: int in [-1,1]:
		var x := float(lane)*4.08
		var a := Vector2(x+lane*2.15,13.4)
		var b := Vector2(x,-.65)
		_path(a,b,.72,Color("#67665b"),.079)
		_path(a+Vector2(lane*.21,0),b+Vector2(lane*.21,0),.14,Color("#a28a6e"),.081)
		var across := (b-a).orthogonal().normalized()
		for j in 20:
			var p := a.lerp(b,j/20.0)
			_path(p-across*.31,p+across*.31,.014,Color("#414c49"),.082)
		for z: float in [5.4,.9]:
			var pp := Vector3(x+lane*1.73,0,z)
			_lane_planter(pp,1.21)
			_reed_fan(pp-Vector3(lane*.81,0,.52),.45)
			skin = SurfaceSkin.ASPHALT
	skin = SurfaceSkin.ASPHALT
	# Old landing compass inset. An angled plinth-like ring catches rain in
	# the foreground, but is flush; no lip for a controller to get stuck on.
	var center := Vector3(0,.080,6.45)
	for i in 24:
		var t := TAU*i/24.0
		var tt := TAU*(i+1)/24.0
		var a := Vector3(cos(t),0,sin(t))
		var b := Vector3(cos(tt),0,sin(tt))
		_quad(center+a*2.48,center+b*2.48,center+b*2.28,center+a*2.28,Color("#807969").lightened(.07*(i%2)))
	for i in 8:
		var a := Vector3(cos(TAU*i/8.),0,sin(TAU*i/8.))
		var b := Vector3(-a.z,0,a.x)
		var c := center+a*.44
		_tri(c-b*.265,c+b*.265,center+a*(1.74 if i%2==0 else 1.23),Color("#97866a"))


func _signal_fittings() -> void:
	# Weather-sealed warning receivers installed beside the district doors
	# and the landing walk. Twin concentric dials match Fon's field recorder.
	var fixtures: Array[Vector3] = [
		Vector3(4.8,0,-8.10),Vector3(-5.12,0,-20.4),
		Vector3(-98.37,0,-92.1),Vector3(100.9,0,-100.6),
		Vector3(-105.7,0,86.8),Vector3(103.9,0,102.6),Vector3(8.4,0,-148.3)]
	for j in fixtures.size():
		var p := fixtures[j]
		skin=SurfaceSkin.PLASTER
		_box(p+Vector3.UP*.115,Vector3(.67,.23,.51),Color("#5b6662"))
		skin=SurfaceSkin.TEAK
		_box(p+Vector3.UP*.64,Vector3(.36,1.12,.31),DARKWOOD)
		_box(p+Vector3.UP*1.18,Vector3(.65,.53,.49),Color("#263f3d"))
		skin=SurfaceSkin.TIN
		_box(p+Vector3(0,1.18,.269),Vector3(.57,.43,.045),Color("#aa9166"))
		_box(p+Vector3(0,1.18,.296),Vector3(.52,.38,.012),Color("#345b52"))
		for x: float in [-.21,.21]:
			for y: float in [1.03,1.33]:
				var t:=p+Vector3(x,y,.309)
				_frustum(t,t+Vector3.BACK*.017,.015,.012,GOLD.darkened(.31),5)
		for x:float in [-.13,.13]:
			var pivot:=p+Vector3(x,1.19,.305)
			_frustum(pivot,pivot+Vector3.BACK*.017,.10,.099,Color("#a2a175"),10)
			_frustum(pivot+Vector3.BACK*.018,pivot+Vector3.BACK*.020,.072,.071,INK,9)
			var u := Vector3(cos(float(j)*.8+x*2.),sin(float(j)*.8+x*2.),0)
			_ribbon(pivot+Vector3.BACK*.024,pivot+Vector3.BACK*.024+u*.066,u.cross(Vector3.BACK)*.008,MINT.lightened(.11))
		_box(p+Vector3(0,1.33,.306),Vector3(.09,.022,.016),MINT.darkened(.20),0,true)
		_beam(p+Vector3(.23,1.41,-.08),p+Vector3(.35,2.04,-.10),.017,DARKWOOD)
		_beam(p+Vector3(.23,1.69,-.10),p+Vector3(.38,1.80,-.10),.014,WOOD)

func _record_shell(kind:String,mid:Vector2,wall:Vector2,eave:Vector2)->void:
	# Independent buildings only. Doors, attached arcades and canopy layers
	# intentionally share their parent footprint and must not be de-overlapped.
	independent_shells.append({
		"id": kind+"@"+str(mid),
		"wall": Rect2(mid-wall*.5,wall),
		"roof": Rect2(mid-eave*.5,eave)
	})
