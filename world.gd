extends Node3D
## Moonlit floodplain. Geometry, signs and scenery are original, generated locally.
## All land and shallow canals use the same traversable ground plane; the wooden
## crossings and painted routes are visual navigation, not collision bottlenecks.
const STAGE_LAYOUT := preload("res://areas.gd")
const SITE_CLEARANCE := 22.5 # 14 m clear footprint plus bent trunk and full leaflet reach
const HALF := 200.0
const ZONES := [Vector2(0,0), Vector2(-85,-85), Vector2(85,-95), Vector2(-95,80), Vector2(95,95), Vector2(0,-155)]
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
var skin: int = SurfaceSkin.PLASTER
var st := SurfaceTool.new()
var glow := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var blockers := StaticBody3D.new()
var built := false
var roads: Array = []

func build_world() -> void:
	if built: return
	built = true
	rng.seed = 4179
	blockers.name = "GroundAndBuildings"
	add_child(blockers)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	_environment()
	_ground()
	_route_network()
	_harbour()
	_market()
	_school()
	_pump_station()
	_radio()
	_finale()
	_hinterland()
	_finish_mesh(st, false, "PaintedVillage")
	_finish_mesh(glow, true, "LitWindowsAndLanterns")

func _finish_mesh(tool: SurfaceTool, emissive: bool, title: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.92
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emissive: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emissive:
		tool.set_material(mat)
	else:
		var painted := ShaderMaterial.new()
		painted.shader = PAINT_SHADER
		painted.set_shader_parameter("painted_atlas", PAINT_ATLAS)
		tool.set_material(painted)
	var visible_mesh := MeshInstance3D.new()
	visible_mesh.name = title
	visible_mesh.mesh = tool.commit()
	visible_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visible_mesh)

func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color,lit: bool=false) -> void:
	var tool := glow if lit else st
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

func _collider(p: Vector3,size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = p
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
	# Actual skydisk, fixed to the far horizon; not a camera-space UI element.
	_frustum(Vector3(180,110,-248),Vector3(180,110,-249),13,13,Color("#ffe3b7"),25,true)

func _ground() -> void:
	skin = SurfaceSkin.TURF
	_flat(0,0,440,440,SOIL,-.006)
	_collider(Vector3(0,-.75,0),Vector3(420,1.5,420))
	for side in [-1,1]:
		_collider(Vector3(side*201,2,0),Vector3(2,7,402))
		_collider(Vector3(0,2,side*201),Vector3(402,7,2))
	# Staggered rice polders; irregular shades retain legibility at oblique angles.
	for x in range(-188,195,24):
		for z in range(-188,195,25):
			var tint := SOIL.lerp(Color("#526552"),rng.randf_range(.05,.43))
			_flat(x+rng.randf_range(-1.5,1.5),z,22,22,tint,.004)
	# Shallow irrigation channels running through two sides of the valley.
	for canal: Array in [[-46.0,7.0],[147.0,10.0]]:
		var x: float = canal[0]
		var w: float = canal[1]
		_flat(x,0,w+1.8,399,Color("#737353"),.012)
		skin = SurfaceSkin.RIVER
		_flat(x,0,w,399,WATER,.018)
		# Bank shallows, a deeper central thread and broken reflections where
		# lanterns actually stand. Geometry sits below bridges; never a collider.
		for sgn in [-1,1]:
			_flat(x+sgn*(w*.5-.23),0,.46,399,Color("#59887a"),.019)
			_flat(x+sgn*(w*.5-.62),0,.33,399,Color("#38766f"),.020)
		_flat(x+.15,0,w*.42,399,Color("#286168"),.0205)
		if x < 0:
			for lamp_z: float in [-7, 4, 11]:
				for k in 7:
					var cz := lamp_z + sin(k*2.1)*.33
					_flat(x+1.0+k*.31,cz,.13+.28*(1-k/7.0),.07+.017*(k%2),Color("#a3af87"),.024)
		for i in 94:
			var z := rng.randf_range(-198,198)
			_flat(x+rng.randf_range(-w*.38,w*.38),z,rng.randf_range(.23,1.15),rng.randf_range(.05,.12),Color("#62aaa2"),.022)
	skin = SurfaceSkin.PLASTER
	# Distant karst silhouettes frame the playable valley (never obstruct paths).
	for i in 36:
		var a := TAU*i/36
		var r := rng.randf_range(335,365)
		var p := Vector3(cos(a)*r,-10,sin(a)*r)
		var h := rng.randf_range(20,46)
		_frustum(p,p+Vector3(rng.randf_range(-5,5),h,0),rng.randf_range(22,35),rng.randf_range(1,9),Color("#3f5a61"),7)

func _add_road(a: Vector2,b: Vector2,w: float) -> void:
	roads.append([a,b,w])
	skin = SurfaceSkin.ASPHALT
	_path(a,b,w+1.2,Color("#787d67"),.033)
	_path(a,b,w,ROAD,.039)
	var segments := int(a.distance_to(b)/10.0)
	for i in range(1,segments):
		var t := float(i)/segments
		var p := a.lerp(b,t)
		var dir := (b-a).normalized()
		var side := dir.orthogonal()
		_path(p+side*(w*.38),p+side*(w*.38)+dir*2.8,.11,Color("#b6a381"),.046)
		# A chalk seam with a three-point irregular repair; beside the grade a
		# catchpit has an actual frame and six visible iron slots.
		if i%2==1:
			var q := p-side*w*.27
			_path(q,q+side*.85+dir*.14,.042,Color("#4b514e"),.047)
			_path(q+side*.85+dir*.14,q+side*1.62-dir*.09,.046,Color("#4b514e"),.047)
		if i%3==0:
			var edge := p-side*(w*.5-.28)
			_path(edge-dir*.58,edge+dir*.58,.55,Color("#343e3e"),.05)
			for k in 6:
				var slot := edge+dir*(k-2.5)*.16
				_path(slot-side*.22,slot+side*.22,.055,Color("#a29d87"),.055)
			# Broken glancing highlight along the shallow stone gutter, never
			# a long white painted lane stripe.
			_path(edge+dir*.88,edge+dir*2.35,.11,Color("#92978b"),.0475)
	skin = SurfaceSkin.TEAK
	# Low crossings over water. All boards are flush with the gameplay plane.
	for x: float in [-46.0,147.0]:
		if (a.x-x)*(b.x-x)<0:
			var p := a.lerp(b,(x-a.x)/(b.x-a.x))
			var axis := (b-a).normalized()
			var crosswide := 5.0/maxf(.25,absf(axis.x))
			for j in range(-int(crosswide),int(crosswide)+1):
				var v := p+axis*j
				_path(v-axis*.49,v+axis*.49,w+.6,WOOD.lightened(float(posmod(j,3))*.06),.065)
			for sign_i in [-1,1]:
				var l: Vector2 = axis.orthogonal()*(w*.5+.42)*sign_i
				var start: Vector2 = p-axis*crosswide+l
				var end: Vector2 = p+axis*crosswide+l
				var s := Vector3(start.x,0,start.y)
				var e := Vector3(end.x,0,end.y)
				_beam(s+Vector3.UP*.85,e+Vector3.UP*.85,.11,LIGHTWOOD)
				for k in 4:
					var v := s.lerp(e,k/3.0)
					_box(v+Vector3.UP*.52,Vector3(.32,1.04,.32),DARKWOOD)

func _route_network() -> void:
	for z: Vector2 in ZONES.slice(1,5): _add_road(Vector2.ZERO,z,8)
	_add_road(Vector2(-85,-85),Vector2(0,-155),7)
	_add_road(Vector2(85,-95),Vector2(0,-155),7)
	_add_road(Vector2.ZERO,Vector2(0,-155),7)
	_add_road(Vector2(-85,-85),Vector2(-95,80),6)
	_add_road(Vector2(-95,80),Vector2(95,95),6)
	_add_road(Vector2(95,95),Vector2(85,-95),6)
	skin = SurfaceSkin.ASPHALT
	for z: Vector2 in ZONES:
		_flat(z.x,z.y,27,26,Color("#827666"),.073)
		# Inset geometric tiling on either side, not giant text or markers.
		for n in [-1,1]:
			_flat(z.x+n*11.3,z.y,.36,24,GOLD.darkened(.2),.077)
			_flat(z.x,z.y+n*11.8,23,.36,GOLD.darkened(.2),.077)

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
	if stilts:
		for dx in [-1,1]:
			for dz in [-1,1]:
				_box(center+Vector3(dx*(w*.43),floor_height*.5,dz*(d*.43)),Vector3(.47,floor_height,.47),DARKWOOD)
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

func _sign(p: Vector3,title: String,sub: String) -> void:
	_box(p,Vector3(6.5,1.55,.3),INK)
	_box(p+Vector3(0,-.69,.18),Vector3(6.22,.08,.05),GOLD,0,true)
	var label := Label3D.new()
	label.text = title
	label.font_size = 55
	label.pixel_size = .015
	label.modulate = WARM
	label.outline_size = 3
	label.position = p+Vector3(0,.02,.17)
	label.double_sided = true
	label.name = sub
	add_child(label)

func _pavilion(p: Vector3,s: float,col: Color) -> void:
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
	# Landing's river skiffs, tethered parallel to the bank.
	for z in [-7,4,11]: _boat(Vector3(-46,.16,z),_wood_tint(z))
	_sign(Vector3(0,4.48,23.3),"FERRY LANDING","FerrySign")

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
	skin = SurfaceSkin.TEAK

func _stall(p: Vector3,col: Color) -> void:
	skin = SurfaceSkin.TEAK
	for x in [-1,1]:
		for z in [-1,1]:
			_box(p+Vector3(x*2.66,1.55,z*1.62),Vector3(.2,3.1,.2),DARKWOOD)
	_box(p+Vector3.UP*1.07,Vector3(5.9,.55,3.85),WOOD)
	_collider(p+Vector3.UP*.67,Vector3(5.9,1.34,3.85))
	for i in 6:
		var xx := -3.3+i*1.12
		var a := p+Vector3(xx,3,-2.15)
		var cloth := col if i%2==0 else WARM.darkened(.16)
		_quad(a,a+Vector3(0,.9,2.15),a+Vector3(1.12,.9,2.15),a+Vector3(1.12,0,0),cloth)
		_quad(a+Vector3(0,.9,2.15),a+Vector3(0,0,4.3),a+Vector3(1.12,0,4.3),a+Vector3(1.12,.9,2.15),cloth)
		_quad(a,a+Vector3(1.12,0,0),a+Vector3(1.12,-.35,0),a+Vector3(0,-.35,0),cloth)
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
	_sign(Vector3(-83,4.2,-101.1),"NIGHT MARKET","MarketSign")

func _school() -> void:
	_house(85,-118,33,10,6,Color("#76958a"),Color("#7b5360"))
	# A repeated timber arcade on the courtyard-facing side.
	_box(Vector3(85,4.8,-111.85),Vector3(33.5,.32,2.7),Color("#52676a"))
	for dx in range(-16,17,4):
		_box(Vector3(85+dx,2.28,-110.7),Vector3(.28,4.55,.28),WARM.darkened(.2))
	_box(Vector3(85,.19,-111.6),Vector3(35,.38,3.5),Color("#9d997b"))
	_sign(Vector3(85,5.58,-112.55),"RIVER SCHOOL","SchoolSign")
	# Flood-level flag and low practice court.
	_beam(Vector3(103,0,-95),Vector3(103,13,-95),.16,LIGHTWOOD)
	for i in 5:
		var y := 12.6-.31*i
		var co: Color = [RED,WARM,Color("#495581"),WARM,RED][i]
		var a := Vector3(103,y,-95)
		_quad(a,a+Vector3(2.9,-.19,.45),a+Vector3(2.9,-.51,.45),a+Vector3(0,-.32,0),co)
	for s in [-1,1]: _lamp_post(Vector3(85+s*15,0,-77))
	_house(110,-111,9,7,4,Color("#b3a47b"),Color("#586e73"),true)

func _pump_station() -> void:
	var p := Vector3(-114,0,79)
	_house(p.x,p.z,10,16,4.5,Color("#698982"),Color("#657883"))
	skin = SurfaceSkin.TIN
	# Bell-mouthed intake pipes and a flywheel; strong cyan silhouettes.
	for z in [-5,0,5]:
		var q := p+Vector3(5.1,0,z)
		_frustum(q+Vector3(0,2.4,0),q+Vector3(3.3,2.4,0),.61,.68,MINT.darkened(.23),9)
		_frustum(q+Vector3(3.3,2.4,0),q+Vector3(3.3,.15,0),.68,.83,MINT.darkened(.28),9)
		for dx in [1.2,2.5]:
			_frustum(q+Vector3(dx,2.4,0),q+Vector3(dx+.15,2.4,0),.76,.76,GOLD.darkened(.23),9)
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
	_sign(Vector3(-114,4.55,87.4),"PUMP HOUSE","PumpSign")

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
	_sign(Vector3(113,3.92,117.75),"RADIO POST","RadioSign")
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
	var bell := p+Vector3.UP*2.45
	_frustum(bell,bell+Vector3.UP*2.0,1.14,.77,GOLD,12)
	_frustum(bell+Vector3.UP*2.0,bell+Vector3.UP*2.6,.77,.18,GOLD,12)
	_beam(bell+Vector3.UP*2.4,bell+Vector3.UP*4.4,.14,DARKWOOD)
	for i in range(0,3):
		for s in [-1,1]: _lamp_post(Vector3(s*10,0,-157-5*i))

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
	# Deterministic settlements set away from junctions.
	var settlements := [[-155,-132],[-136,-141],[-162,30],[-148,21],[-125,143],[-105,153],[47,151],[66,146],[142,-142],[158,-135],[-161,-14],[107,-12],[116,-18],[108,35],[120,40],[-65,-147],[-57,-161]]
	for i in settlements.size():
		var loc: Array = settlements[i]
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
			if absf(v.x+46)>5 and absf(v.x-147)>6: _lamp_post(Vector3(v.x,0,v.y))
