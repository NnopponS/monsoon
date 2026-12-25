extends Node3D
signal gate_unlatched
## Khlong Tan, 2547. Authored shop island, inner market aisle and west delivery passage.
## Asset coordinates are Y-up; the six counters face inward, north landing is -Z.
const MARKET := "res://assets/models/districts/market_walk.glb"
const C := {
	"teak":"5d4435","wood":"866748","honey":"aa8757","ink":"333f41",
	"tin":"676d66","tile":"936047","ochre":"aa8357","paint":"82958a",
	"soil":"615844","moss":"52624b","leaf":"47634c","leaf2":"637b50",
	"paper":"d9ca9a","faded":"355853","reed":"847b4e","rope":"917d59","sand":"9c9270",
	"cream":"cbbda6","red":"9d4c35","mud":"62564a","paddy":"738368","rail":"695542"}
const STALLS := [[-4.42,3.27,42.0],[-5.0,-1.93,62.0],[-4.25,-7.22,34.0],[4.43,2.45,-50.0],[4.48,-2.54,-58.0],[4.09,-7.63,-34.0]]
const MaliHouse=preload("res://src/ch1_mali_house.gd")
const StiltHouse=preload("res://assets/models/props/stilt_house.glb")
const HouseV1=preload("res://assets/models/props/house_v1.glb")
const HouseV2=preload("res://assets/models/props/house_v2.glb")
const HouseV3=preload("res://assets/models/props/house_v3.glb")
const SpiritShrine=preload("res://assets/models/props/spirit_house.glb")
const GateHardware=preload("res://src/ch1_market_gate.gd")
const MarketArrival=preload("res://src/ch1_market_arrival.gd")
var _gate_hardware
var _mali_house
var _built := false
var _groups := {}
var _mats := {}
var _geos := {}
var _shutter: Node3D
var _shutter_collision: StaticBody3D
var _opened := false
var _sun: DirectionalLight3D
var _sky: WorldEnvironment

func get_spawn() -> Vector3:
	return Vector3(0,0.18,11.9)

func setup() -> void:
	if _built: return
	_built = true
	_atmosphere()
	var shops := _asset(MARKET, Vector3.ZERO)
	if shops == null:
		push_warning("Missing authored market GLB; this is not the distributable village.")
		for i in STALLS.size():
			if i!=1: _shelter(Vector3(STALLS[i][0],0,STALLS[i][1]),2.5,1.45,i)
	# Authored timber floor tops at 12 cm; market walk has an unobstructed level spine.
	_solid(Vector3(0,-.16,.50),Vector3(15.48,.28,26.9))
	_block(Vector3(0,-.105,11.72),Vector3(15.50,.16,4.4),"soil")
	if shops:
		var old:=shops.find_child("Mali_Groceries",true,false)
		if old:
			old.get_parent().remove_child(old)
			old.free()
		_shop_collision(shops)
	_mali_house=MaliHouse.new(); _mali_house.name="MaliGroceryHouse"; add_child(_mali_house)
	_mali_house.build(self)
	for i in STALLS.size():
		if shops: break
		if i==1: continue
		var rec:Array=STALLS[i]
		var at := Vector3(rec[0],0,rec[1]); var basis := Basis(Vector3.UP,deg_to_rad(rec[2]))
		var halfw:float= [2.0,2.07,1.65,1.62,1.58,1.43][i]
		_solid(at + basis*Vector3(0,1.10,-1.05),Vector3(halfw*2,2.20,.12),basis)
		if i == 1:
			for s in [-1,1]: _solid(at+basis*Vector3(s*2.10,1.29,-.35),Vector3(.12,2.58,1.94),basis)
			_solid(at+basis*Vector3(.41,.49,.44),Vector3(1.98,.98,.62),basis)
		elif i in [0,2,3]:
			_solid(at+basis*Vector3(0,.37,.12),Vector3(halfw*1.55,.74,.67),basis)
	_landing()
	_pier_dressing()
	_market_dressing()
	_stall_back_dressing()
	_village_dressing()
	_village()
	_sluice_structure()
	_mark("notice",Vector3(1.94,1.25,-10.45))
	_mark("crate",Vector3(-5.45,.94,-12.74))
	_mark("ghost",Vector3(-7.05,.06,-14.24))
	_mark("dock",Vector3(-2.22,.08,-13.62))
	_entrance_shutter()
	var arrival:=MarketArrival.new();arrival.name="MarketArrival";add_child(arrival)
	arrival.build(self)
	_mark("barrier",Vector3(0,1.12,10.30))
	_mark("party_khim",Vector3(-2.36,.01,11.40))
	_mark("party_aom",Vector3(2.37,.01,10.08))
	_mark("party_ek",Vector3(2.05,.01,12.52))
	_approach_village()
	var outskirts=load("res://src/outskirts.gd").new()
	outskirts.name="Outskirts"
	add_child(outskirts)
	outskirts.build(outskirts, self)
	if outskirts.has_method("build_atmosphere"): outskirts.build_atmosphere(outskirts)
	var talang=load("res://src/talang.gd").new()
	talang.name="TaLang"
	add_child(talang)
	talang.build(self)
	_pbd_map_dressing()
	_flush()
	PbdStyle.apply_tree(self, 0.0, false)

func can_use_shop_counter(player_feet:Vector3)->bool:
	return _mali_house!=null and _mali_house.allows_counter(player_feet)

func _shop_collision(shops:Node3D) -> void:
	# The GLB contains individual stalls. Keep their actual irregular layout,
	# including the open front and handcart, instead of fencing each footprint
	# with a single box. Exclude thin floor slats/roof from capsule contact.
	for node in shops.find_children("*","MeshInstance3D",true,false):
		var item:=node as MeshInstance3D
		var name_low:=str(item.name).to_lower()
		if not item.mesh or "canal" in name_low: continue
		var raw:=item.mesh.get_faces()
		var triangles:=PackedVector3Array()
		for i in range(0,raw.size(),3):
			var lo:=minf(raw[i].y,minf(raw[i+1].y,raw[i+2].y))
			var hi:=maxf(raw[i].y,maxf(raw[i+1].y,raw[i+2].y))
			if hi<.30 or lo>2.55:continue
			for j in 3: triangles.append(raw[i+j])
		if triangles.is_empty():continue
		var surface:=ConcavePolygonShape3D.new(); surface.backface_collision=true;surface.set_faces(triangles)
		var body:=StaticBody3D.new(); var collider:=CollisionShape3D.new(); collider.shape=surface;body.add_child(collider);item.add_child(body)

func _mark(id:String, p:Vector3) -> void:
	var marker:=Marker3D.new(); marker.name=id; add_child(marker); marker.position=p

func _asset(path:String,p:Vector3,yaw:float=0.,s:float=1.) -> Node3D:
	if not ResourceLoader.exists(path): return null
	var pack := load(path) as PackedScene
	if not pack: return null
	var item:=pack.instantiate() as Node3D
	if not item: return null
	add_child(item); item.position=p; item.rotation.y=yaw; item.scale*=s
	return item

var _grain_tex:Texture2D=null

func _grain() -> Texture2D:
	if _grain_tex:return _grain_tex
	var n:=FastNoiseLite.new()
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX
	n.frequency=0.35
	n.fractal_octaves=3
	var t:=NoiseTexture2D.new()
	t.width=256;t.height=256
	t.noise=n
	_grain_tex=t
	return t

var _detail_shader:Shader=null
func _mat(k:String) -> Material:
	if _mats.has(k): return _mats[k]
	var m:=StandardMaterial3D.new(); m.albedo_color=Color.from_string(C.get(k,"666666"),Color.WHITE)
	# Wet exposed iron, washed varnish, and absorbent rope/rice paper do not shine alike.
	m.roughness={"tin":.38,"rail":.61,"faded":.53,"wood":.71,"teak":.68,"rope":.97,"paper":.95}.get(k,.84)
	m.metallic=.22 if k=="tin" else 0.0
	# procedural surface detail in world space: planks, grain, seams, weathering.
	# shader params per material family; falls back to flat colour if the shader is missing.
	if true:
		if _detail_shader==null and ResourceLoader.exists("res://assets/shaders/detail_surface.gdshader"):
			_detail_shader=load("res://assets/shaders/detail_surface.gdshader")
		if _detail_shader!=null:
			var sm:=ShaderMaterial.new()
			sm.shader=_detail_shader
			sm.set_shader_parameter("base_color",Color.from_string(C.get(k,"666666"),Color.WHITE))
			# plank width / axis / grain / weathering tuned per material
			var cfg:Dictionary={
				"teak":[0.20,1.0,0.42,0.28,0.68], "wood":[0.24,1.0,0.5,0.3,0.74],
				"rail":[0.16,0.0,0.46,0.4,0.66], "honey":[0.22,1.0,0.4,0.2,0.72],
				"soil":[0.0,1.0,0.34,0.5,0.95], "mud":[0.0,1.0,0.3,0.44,0.97],
				"sand":[0.0,1.0,0.26,0.3,0.92], "reed":[0.09,0.0,0.55,0.35,0.86],
				"faded":[0.26,2.0,0.4,0.55,0.62], "paint":[0.26,2.0,0.35,0.5,0.6],
				"tile":[0.34,1.0,0.22,0.42,0.58], "tin":[0.42,2.0,0.18,0.5,0.42],
				"moss":[0.0,1.0,0.3,0.42,0.9], "ink":[0.2,1.0,0.3,0.45,0.7],
				"red":[0.2,1.0,0.35,0.35,0.66],
			}
			if true:
				var c:Array=cfg.get(k,[0.0,1.0,0.32,0.38,0.9])
				sm.set_shader_parameter("plank_width",c[0])
				sm.set_shader_parameter("plank_axis",c[1])
				sm.set_shader_parameter("grain_strength",c[2])
				sm.set_shader_parameter("weathering",c[3])
				sm.set_shader_parameter("rough",c[4])
			sm.set_shader_parameter("rough",{"tin":.38,"rail":.61,"faded":.53,"wood":.71,"teak":.68}.get(k,cfg.get(k,[0,0,0,0,.84])[4]) if cfg.has(k) else .84)
			_mats[k]=sm
			return sm
	_mats[k]=m; return m

func _group(geo:String,mat:String,t:Transform3D) -> void:
	var k:=geo+":"+mat
	if not _groups.has(k): _groups[k]=[]
	_groups[k].append(t)

func _block(p:Vector3, size:Vector3, mat:String, basis:Basis=Basis.IDENTITY) -> void:
	_group("box",mat,Transform3D(basis.scaled_local(size),p))

func _beam(a:Vector3,b:Vector3,r:float,mat:String) -> void:
	var ab:=b-a; var up:=ab.normalized()
	var side:=up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.FORWARD).normalized()
	_group("cylinder",mat,Transform3D(Basis(side,up,side.cross(up)).scaled_local(Vector3(r,ab.length(),r)),(a+b)*.5))

func _beam_taper(a:Vector3,b:Vector3,r:float,mat:String) -> void:
	# same beam on a tapered cylinder mesh — trunks narrow toward the tip like real
	# palms instead of reading as uniform-width pipes (the #1 cross-zone slop tell)
	var ab:=b-a; var up:=ab.normalized()
	var side:=up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.FORWARD).normalized()
	_group("cyltaper",mat,Transform3D(Basis(side,up,side.cross(up)).scaled_local(Vector3(r,ab.length(),r)),(a+b)*.5))

func _solid(p:Vector3,size:Vector3,basis:Basis=Basis.IDENTITY) -> void:
	var body:=StaticBody3D.new(); var cs:=CollisionShape3D.new(); var shape:=BoxShape3D.new()
	shape.size=size; cs.shape=shape; body.add_child(cs); add_child(body); body.transform=Transform3D(basis,p)

func _flush() -> void:
	var cube:=BoxMesh.new()
	var stem:=CylinderMesh.new(); stem.height=1.0; stem.top_radius=.91; stem.bottom_radius=1.; stem.radial_segments=8; stem.rings=1
	for k in _groups:
		var parts:=str(k).split(":")
		var stem_t:=CylinderMesh.new(); stem_t.height=1.0; stem_t.top_radius=.45; stem_t.bottom_radius=1.; stem_t.radial_segments=8; stem_t.rings=1
		var mesh:Mesh=cube if parts[0]=="box" else (stem_t if parts[0]=="cyltaper" else stem)
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=mesh; mm.instance_count=_groups[k].size()
		for i in mm.instance_count: mm.set_instance_transform(i,_groups[k][i])
		var item:=MultiMeshInstance3D.new(); item.multimesh=mm; item.material_override=_mat(parts[1])
		item.name="Village_"+parts[0]+"_"+parts[1]; add_child(item)
	_groups.clear()

func _pier_dressing() -> void:
	# rope-railed wharf edge along the south strip — reads as a working pier, not empty planks
	for i in range(7):
		var x:float=-7.6+float(i)*1.9
		_block(Vector3(x,.42,-14.85),Vector3(.09,.84,.09),"teak")
		if i<6:
			_beam(Vector3(x,.78,-14.85),Vector3(x+1.9,.72,-14.85),.035,"rope")
	# crate+jar clusters that read as cargo waiting for the morning boat
	_crate(Vector3(1.8,0,-13.1),.8,.6,.7)
	_crate(Vector3(2.15,0,-13.6),.6,.45,.55)
	_crate(Vector3(1.55,.6,-13.2),.5,.4,.5)
	for j in range(3):
		_block(Vector3(3.1+float(j)*.42,.28,-13.35+float(j%2)*.3),Vector3(.34,.56,.34),"sand")
	# a lamp on the hire-boat post so the travel interactable reads at night
	_block(Vector3(2.6,.95,-7.9),Vector3(.1,1.9,.1),"teak")
	_block(Vector3(2.6,1.95,-7.9),Vector3(.22,.3,.22),"paper")

func _market_dressing() -> void:
	# hanging produce + lamps under the stall awnings along the inner aisle
	for i in range(6):
		var rec:Array=STALLS[i]
		if i==1: continue
		var at:=Vector3(rec[0],0,rec[1])
		var basis:=Basis(Vector3.UP,deg_to_rad(rec[2]))
		# hanging produce at the awning edge: Blender-authored thai market goods
		var produce:=["res://assets/models/props/bananas.glb","res://assets/models/props/chilis.glb","res://assets/models/props/driedfish.glb","res://assets/models/props/goods_bag.glb"]
		for j in range(3):
			# organic vendor rows: uneven spacing, mixed heights, random tilt —
			# identical evenly-spaced discs facing one way was a procedural tell
			var lx:=-.85+float(j)*.72+float((i*5+j*11)%5-2)*0.06
			var pos:=at+basis*Vector3(lx,1.62,-1.15)
			var pp3:String=produce[(i+j)%produce.size()]
			if ResourceLoader.exists(pp3):
				var gscene:PackedScene=load(pp3)
				var g:=gscene.instantiate()
				add_child(g)
				g.position=pos+Vector3(0,-.20-float((i+j*3)%4)*0.07,0)
				g.rotation.y=float((i*7+j*13)%12)*0.52
				g.rotation.x=float((i*3+j*7)%5-2)*0.10
				g.rotation.z=float((i*2+j*5)%5-2)*0.08
				var drop:=Vector3(0,.28,0)
				_beam(pos+drop,pos+Vector3(0,.36,0),.02,"rope")
			else:
				_block(pos,Vector3(.16,.3,.16),"sand" if j%2 else "reed")
		# small warm lamp at every other stall mouth
		if i%2==0:
			_block(at+basis*Vector3(.9,1.5,-1.2),Vector3(.14,.2,.14),"paper")
		if i in [0,2,3] and ResourceLoader.exists("res://assets/models/props/basket.glb"):
			var bscene:PackedScene=load("res://assets/models/props/basket.glb")
			var bk:=bscene.instantiate()
			add_child(bk)
			bk.position=at+basis*Vector3(-.4+float(i)*.3,.78,-.30)
			bk.rotation.y=float(i)*1.3
	# audit offender: the aisle floor reads as one graybox slab. a real wet-market
	# walkway is mud-dark with wear: puddle glints, fish-crate stains, trampled
	# planks, debris bits — concentrated along the walking line and stall mouths.
	var fseed:=RandomNumberGenerator.new()
	fseed.seed=97531
	var psh:=Shader.new()
	psh.code="""
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
varying vec3 wp;
float hsh(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);}
float n2(vec2 p){
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hsh(i),hsh(i+vec2(1.0,0.0)),f.x),mix(hsh(i+vec2(0.0,1.0)),hsh(i+vec2(1.0,1.0)),f.x),f.y);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 q=floor(wp.xz*16.0)/16.0;
 float n=n2(q*0.58)*0.6+n2(q*1.9)*0.3+n2(q*4.2)*0.1;
 float puddle=smoothstep(0.56,0.74,n);
 float grime=smoothstep(0.32,0.52,n)*(1.0-puddle);
 float edge_x=1.0-smoothstep(2.0,3.1,abs(wp.x));
 float edge_z=1.0-smoothstep(5.4,6.9,abs(wp.z+2.0));
 float mask=edge_x*edge_z;
 vec3 mud_c=vec3(0.08,0.075,0.065);
 vec3 wet_c=vec3(0.14,0.24,0.29);
 vec3 sheen=mix(vec3(0.95,0.62,0.28),vec3(0.45,0.82,0.92),n2(q*0.35));
 ALBEDO=mix(mud_c,wet_c,puddle);
 EMISSION=sheen*puddle*0.16*mask;
 ROUGHNESS=mix(0.88,0.12,puddle);
 METALLIC=mix(0.0,0.18,puddle);
 ALPHA=(grime*0.26+puddle*0.56)*mask;
}"""
	var pmat:=ShaderMaterial.new(); pmat.shader=psh
	var wear:=MeshInstance3D.new()
	var wpm:=PlaneMesh.new(); wpm.size=Vector2(6.6,14.2)
	wear.mesh=wpm; wear.material_override=pmat
	wear.position=Vector3(0.0,0.032,-2.0)
	wear.name="Mkt_floor_wear"
	add_child(wear)
	# trampled planks and debris bits along stall mouths
	for di in range(14):
		var dx2:float=-3.4+fseed.randf()*6.8
		var dz2:float=-8.0+fseed.randf()*12.0
		if absf(dx2)<1.1: continue  # keep the walking line itself clear of hard clutter
		_block(Vector3(dx2,0.06,dz2),Vector3(0.1+fseed.randf()*0.24,0.025,0.05+fseed.randf()*0.1),"faded" if di%3 else "reed",Basis(Vector3.UP,fseed.randf()*TAU))

func _stall_back_dressing() -> void:
	# audit offender: stall BACKS face the walking aisle as blank pale cuboids while
	# all their detail fronts the canal. real market backs accumulate meter boxes,
	# cable runs, pasted notices, patch plates and grime — all shallow world-space
	# dressing on the aisle face, no GLB surgery needed.
	var rng:=RandomNumberGenerator.new()
	rng.seed=4451
	for i in STALLS.size():
		if i==1: continue
		var rec:Array=STALLS[i]
		var at:=Vector3(rec[0],0,rec[1])
		var basis:=Basis(Vector3.UP,deg_to_rad(rec[2]))
		# the aisle face is the stall's +z local side (backs face the walk spine)
		var face:Vector3=at+basis*Vector3(0,0,0.75)
		# electric meter box with a glass front and conduit down
		var mx:Vector3=face+basis*Vector3(float((i*7)%3-1)*0.5,0,0)
		_block(mx+Vector3(0,1.62,0),Vector3(.22,.34,.09),"tile",basis)
		_block(mx+Vector3(0,1.66,0.055),Vector3(.14,.12,.02),"ink",basis)
		_beam(mx+Vector3(0,1.45,0),mx+Vector3(0,0.6,0),.018,"ink")
		# pasted paper notices: layered, uneven, some peeling
		for pi3 in range(2+(i%2)):
			var pw:Vector3=face+basis*Vector3(-0.4+float(pi3)*0.35+rng.randf()*0.15,0,0)+Vector3(0,1.05+rng.randf()*0.5,0.03)
			_block(pw,Vector3(.2+rng.randf()*0.08,.26+rng.randf()*0.1,.012),"paper" if pi3%2 else "cream",basis)
		# a tin patch plate nailed over rot, low on the wall
		_block(face+basis*Vector3(0.3+rng.randf()*0.4,0,0)+Vector3(0,0.55+rng.randf()*0.3,0.02),Vector3(.34,.28,.015),"tin",basis)
		# grime bleed under the roofline seam
		_beam(Vector3(face.x-0.8,2.05,face.z),Vector3(face.x+0.8,2.05,face.z),.02,"ink")

func _village_dressing() -> void:
	# clotheslines between the first lane houses
	for lane in [[-4.55,17.6,-2.9,18.3],[3.2,21.4,4.5,22.2]]:
		var a:=Vector3(lane[0],1.9,lane[1]);var b:=Vector3(lane[2],1.85,lane[3])
		_beam(a,b,.012,"rope")
		for j in range(1,4):
			var f:=float(j)/4.0
			var pos:=a.lerp(b,f)+Vector3(0,-.16,0)
			_block(pos,Vector3(.28,.32,.03),["cream","paint","red","sand"][j%4])
	# rain jars rows under eaves
	for jr in [[-5.1,19.8],[-5.1,20.5],[4.9,24.6],[4.9,25.3]]:
		_block(Vector3(jr[0],.3,jr[1]),Vector3(.4,.6,.4),"sand")
		_block(Vector3(jr[0],.63,jr[1]),Vector3(.34,.06,.34),"moss")
	# potted plants at doorsteps
	for pp in [[-3.8,17.0],[3.9,21.0],[-3.6,26.2],[4.2,28.5]]:
		_block(Vector3(pp[0],.14,pp[1]),Vector3(.2,.26,.2),"tile")
		_block(Vector3(pp[0],.4,pp[1]),Vector3(.3,.3,.3),"leaf2")
	# a leaning bicycle against the lane fence — period village life
	_beam(Vector3(4.35,.5,30.2),Vector3(4.35,.55,31.1),.05,"ink")
	for wz in [30.25,31.05]:
		_block(Vector3(4.35,.32,wz),Vector3(.05,.62,.62),"ink")

func _landing() -> void:
	# North wharf wraps east along the canal; a west loading passage connects through two stalls.
	_solid(Vector3(-.18,-.19,-13.75),Vector3(15.82,.34,2.63))
	for i in 83:
		var x:float=-8.0+i*.192
		_block(Vector3(x,-.046,-13.75), Vector3(.183,.075,2.60),["wood","wood","teak","wood","wood"][i%5])
	for k in 19:
		var z:float=4.8-k*.99
		_block(Vector3(-7.10,-.06,z),Vector3(1.22,.08,.98),"teak" if k%4==0 else "wood")
	# Rope railing (west); it follows the actual edge rather than an invisible wall in the aisle.
	# Use the original post positions except at Mali's landward threshold.
	var west_a:=Vector3(-7.75,0,13.70);var west_b:=Vector3(-7.75,0,-12.57)
	for bay in 11:
		var a:=west_a.lerp(west_b,bay/11.0);var b:=west_a.lerp(west_b,(bay+1)/11.0)
		if a.z<=-3.95 or b.z>=-1.85: _fence(a,b,1)
		else:
			if a.z> -1.85:_fence(a,Vector3(-7.75,0,-1.85),1)
			if b.z< -3.95:_fence(Vector3(-7.75,0,-3.95),b,1)
	for seg in [[13.70,11.70],[9.90,2.20],[0.30,-1.85],[-3.95,-7.40],[-9.80,-14.93]]:
		_fence(Vector3(7.73,0,seg[0]),Vector3(7.73,0,seg[1]),maxi(1,int(absf(seg[0]-seg[1])/2.6)))
	# the south strip opens onto the village road: fences stop at the road edges
	_fence(Vector3(-7.75,0,13.64),Vector3(-3.4,0,13.64),3)
	_fence(Vector3(3.4,0,13.64),Vector3(7.73,0,13.64),3)
	_fence(Vector3(-8.04,0,-12.50),Vector3(-8.04,0,-15.06),1)
	_fence(Vector3(-8.04,0,-15.03),Vector3(7.72,0,-15.03),7)
	# Notice is attached to a sloping wooden display, with slips for upper / lower pier.
	for x in [1.52,2.25]: _beam(Vector3(x,0,-10.65),Vector3(x,1.67,-10.65),.048,"wood")
	_block(Vector3(1.89,1.25,-10.66),Vector3(.97,.71,.12),"teak")
	_evidence_paper("notice",Vector3(1.91,1.26,-10.588),Vector3(.70,.48,.024))
	for i in 5:
		_evidence_line("notice",Vector3(1.85,1.398-i*.068,-10.57),Vector3(.47-i*.019,.009,.008))
	_solid(Vector3(1.89,.79,-10.65),Vector3(.94,1.58,.18))
	# The salvage receipt is bound to the crate, not floating above the lane.
	_crate(Vector3(-3.55,0,-14.55),.92,.63,.68)
	_crate(Vector3(-4.42,0,-14.62),.76,.55,.54)
	_rice_sacks()
	_evidence_paper("crate",Vector3(-5.44,.945,-12.77),Vector3(.31,.014,.21),Basis(Vector3.UP,.19))
	for i in 3:
		_evidence_line("crate",Vector3(-5.5+i*.081,.952,-12.78),Vector3(.012,.007,.10))
	# Broken boom raised at shoulder height off the main walking line.
	_beam(Vector3(2.05,0,-13.83),Vector3(2.05,1.10,-13.83),.092,"teak")
	_beam(Vector3(2.04,.97,-13.83),Vector3(1.12,2.89,-13.83),.058,"red")
	_solid(Vector3(2.05,.5,-13.83),Vector3(.20,1.,.20))
	_asset("res://assets/models/props/boat_hull.glb",Vector3(-9.75,-.29,-10.69),-.12)
	# Set the booth on the existing wharf beyond the basket stall. Its open
	# ticket window faces the turn from the market lane onto the landing.
	var ticket_origin := Vector3(3.86,0,-13.23)
	var ticket_yaw := -1.02
	var ticket_basis := Basis(Vector3.UP,ticket_yaw)
	var booth := _asset("res://assets/models/districts/landing_booth.glb",ticket_origin,ticket_yaw)
	if booth: _light_ticket_window(booth)
	# Same blocker, rotated with the booth; keep the approach and dock lane open.
	_solid(ticket_origin+ticket_basis*Vector3(-.19,1.12,-.19),Vector3(1.76,2.25,1.48),ticket_basis)
	_water()
	_roof_runoff()

func _light_ticket_window(booth:Node3D) -> void:
	# Use the authored lantern on the right jamb. The fixture and ticket rolls
	# share a single mesh; only the globe uses column 2, row 3 of its 8x4 atlas.
	var fixture := booth.find_child("Ticket_rolls_and_shift_light",true,false) as MeshInstance3D
	if not fixture or not fixture.mesh: return
	var original := fixture.get_active_material(0) as StandardMaterial3D
	if not original: return
	var globe := original.duplicate() as StandardMaterial3D
	globe.emission_enabled=true
	globe.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	globe.emission=Color("#ffca89")
	globe.emission_energy_multiplier=.68
	globe.emission_texture=preload("res://assets/lighting/booth_lamp_glass_mask.png")
	fixture.set_surface_override_material(0,globe)

	# Exit the existing lower cap, aim at the service shelf and the near plinth.
	# Short, unshadowed cone: no competing pool at the posted notice or canal.
	var spill := SpotLight3D.new()
	spill.name="Shift_lantern_counter_spill"
	fixture.add_child(spill)
	spill.position=Vector3(.82,1.791,.59)
	spill.basis=Basis.looking_at(Vector3(-.25,-.416,.205),Vector3.UP)
	spill.light_color=Color("#ffd6a5")
	spill.light_energy=.70
	spill.light_specular=.28
	spill.spot_range=1.85
	spill.spot_angle=49.
	spill.spot_angle_attenuation=1.35
	spill.spot_attenuation=1.3
	spill.shadow_enabled=false

func _rice_sacks() -> void:
	# Rice filled in coarse woven bags, with a printed stripe and tied ends. The
	# stamped receipt lies on the top bag, not on the box beneath the shipment.
	var mesh_builder:=SurfaceTool.new(); mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in [[Vector3(-5.45,.64,-12.79),.81,.53,.30,.10],[Vector3(-6.40,.55,-13.14),.65,.42,.29,-.18],[Vector3(-6.23,.54,-12.77),.64,.40,.28,.20]]:
		var p:Vector3=line[0];var w:float=line[1];var d:float=line[2];var h:float=line[3];var angle:float=line[4]
		var rings: Array[Vector3]=[]
		for j in 7:
			var f:=j/6.
			var radius:float=[.72,.88,1.0,.99,.90,.71,.14][j]
			for k in 20:
				var a:=TAU*k/20.;var cs:=cos(a);var sn:=sin(a)
				var pinch:=1.-.065*pow(cos(3.*a+f*.5),6.)*f
				var v:=Vector3(signf(cs)*pow(absf(cs),.72)*w*.5*radius*pinch,h*f,signf(sn)*pow(absf(sn),.72)*d*.5*radius*pinch)
				rings.append(p+v.rotated(Vector3.UP,angle))
		for j in 6:
			for k in 20:
				var a:int=j*20+k;var b:int=j*20+(k+1)%20
				var col:=Color("#8f8060") if k%4 else Color("#7e6f52")
				if k==3 or k==13: col=Color("#4e5f50")
				_tri(mesh_builder,rings[a],rings[b],rings[a+20],col)
				_tri(mesh_builder,rings[b],rings[b+20],rings[a+20],col)
		for k in 20: _tri(mesh_builder,rings[120+k],rings[120+(k+1)%20],p+Vector3.UP*(h+.008),Color("#847557"))
		_beam(p+Vector3(-w*.54,.10,.04),p+Vector3(-w*.45,.18,.04),.023,"rope")
	var bags:=MeshInstance3D.new(); bags.mesh=mesh_builder.commit()
	var cloth:=StandardMaterial3D.new();cloth.vertex_color_use_as_albedo=true;cloth.roughness=.98;cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	bags.material_override=cloth;bags.name="RiceFreightBundles";add_child(bags)
func _crate(p:Vector3,w:float,h:float,d:float) -> void:
	_block(p+Vector3(0,h*.5,0),Vector3(w*.94,h*.90,d*.94),"teak")
	for n in 5:
		var x:float=(n-2)*w*.194
		_block(p+Vector3(x,h-.014,0),Vector3(w*.18,.038,d),"wood" if n%3 else "honey")
	for s in [-1,1]:
		for y in [h*.12,h*.86]: _block(p+Vector3(0,y,s*d*.5),Vector3(w,.10,.034),"honey")
		_block(p+Vector3(s*w*.38,h*.5,d*.49),Vector3(.046,h,.036),"tin")
	_solid(p+Vector3(0,h*.50,0),Vector3(w,h,d))

func _fence(a:Vector3,b:Vector3,count:int) -> void:
	var b1:=Basis(Vector3.UP,-atan2(b.z-a.z,b.x-a.x))
	_solid((a+b)*.5+Vector3.UP*.40,Vector3(a.distance_to(b),.80,.095),b1)
	for i in count+1:
		var p:=a.lerp(b,float(i)/count)
		_beam(p-Vector3.UP*.25,p+Vector3.UP*.88,.056,"rail")
		if i==count: continue
		var q:=a.lerp(b,float(i+1)/count)
		var mid:Vector3=(p+q)*.5
		for h in [.38,.72]:
			_beam(p+Vector3.UP*h,mid+Vector3.UP*(h-.065),.017,"rope")
			_beam(mid+Vector3.UP*(h-.065),q+Vector3.UP*h,.017,"rope")

func _entrance_shutter() -> void:
	# Retractable half-height hand-lift grille, installed between the entrance
	# posts on the raised street; you can see the market and where you are going.
	var z := 10.28
	# Closed neighbouring shopfronts flank the sliding grille. The player
	# enters its aperture, not an unmarked opening beside it.
	for s in [-1,1]:
		_solid(Vector3(s*4.78,.64,z),Vector3(5.91,1.28,.15))
		for j in 4:
			var x:float=s*(1.85+j*1.93)
			_beam(Vector3(x,-.05,z),Vector3(x,1.49,z),.063,"teak")
		for h in [.32,.94,1.36]: _block(Vector3(s*4.78,h,z),Vector3(5.91,.114,.075),"wood")
		for j in 25:
			var x:float=s*(1.90+j*.229)
			_block(Vector3(x,.80,z-.062),Vector3(.105,1.17,.035),"reed" if j%5 else "honey")
	for side in [-1,1]:
		var x:float=side*1.75
		_block(Vector3(x,1.45,z),Vector3(.12,2.9,.15),"ink")
		_solid(Vector3(x,1.45,z),Vector3(.12,2.9,.15))
		_block(Vector3(x,.58,z+.12),Vector3(.17,.23,.07),"faded")
	_block(Vector3(0,2.84,z),Vector3(3.69,.22,.30),"ink")
	_shutter=Node3D.new(); _shutter.name="OperatingMarketShutter"; add_child(_shutter); _shutter.position=Vector3(0,2.74,z)
	var slats:=MultiMesh.new(); var sm:=BoxMesh.new(); sm.size=Vector3(3.40,.069,.082)
	slats.transform_format=MultiMesh.TRANSFORM_3D; slats.mesh=sm; slats.instance_count=18
	for i in 18: slats.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0,-.08-i*.136,0)))
	var mesh:=MultiMeshInstance3D.new(); mesh.multimesh=slats; mesh.material_override=GateHardware.slat_surface(); _shutter.add_child(mesh)
	var bottom:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=Vector3(3.41,.11,.11); bottom.mesh=bm; bottom.material_override=_mat("wood"); _shutter.add_child(bottom); bottom.position.y=-2.48
	for x in [-.73,.73]:
		var rib:=MeshInstance3D.new(); var rm:=BoxMesh.new(); rm.size=Vector3(.035,2.47,.028); rib.mesh=rm; rib.material_override=_mat("tin"); _shutter.add_child(rib); rib.position=Vector3(x,-1.25,-.02)
	_shutter_collision=StaticBody3D.new(); var cs:=CollisionShape3D.new(); var shape:=BoxShape3D.new(); shape.size=Vector3(3.46,2.65,.15); cs.shape=shape
	_shutter_collision.add_child(cs); add_child(_shutter_collision); _shutter_collision.position=Vector3(0,1.37,z)
	_gate_hardware=GateHardware.new();_gate_hardware.name="MarketLatchAssembly";add_child(_gate_hardware)
	_gate_hardware.build(self,_shutter)


func _approach_village() -> void:
	# Raised market strip steps down onto packed-earth road running south
	# through the stilt-house row. The road bends east at the shrine and ends
	# in dense scrub: a natural boundary instead of a visible wall.
	_solid(Vector3(0,-.28,26.5),Vector3(5.6,.30,26.0))
	# safety ground under the whole village bowl: wandering off the road must never
	# become a rectangular pit you cannot climb out of
	_solid(Vector3(0,-.56,9.0),Vector3(40.0,.28,70.0))
	# temple/school/paddy outskirts: the bowl slab stops at z44 but the districts
	# run to z60 — orbiting the temple stepped straight into the void
	_solid(Vector3(8.0,-.56,52.0),Vector3(36.0,.28,20.0))
	# entry ramp: smoothes the step down from the market strip so walking in never snags
	for step_i in 5:
		var rz:float=13.35+step_i*.34
		var ry:float=-.02-step_i*.055
		_solid(Vector3(0,ry,rz),Vector3(6.2,.12,.36))
	for i in 44:
		var z:float=13.9+i*.60
		# organic road: the centerline wanders, width breathes, mud gaps break the runway
		var wx:float=sin(z*0.31)*0.55+sin(z*0.83+1.7)*0.3
		var ww:float=3.9+sin(z*0.47+0.6)*0.7
		if i%11==5:  # every 11th segment is a worn mud gap
			_block(Vector3(wx,-.135,z),Vector3(ww*0.75,.07,.5),"mud")
		elif i%7==2:  # sparse plank crossings only where feet actually need them
			_block(Vector3(wx,-.125,z),Vector3(ww*(0.55+0.2*sin(z*1.3)),.10,.55),"soil")
		else:  # wet mud lane base dominates — rain country
			_block(Vector3(wx,-.13,z),Vector3(ww,.085,.55),"mud" if i%3 else "soil")
	# scattered flat stones and plank patches — irregular spacing, no metronome
	var pz:float=14.4
	var pi:=0
	while pz<37.0:
		pz+=0.9+float((pi*37)%11)*0.14
		_block(Vector3((-1.2+float((pi*13)%5)*0.55),-.065,pz),Vector3(.5+float(pi%3)*0.14,.045,.4),"rail" if pi%4==0 else "moss")
		pi+=1
	# reed/grass tufts fringe the marsh bowl — breaks the flat shader plane up close.
	# deterministic layout, keeps the road (|x|<3.2 z 13..40) and walkways clear.
	var tuft:=MeshInstance3D.new()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tuft_count:=0
	for ti in range(170):
		var tx:float=-19.0+float((ti*37)%38)+float((ti*13)%7)*0.13
		var tz:float=-26.0+float((ti*53)%66)+float((ti*7)%5)*0.17
		if absf(tx)<3.4 and tz>12.0: continue
		# market strip and lane corridor must stay clear — reeds in a walked market read as noise
		if tz>-15.0 and tz<15.0 and absf(tx)<9.5: continue
		var th:float=0.48+float((ti*11)%5)*0.14
		var tw:float=0.055+float((ti*5)%4)*0.02
		var lean:float=float((ti*3)%5-2)*0.05
		# thin bending blades in a clump — wide equilateral fins read mechanical
		for blade in range(6):
			var bx:float=tx+float((ti+blade*7)%5-2)*0.05
			var bz:float=tz+float((ti+blade*11)%5-2)*0.05
			var ang:float=float((ti+blade*29)%8)*0.785
			var dx:float=cos(ang)*tw; var dz:float=sin(ang)*tw
			var gcol:=Color(0.16+float((ti+blade)%4)*0.02,0.21+float((ti+blade*3)%4)*0.02,0.12,1.0)
			var y0:float=-0.40; var y1:float=y0+th+float(blade%3)*0.09
			var bl:float=lean+float((ti+blade*5)%7-3)*0.07
			# two-segment blade: base triangle plus a bent tip sliver for organic droop
			var midy:float=y0+(y1-y0)*0.55
			st.set_color(gcol)
			st.add_vertex(Vector3(bx-dx,y0,bz-dz))
			st.set_color(gcol)
			st.add_vertex(Vector3(bx+dx,y0,bz+dz))
			st.set_color(gcol*0.92)
			st.add_vertex(Vector3(bx+bl*0.4,midy,bz+bl*0.24))
			st.set_color(gcol*0.92)
			st.add_vertex(Vector3(bx+dx*0.55,midy*0.995,bz+dz*0.55))
			st.set_color(gcol)
			st.add_vertex(Vector3(bx+bl*0.4,midy,bz+bl*0.24))
			st.set_color(Color(0.30,0.30,0.20,1.0) if blade==0 else gcol*0.8)
			st.add_vertex(Vector3(bx+bl,y1,bz+bl*0.6))
		tuft_count+=1
	st.generate_normals()
	tuft.mesh=st.commit()
	var tmat:=StandardMaterial3D.new()
	tmat.vertex_color_use_as_albedo=true
	tmat.cull_mode=BaseMaterial3D.CULL_DISABLED
	tmat.roughness=0.95
	tuft.material_override=tmat
	tuft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tuft)
	# stilt houses flank the road, fronts facing inward
	var rows:=[[-4.7,15.8,2.3,1.7,-1],[4.6,17.9,2.5,1.8,1],[-4.9,22.6,2.7,1.9,-1],[4.8,24.4,2.2,1.6,1],[-4.6,29.4,2.4,1.7,-1],[4.7,31.0,2.6,2.0,1],[-4.8,35.6,2.2,1.6,-1]]
	for i in rows.size():
		var v:Array=rows[i]
		# house fronts face the road: west-side houses face +x, east-side face -x
		var face_ang:float=(PI/2 if v[0]<0 else -PI/2)+((i*29)%7-3)*0.045
		var jx:float=v[0]+((i*17)%5-2)*0.45*(1 if v[0]<0 else -1)
		var jz:float=v[1]+((i*23)%5-2)*0.55
		_shelter(Vector3(jx,-.42,jz),v[2],v[3],i+2,face_ang)
		_solid(Vector3(jx+v[4]*(v[2]-.2),-.5,jz),Vector3(.5,3.2,v[3]*2.1))
	# road narrows east at the end: detailed spirit shrine (tiered roof, chofa
	# finials, gold trim, offering figurines) replacing the stacked-box version
	var sh:Node3D=SpiritShrine.instantiate()
	sh.scale=Vector3(0.62,0.62,0.62)
	sh.position=Vector3(0,-.42,37.8)
	add_child(sh)
	for side in [-1,1]:
		_beam(Vector3(side*.4,-.1,38.35),Vector3(side*.4,.55,38.35),.022,"teak")
	_solid(Vector3(0,.6,37.8),Vector3(1.2,1.5,1.0))
	# audit: the shrine approach read as generic timber because nothing sacred is
	# visible through the fence at night. a tended spirit house in 2547 Thailand
	# always has a warm flame, gold-red cloth, and offerings at its foot.
	var shl:=OmniLight3D.new()
	shl.light_color=Color("#ffb056")
	shl.light_energy=2.4
	shl.omni_range=7.0
	shl.omni_attenuation=1.5
	shl.position=Vector3(0,0.75,38.1)
	add_child(shl)
	# red-gold cloth strips tied at the shrine base — small saturated accents that
	# catch the flame light and mark the spot as sacred from twenty meters
	_block(Vector3(-.28,.32,38.28),Vector3(.1,.3,.03),"red",Basis(Vector3.UP,0.2))
	_block(Vector3(.24,.28,38.3),Vector3(.09,.24,.03),"red",Basis(Vector3.UP,-0.3))
	_block(Vector3(0,.36,38.32),Vector3(.12,.2,.025),"honey")
	# offering bowls at the foot: water, rice, a candle stub
	_block(Vector3(-.16,.02,38.42),Vector3(.11,.07,.11),"cream")
	_block(Vector3(.13,.02,38.44),Vector3(.1,.06,.1),"cream")
	_block(Vector3(.0,.05,38.48),Vector3(.035,.1,.035),"paper")
	# raised offering ledge before the shrine foot: the focal cluster reads as one
	# tended altar instead of scattered trinkets in the mud
	_block(Vector3(0,.14,38.55),Vector3(.62,.06,.22),"teak")
	for ob in [-0.2,0.0,0.2]:
		_block(Vector3(ob,.2,38.55),Vector3(.1,.05,.1),"cream")
	# incense sticks in a sand pot, ember tips catching the light
	_block(Vector3(-.3,.2,38.55),Vector3(.09,.1,.09),"sand")
	for ii in range(3):
		_block(Vector3(-.3+float(ii)*.025,.3,38.55),Vector3(.008,.09,.008),"rail")
	# large gold-red cloth draped at the shrine entrance frame — the one strong
	# sacred color note visible through the fence from the lane
	_block(Vector3(0,.75,38.18),Vector3(.34,.5,.03),"red")
	_block(Vector3(0,.98,38.18),Vector3(.4,.08,.035),"honey")
	# boundary scrub wall and far fencing beyond the shrine
	for i in 26:
		# spacing/lean jitter: identical gaps + identical lean direction is what makes
		# a varied-height fence still read as machine-spaced from twenty meters
		var x:float=-9.0+i*.72+(float(i*37%11)/11.0-.5)*.22
		_beam(Vector3(x,-.3,40.6+i%3*.21),Vector3(x+.12*(1.0 if i%2 else -0.7),1.3+i%4*.35,40.7+(float(i*13%7)/7.0-.5)*.14),.09,"rail")
		# audit: bare posts read as placeholder rails. real village fence posts have
		# angled rain caps and rope bindings where the rails tie in
		var ptop:float=1.3+i%4*.35
		var ptz:float=40.7+(float(i*13%7)/7.0-.5)*.14
		var ptx:float=x+.12*(1.0 if i%2 else -0.7)
		_block(Vector3(ptx,ptop+.045,ptz),Vector3(.13,.09,.13),"faded",Basis(Vector3.UP,i*0.7))
		if i%2==0:
			_beam(Vector3(ptx-.11,ptop*.52,ptz),Vector3(ptx+.11,ptop*.52+.02,ptz),.014,"rope")
	# rails tie the shrine-back fence into one barrier
	for ry in [0.45,0.95]:
		_beam(Vector3(-9.05,ry,40.62),Vector3(9.4,ry+0.06,40.7),.035,"teak")
	for i in 18:
		var z:float=14.2+i*1.5+(float(i*29%9)/9.0-.5)*.5
		_beam(Vector3(-8.8,-.3,z),Vector3(-8.7+(float(i*17%5)/5.0-.5)*.3,1.1+i%3*.3,z+.2),.085,"rail")
		_beam(Vector3(8.8,-.3,z),Vector3(8.7-(float(i*23%5)/5.0-.5)*.3,1.15+i%4*.28,z-.15),.085,"rail")
	for ry2 in [0.42,0.9]:
		_beam(Vector3(-8.78,ry2,14.0),Vector3(-8.72,ry2+0.05,40.4),.033,"teak")
		_beam(Vector3(8.78,ry2,14.0),Vector3(8.72,ry2+0.04,40.4),.033,"teak")
	# boundary wall splits for the temple path: semi-open continuation south-east
	_solid(Vector3(-6.0,.8,41.2),Vector3(8.0,3.4,1.2))
	_solid(Vector3(6.8,.8,41.2),Vector3(6.4,3.4,1.2))
	# ground collision for the new districts so nothing falls through the world
	_solid(Vector3(8,-.56,48),Vector3(22,.28,18))
	_solid(Vector3(-11,-.50,-6),Vector3(12,.3,8))
	_solid(Vector3(12,-.48,-20),Vector3(14,.3,10))
	_solid(Vector3(-9.2,.8,27.5),Vector3(1.2,3.4,28))
	_solid(Vector3(9.2,.8,27.5),Vector3(1.2,3.4,28))
	# lamp posts flank the village road entrance and midpoint — warm glow marks the path
	for lamp in [Vector3(-3.05,0,14.4),Vector3(3.05,0,14.4),Vector3(-2.9,0,25.0),Vector3(2.9,0,34.0)]:
		_beam(lamp,lamp+Vector3(0,2.45,0),.045,"teak")
		_beam(lamp+Vector3(0,2.45,0),lamp+Vector3((1 if lamp.x<0 else -1)*.5,2.42,0),.03,"teak")
		var lx:float=lamp.x+(1 if lamp.x<0 else -1)*.5
		_block(Vector3(lx,2.18,lamp.z),Vector3(.13,.22,.13),"honey")
	# CC0 prop dressing: real crates/barrels/cart replace procedural boxes; bamboo
	# clusters root the canal edge in Thai wetland
	var cc0:={}
	for cp in [["crate","res://assets/models/props/cc0_crate.glb"],["barrel","res://assets/models/props/cc0_barrel.glb"],["bamboo","res://assets/models/props/cc0_bamboo.glb"],["cart","res://assets/models/props/cc0_cart.glb"],["bleaf","res://assets/models/props/cc0_bambooleaf.glb"]]:
		if ResourceLoader.exists(cp[1]): cc0[cp[0]]=load(cp[1])
	if cc0.has("crate"):
		for cr in [[Vector3(-7.5,0.02,-13.0),0.4],[Vector3(-6.9,0.02,-13.5),1.1],[Vector3(6.2,0.02,-12.8),2.2],[Vector3(2.9,-0.30,18.9),0.7],[Vector3(-6.2,0.02,-13.9),1.9]]:
			var c:Node3D=cc0.crate.instantiate()
			c.position=cr[0]; c.rotation.y=cr[1]
			add_child(c)
	if cc0.has("barrel"):
		for br in [[Vector3(-7.8,0.02,-12.5),0.0],[Vector3(5.7,0.02,-13.6),1.3],[Vector3(-5.6,0.02,6.6),0.8]]:
			var b:Node3D=cc0.barrel.instantiate()
			b.position=br[0]; b.rotation.y=br[1]
			add_child(b)
	if cc0.has("cart"):
		var cart:Node3D=cc0.cart.instantiate()
		cart.position=Vector3(5.9,0.0,7.8); cart.rotation.y=-0.5
		add_child(cart)
	if cc0.has("bamboo"):
		# each cluster is a clump of 4-5 leaning culms, not one bare pole
		var brng:=RandomNumberGenerator.new()
		brng.seed=119
		for bm in [[Vector3(-8.5,-0.2,15.5),0.3],[Vector3(8.6,-0.2,20.5),1.7],[Vector3(-8.4,-0.2,28.5),2.9],[Vector3(8.5,-0.2,35.5),0.9],[Vector3(-8.6,-0.2,36.8),2.1]]:
			for ci in 5:
				var bb:Node3D=cc0.bamboo.instantiate()
				# neon-green culms read plastic at night — knock them toward rain-olive
				for bmi in bb.find_children("*","MeshInstance3D",true,false):
					var bm2:Material=(bmi as MeshInstance3D).get_active_material(0)
					if bm2 is StandardMaterial3D:
						var bd:StandardMaterial3D=bm2.duplicate()
						bd.albedo_color=Color(0.84,0.92,0.72)
						(bmi as MeshInstance3D).set_surface_override_material(0,bd)
				var offa:=brng.randf()*TAU
				var offr:=brng.randf()*0.45
				bb.position=bm[0]+Vector3(cos(offa)*offr,0,sin(offa)*offr)
				bb.rotation.y=brng.randf()*TAU
				bb.rotation.x=brng.randf_range(-0.06,0.06)
				bb.rotation.z=brng.randf_range(0.02,0.12)*(1 if ci%2 else -1)
				var bsc:=brng.randf_range(0.65,1.1)
				bb.scale=Vector3.ONE*bsc
				add_child(bb)
			# foliage crowns: CC0 leaf clusters hovering at clump tops
			if cc0.has("bleaf"):
				for lj in 6:
					var lf:Node3D=cc0.bleaf.instantiate()
					for lmi in lf.find_children("*","MeshInstance3D",true,false):
						var lm:Material=(lmi as MeshInstance3D).get_active_material(0)
						if lm is StandardMaterial3D:
							var ld:StandardMaterial3D=lm.duplicate()
							ld.albedo_color=Color(0.76,0.95,0.68)
							(lmi as MeshInstance3D).set_surface_override_material(0,ld)
					var la:=brng.randf()*TAU
					lf.position=bm[0]+Vector3(cos(la)*brng.randf_range(0.2,0.75),brng.randf_range(2.2,4.1),sin(la)*brng.randf_range(0.2,0.75))
					lf.rotation.y=brng.randf()*TAU
					lf.scale=Vector3.ONE*brng.randf_range(0.28,0.5)
					lf.rotation.x=brng.randf_range(-0.35,0.35)
					add_child(lf)
	# simple plank bridge over the roadside ditch at mid-road
	for i in 7:
		_block(Vector3(-2.9+i*.16,-.02,24.4),Vector3(.15,.05,1.7),"wood")
	# a couple of road-side props: baskets, pots, a lean-to cart
	_crate(Vector3(2.9,-.30,18.9),.62,.44,.55)
	_crate(Vector3(-2.7,-.30,29.6),.54,.38,.49)
	# lived-in scatter: clutter drifts toward the stair feet and road edges — the lane
	# read as swept-empty brochure space before.
	var clutter:=[[-3.3,16.6],[3.1,20.3],[-3.6,24.1],[3.4,27.2],[-3.2,31.8],[2.9,34.4],[-3.7,36.1],[3.2,15.4],[-2.9,21.7],[3.6,30.1]]
	for ci in clutter.size():
		var c=clutter[ci]
		var ox:float=c[0]+((ci*19)%5-2)*0.22
		var oz:float=c[1]+((ci*31)%5-2)*0.3
		if ci%3==0:
			_crate(Vector3(ox,-.31,oz),.44+0.1*(ci%2),.32,.4+0.08*(ci%3))
		elif ci%3==1:
			_block(Vector3(ox,-.28,oz),Vector3(.34,.5,.34),"sand")  # water jar
			_block(Vector3(ox,-.01,oz),Vector3(.38,.05,.38),"moss")
		else:
			_block(Vector3(ox,-.33,oz),Vector3(.5,.22,.4),"reed")  # basket
			_block(Vector3(ox+0.28,-.35,oz+0.2),Vector3(.3,.14,.3),"reed")
	_beam(Vector3(3.4,-.28,25.9),Vector3(3.4,.72,25.9),.05,"teak")
	_beam(Vector3(4.5,-.28,25.9),Vector3(4.5,.72,25.9),.05,"teak")
	_block(Vector3(3.95,.74,25.9),Vector3(1.5,.07,1.2),"reed")

func gate_is_passable()->bool:
	return is_instance_valid(_shutter_collision) and _shutter_collision.collision_layer==0

func open_shutter() -> void:
	if _opened or not is_instance_valid(_shutter): return
	_opened=true
	var motion:=create_tween()
	_gate_hardware.animate_release(motion)
	motion.tween_callback(func():_gate_hardware.finish_hand();gate_unlatched.emit())
	# At scale .31 the bottom rail is above 1.94 m, taller than the
	# 1.74 m player capsule. Maintain the blocker until then, even with W held.
	motion.tween_property(_shutter,"scale:y",.31,.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	motion.tween_callback(func():_shutter_collision.set_deferred("collision_layer",0))
	motion.tween_property(_shutter,"scale:y",.075,.21).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _roof_runoff() -> void:
	# Narrow drip curtains belong to particular eaves. No screen-wide rain or
	# particles in the covered stalls: the player can watch it from shelter.
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying vec4 tint;
void vertex(){
 tint=INSTANCE_CUSTOM;
 float drip=fract(TIME*(0.82+0.55*tint.y)+tint.x);
 VERTEX.y -= drip*(1.9+0.48*tint.z);
 VERTEX.x += 0.065*drip;
}
void fragment(){ ALBEDO=vec3(.66,.75,.76); ALPHA=.15+.13*tint.w; }
"""
	var rain:=ShaderMaterial.new();rain.shader=shader
	var drop:=BoxMesh.new();drop.size=Vector3(.009,.102,.009);drop.material=rain
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=drop;mm.instance_count=66
	for i in mm.instance_count:
		var stall:Array=STALLS[i%6];var yaw:=Basis(Vector3.UP,deg_to_rad(stall[2]))
		var local:=Vector3(-1.63+float(i/6)*.32,2.48+.12*sin(i*.71),1.13)
		var pos:=Vector3(stall[0],0,stall[1])+yaw*local
		if i%6==1: pos=_mali_house.transform*Vector3(-2.55+float(i/6)*.51,2.54,-1.83)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		mm.set_instance_custom_data(i,Color(fposmod(i*.618,1.),fposmod(i*.249,1.),fposmod(i*.716,1.),fposmod(i*.319,1.)))
	var drops:=MultiMeshInstance3D.new();drops.multimesh=mm;drops.name="Eave_water";drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(drops)

func _water() -> void:
	var water:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float surge=0.0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;
 float phase=dot(p,vec2(.39,5.42))+.59*sin(p.x*1.7+p.y*.51)+TIME*(.86+surge*2.2);
 float wave=sin(phase)+.49*sin(dot(p,vec2(-1.53,9.3))-TIME*(.56+surge*1.4));
 float ripple=smoothstep(.82-surge*.25,1.33,wave)*(.53+.47*sin(p.x*1.37+.43*p.y));
 // Only the lamp on the booth's canal face and the open northern sky leave trails.
 // World-space ripples break each trail. No mirror pass, screen read or extra plane.
 float drift=.28*sin(p.y*.53+TIME*.19);
 float lamp=(1.-smoothstep(.18,1.7,abs(p.x-3.8+drift)))*(1.-smoothstep(.7,8.,abs(p.y+17.2)));
 float gap=(1.-smoothstep(.3,3.6,abs(p.x+8.3+drift)))*(1.-smoothstep(1.,13.,abs(p.y+19.8)));
 vec3 body=mix(vec3(.016,.043,.055),vec3(.038,.072,.085),.48+.22*wave);
 // surge water is floodwater: silt-brown, bright with torn foam
 body=mix(body,vec3(.052,.038,.024),surge*.62);
 ALBEDO=body; EMISSION=ripple*(lamp*vec3(.23,.128,.047)+gap*vec3(.026,.048,.062))+surge*ripple*vec3(.030,.033,.030);
 ROUGHNESS=.62-.12*ripple; METALLIC=.04;
 NORMAL=normalize(NORMAL+vec3(.019*cos(phase),.0,.028*sin(p.y*4.3+TIME)));
}"""
	water.shader=shader
	var p:=MeshInstance3D.new(); var plane:=PlaneMesh.new(); plane.size=Vector2(160,100); p.mesh=plane
	p.material_override=water; p.name="Khlong_current"; add_child(p); p.position=Vector3(0,-.36,-39)

func _sluice_structure() -> void:
	# Backup sluice at the canal edge west of the pier: a timber gate frame with a
	# half-raised wooden gate plate. The greased gear mounts on its windlass post.
	var cx:float=-3.6; var cz:float=-14.8
	for sx in [-1,1]:
		_beam(Vector3(cx+sx*.42,-.5,cz),Vector3(cx+sx*.42,1.15,cz),.06,"teak")
	_beam(Vector3(cx-.5,1.1,cz),Vector3(cx+.5,1.1,cz),.05,"teak")
	_block(Vector3(cx,-.28,cz+.12),Vector3(.72,.7,.09),"wood")
	for i in 4:
		_block(Vector3(cx,-.52+i*.19,cz+.17),Vector3(.78,.05,.05),"rail")
	# windlass drum across the posts at hand height
	var drum:=MeshInstance3D.new()
	var dm:=CylinderMesh.new()
	dm.top_radius=.07;dm.bottom_radius=.07;dm.height=.62;dm.radial_segments=10
	drum.mesh=dm
	drum.material_override=_mat("teak")
	add_child(drum)
	drum.position=Vector3(cx,.78,cz)
	drum.rotation.z=PI/2
	_solid(Vector3(cx,.4,cz+.42),Vector3(1.1,1.7,.34))
	# audit: the sluice reads as blank boards. a working water gate has a grease
	# pipe, a handle wheel on the windlass shaft end, chain down to the gate plate,
	# and a waterline stain — cheap marks of use in world space
	# chain from the drum down to the gate plate edge
	for ci2 in range(5):
		_block(Vector3(cx-.18,-.28+float(ci2)*.2,cz+.05),Vector3(.03,.09,.02),"rail",Basis(Vector3.UP,float(ci2)*0.5))
	# handle wheel at the windlass shaft end: ring + spokes
	var hw2:=MeshInstance3D.new()
	var hwm:=TorusMesh.new(); hwm.inner_radius=.09; hwm.outer_radius=.14
	hw2.mesh=hwm; hw2.material_override=_mat("rail")
	hw2.position=Vector3(cx+.42,.78,cz)
	hw2.rotation.y=PI/2
	hw2.name="Sluice_wheel"
	add_child(hw2)
	for sp2 in range(3):
		var ang2:=float(sp2)*PI/3
		_beam(Vector3(cx+.42,.78,cz),Vector3(cx+.42,.78+sin(ang2)*.12,cz+cos(ang2)*.12),.012,"rail")
	# grease pipe down the post
	_beam(Vector3(cx-.42,.95,cz),Vector3(cx-.42,.2,cz+.1),.022,"rail")
	# algae waterline stain across the gate frame base
	_block(Vector3(cx,-.42,cz+.14),Vector3(.95,.06,.05),"moss")

func _lboxm(parent:Node3D,p:Vector3,size:Vector3,mat:Material,ry:float=0.0,rx:float=0.0) -> void:
	var mi:=MeshInstance3D.new()
	var bm:=BoxMesh.new(); bm.size=size; mi.mesh=bm
	mi.material_override=mat
	parent.add_child(mi)
	mi.position=p
	mi.rotation.y=ry; mi.rotation.x=rx

func _lbox(parent:Node3D,p:Vector3,size:Vector3,mat:String,ry:float=0.0,rx:float=0.0) -> MeshInstance3D:
	var mi:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=size; mi.mesh=bm
	mi.material_override=_mat(mat); mi.position=p; mi.rotation.y=ry; mi.rotation.x=rx
	parent.add_child(mi); return mi

var _shared_vc_mat: StandardMaterial3D = null
var _shared_lit_win_mat: StandardMaterial3D = null
var _shared_grime_mat: StandardMaterial3D = null
var _house_mat_cache: Dictionary = {}

func _get_vc_mat() -> StandardMaterial3D:
	if _shared_vc_mat == null:
		_shared_vc_mat = StandardMaterial3D.new()
		_shared_vc_mat.vertex_color_use_as_albedo = true
		_shared_vc_mat.roughness = 0.88
	return _shared_vc_mat

func _get_lit_win_mat() -> StandardMaterial3D:
	if _shared_lit_win_mat == null:
		_shared_lit_win_mat = StandardMaterial3D.new()
		_shared_lit_win_mat.albedo_color = Color("#b06824")
		_shared_lit_win_mat.emission_enabled = true
		_shared_lit_win_mat.emission = Color("#f0a442")
		_shared_lit_win_mat.emission_energy_multiplier = 1.35
	return _shared_lit_win_mat

func _get_grime_mat() -> StandardMaterial3D:
	if _shared_grime_mat == null:
		_shared_grime_mat = StandardMaterial3D.new()
		_shared_grime_mat.albedo_color = Color(0.05, 0.045, 0.04, 0.42)
		_shared_grime_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_grime_mat.roughness = 1.0
		_shared_grime_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _shared_grime_mat

func _st_box(st: SurfaceTool, pos: Vector3, size: Vector3, col: Color, ry: float = 0.0, rx: float = 0.0) -> void:
	var b := Basis.IDENTITY
	if ry != 0.0: b = b.rotated(Vector3.UP, ry)
	if rx != 0.0: b = b.rotated(Vector3.RIGHT, rx)
	var xf := Transform3D(b, pos)
	var h := size * 0.5
	var c := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z),
		Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z),
		Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	var faces := [
		[4, 5, 6, 7, Vector3(0, 0, 1)],
		[1, 0, 3, 2, Vector3(0, 0, -1)],
		[5, 1, 2, 6, Vector3(1, 0, 0)],
		[0, 4, 7, 3, Vector3(-1, 0, 0)],
		[7, 6, 2, 3, Vector3(0, 1, 0)],
		[0, 1, 5, 4, Vector3(0, -1, 0)],
	]
	for f in faces:
		var n: Vector3 = b * (f[4] as Vector3)
		st.set_color(col); st.set_normal(n)
		for idx in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(xf * (c[f[idx]] as Vector3))

func _st_cyl(st: SurfaceTool, pos: Vector3, r: float, h: float, col: Color, taper: float = 1.0, rot_z: float = 0.0, segs: int = 8) -> void:
	var b := Basis.IDENTITY if rot_z == 0.0 else Basis.IDENTITY.rotated(Vector3.FORWARD, rot_z)
	var hy := h * 0.5
	var rt := r * taper
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := pos + b * Vector3(cos(a0) * r, -hy, sin(a0) * r)
		var p1 := pos + b * Vector3(cos(a1) * r, -hy, sin(a1) * r)
		var p2 := pos + b * Vector3(cos(a1) * rt, hy, sin(a1) * rt)
		var p3 := pos + b * Vector3(cos(a0) * rt, hy, sin(a0) * rt)
		var n := b * Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		st.set_color(col); st.set_normal(n)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p2)
		st.add_vertex(p0); st.add_vertex(p2); st.add_vertex(p3)
		st.set_normal(b * Vector3.UP)
		st.add_vertex(pos + b * Vector3(0, hy, 0)); st.add_vertex(p3); st.add_vertex(p2)

func _house_dressing(h:Node3D,vw:float,vd:float,vfh:float,vwh:float,variant:int) -> void:
	# Batched into HouseTrim + HouseLitWindows + HouseGrime (max 3 draws vs ~22).
	var hw:float=vw/2.0; var hd:float=vd/2.0
	var wy:float=vfh+vwh*0.58
	var seed:int=variant*17+3
	var st_trim := SurfaceTool.new(); st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_lit := SurfaceTool.new(); st_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_grime := SurfaceTool.new(); st_grime.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_lit := false
	var c_ink := Color.from_string(C["ink"], Color.DARK_SLATE_GRAY)
	var c_teak := Color.from_string(C["teak"], Color.SADDLE_BROWN)
	var c_wood := Color.from_string(C["wood"], Color.SIENNA)
	var c_faded := Color.from_string(C["faded"], Color.DARK_SLATE_GRAY)
	var c_rail := Color.from_string(C["rail"], Color.BURLYWOOD)
	var pmats:Array=[c_faded,c_rail,c_wood]
	for wx in [-hw*0.52, hw*0.78]:
		if absf(wx-0.9)<0.75: continue
		var lit:bool=(seed+int(wx*10))%2==1 or (seed+variant)%3==0
		if lit:
			_st_box(st_lit,Vector3(wx,wy,-hd-0.01),Vector3(0.46,0.58,0.05),Color.WHITE)
			has_lit = true
		else:
			_st_box(st_trim,Vector3(wx,wy,-hd-0.01),Vector3(0.58,0.72,0.05),c_ink)
		for fx in [-0.33,0.33]: _st_box(st_trim,Vector3(wx+fx,wy,-hd-0.02),Vector3(0.07,0.82,0.07),c_teak)
		_st_box(st_trim,Vector3(wx,wy+0.4,-hd-0.02),Vector3(0.73,0.07,0.07),c_teak)
		_st_box(st_trim,Vector3(wx,wy-0.4,-hd-0.02),Vector3(0.73,0.07,0.07),c_teak)
		if (seed+int(wx*10))%3==0:
			_st_box(st_trim,Vector3(wx+0.44,wy,-hd-0.16),Vector3(0.5,0.72,0.03),c_faded,0.5)
		else:
			_st_box(st_trim,Vector3(wx,wy,-hd-0.03),Vector3(0.5,0.66,0.02),c_wood)
	var sx:float=hw if variant%2==0 else -hw
	_st_box(st_trim,Vector3(sx+(0.01 if variant%2==0 else -0.01),wy,0.2),Vector3(0.05,0.62,0.5),c_ink)
	_st_box(st_trim,Vector3(sx,wy,0.2),Vector3(0.04,0.56,0.44),c_wood)
	for pi2 in range(2+variant%2):
		var px:float=-hw+0.6+float((seed+pi2*41)%int(vw*10))/10.0*0.8
		var pz:float=hd+0.02
		var pw:float=0.16+float((seed+pi2*13)%3)*0.05
		_st_box(st_trim,Vector3(px-0.4,vfh+vwh*0.3+float((seed+pi2*7)%4)*0.18,pz),Vector3(pw,0.9+float(pi2%2)*0.5,0.025),pmats[(seed+pi2)%3],0.0,(float((seed+pi2*3)%5)-2.0)*0.012)
	for cx2 in [-hw+0.05, hw-0.05]:
		_st_box(st_trim,Vector3(cx2,vfh+vwh*0.5,-hd-0.015),Vector3(0.11,vwh,0.075),c_teak)
	var bx:float=-hw+0.42
	while bx<hw-0.2:
		if absf(bx-0.9)>0.62:
			_st_box(st_trim,Vector3(bx,vfh+vwh*0.5,-hd-0.008),Vector3(0.045,vwh*0.96,0.03),c_wood)
		bx+=0.42+float((seed+int(bx*20))%3)*0.07
	var trim_mi := MeshInstance3D.new()
	trim_mi.name = "HouseTrim"
	trim_mi.mesh = st_trim.commit()
	trim_mi.material_override = _get_vc_mat()
	h.add_child(trim_mi)
	if has_lit:
		var lit_mi := MeshInstance3D.new()
		lit_mi.name = "HouseLitWindows"
		lit_mi.mesh = st_lit.commit()
		lit_mi.material_override = _get_lit_win_mat()
		lit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(lit_mi)
	for wx2 in [-hw*0.52, hw*0.78]:
		if absf(wx2-0.9)<0.75: continue
		_st_box(st_grime,Vector3(wx2+0.05,wy-vwh*0.32,-hd-0.004),Vector3(0.5,vwh*0.42,0.012),Color.WHITE)
	_st_box(st_grime,Vector3(0,vfh+vwh*0.1,-hd-0.004),Vector3(vw*0.94,vwh*0.2,0.012),Color.WHITE)
	var gm_mi := MeshInstance3D.new()
	gm_mi.name = "HouseGrime"
	gm_mi.mesh = st_grime.commit()
	gm_mi.material_override = _get_grime_mat()
	gm_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(gm_mi)

func _house_interior(h:Node3D,vw:float,vd:float,vfh:float,_vporch:float,variant:int) -> void:
	# Batched into 1 single cullable HouseInterior mesh per house (was ~48 meshes!).
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood:=Color("#4a3a28")
	var wood2:=Color("#5c4a34")
	var wooddark:=Color("#382c1e")
	var matgrass:=Color("#6a5c38")
	var hw:float=vw/2.0
	var hd:float=vd/2.0
	var fl:float=vfh
	var trot:float=float((variant*29)%7-3)*0.04
	_st_box(st,Vector3(-1.2,fl+0.76,-0.3),Vector3(0.95,0.05,0.6),wood2,trot)
	for lx in [-0.4,0.4]:
		for lz in [-0.24,0.24]:
			_st_box(st,Vector3(-1.2+lx,fl+0.38,-0.3+lz),Vector3(0.06,0.74,0.06),wood,trot)
	_st_cyl(st,Vector3(-1.42,fl+0.82,-0.42),0.035,0.09,Color("#7a7a72"))
	_st_cyl(st,Vector3(-1.0,fl+0.795,-0.2),0.09,0.02,Color("#8a8478"),0.85)
	var cx:float=hw-0.55
	var cz:float=hd-0.42
	_st_box(st,Vector3(cx,fl+0.62,cz),Vector3(0.7,1.24,0.42),wood)
	_st_box(st,Vector3(cx,fl+0.95,cz-0.215),Vector3(0.6,0.5,0.015),wood2)
	_st_box(st,Vector3(cx,fl+0.42,cz-0.215),Vector3(0.6,0.34,0.015),wood2)
	_st_box(st,Vector3(cx-0.15,fl+0.95,cz-0.23),Vector3(0.035,0.035,0.03),wooddark)
	_st_box(st,Vector3(cx+0.15,fl+0.95,cz-0.23),Vector3(0.035,0.035,0.03),wooddark)
	_st_box(st,Vector3(cx,fl+0.42,cz-0.23),Vector3(0.12,0.03,0.03),wooddark)
	_st_box(st,Vector3(cx+0.12,fl+1.28,cz),Vector3(0.3,0.07,0.28),Color("#5e4c5a"))
	_st_box(st,Vector3(cx+0.12,fl+1.33,cz),Vector3(0.26,0.05,0.24),Color("#4c5a5e"))
	_st_cyl(st,Vector3(cx-0.16,fl+1.32,cz+0.05),0.05,0.1,Color("#6a5a42"),0.9)
	var mx:float=-(hw-0.75)
	var mz:float=hd-0.55
	_st_box(st,Vector3(mx,fl+0.025,mz),Vector3(0.85,0.045,1.5),matgrass,float((variant*17)%5-2)*0.03)
	_st_box(st,Vector3(mx,fl+0.085,mz+0.55),Vector3(0.45,0.09,0.3),Color("#7a6a52"))
	_st_box(st,Vector3(mx+0.1,fl+0.075,mz-0.35),Vector3(0.5,0.07,0.45),Color("#4a5a6a"))
	var kx:float=hw-0.8
	var kz:float=-(hd-0.6)
	_st_cyl(st,Vector3(kx,fl+0.26,kz),0.22,0.52,Color("#5a4632"),0.82)
	_st_cyl(st,Vector3(kx,fl+0.545,kz),0.16,0.04,wooddark)
	_st_cyl(st,Vector3(kx-0.45,fl+0.16,kz+0.1),0.14,0.2,Color("#3a3a38"),0.9)
	for i in range(3):
		_st_cyl(st,Vector3(kx+0.3,fl+0.06+i*0.055,kz+0.28),0.028,0.5,Color("#4a3a26"),1.0,PI/2)
	var sx2:float=-(hw-0.4)
	var sz2:float=-0.2
	_st_box(st,Vector3(sx2,fl+1.15,sz2),Vector3(0.06,0.04,0.8),wood)
	_st_box(st,Vector3(sx2+0.04,fl+1.19,sz2-0.2),Vector3(0.09,0.05,0.14),Color("#6a5a42"))
	_st_cyl(st,Vector3(sx2+0.05,fl+1.22,sz2+0.15),0.035,0.1,Color("#7a7258"))
	_st_box(st,Vector3(-0.3,fl+1.3,-(hd-0.1)),Vector3(0.28,0.5,0.02),Color("#5a4a5e"),0.05)
	var int_mi := MeshInstance3D.new()
	int_mi.name = "HouseInterior"
	int_mi.mesh = st.commit()
	int_mi.material_override = _get_vc_mat()
	int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	int_mi.visibility_range_end = 18.0
	h.add_child(int_mi)

func _shelter(p:Vector3,w:float,d:float,variant:int,face:float=999.0) -> void:
	# Blender stilt houses: 4 distinct styles (size/palette/roof/porch differ per variant)
	# with interior furniture, enterable via staircase through the front door gap.
	var scenes:Array=[StiltHouse,HouseV1,HouseV2,HouseV3]
	var h:Node3D=(scenes[variant%4] as PackedScene).instantiate()
	var vw:float=[4.8,5.3,4.2,5.0][variant%4]
	var vd:float=[4.0,4.4,3.6,4.1][variant%4]
	var vfh:float=1.7
	var vwh:float=[1.9,2.05,1.8,1.9][variant%4]
	var vporch:float=[1.3,1.6,0.9,1.4][variant%4]
	var sc:float=(1.72*w)/4.6
	h.scale=Vector3(sc,sc,sc)
	var jit:float=1.0+((variant*37)%5-2)*0.02
	h.scale*=jit
	h.position=p+Vector3(0,-.55,0)
	if face>900.0: h.rotation.y=(variant%4)*PI/2+((variant*13)%7-3)*0.03
	else: h.rotation.y=face
	add_child(h)
	_house_dressing(h,vw,vd,vfh,vwh,variant)
	_house_interior(h,vw,vd,vfh,vporch,variant)
	# Cached weathered roof & wood materials (4 variants instead of duplicating per surface!)
	var vkey := variant % 4
	var dim:float=0.52+float((vkey*23)%5)*0.07
	var tones:Array=[Color("#8a8578"),Color("#5c4f42"),Color("#96794f"),Color("#6e6558")]
	var wt:float=0.28+float((vkey*31)%4)*0.12
	for mi3 in h.find_children("*","MeshInstance3D",true,false):
		var hm:=mi3 as MeshInstance3D
		if hm.name in ["HouseTrim","HouseLitWindows","HouseGrime","HouseInterior"]: continue
		for si3 in hm.get_surface_override_material_count():
			var rm:=hm.get_surface_override_material(si3)
			if rm==null: rm=hm.mesh.surface_get_material(si3) if hm.mesh else null
			if rm is StandardMaterial3D and rm.resource_name in ["zinc_roof","zinc_rust","teak","teak_dark","teak_light","darkwood","wornwood","pale"]:
				var ck := "%s_%d" % [rm.resource_name, vkey]
				if not _house_mat_cache.has(ck):
					var dm3:StandardMaterial3D=(rm as StandardMaterial3D).duplicate()
					if rm.resource_name in ["zinc_roof","zinc_rust"]:
						dm3.albedo_color=dm3.albedo_color.lerp(Color("#4a4440"),dim)
					else:
						dm3.albedo_color=dm3.albedo_color.lerp(tones[vkey],wt)
					_house_mat_cache[ck] = dm3
				hm.set_surface_override_material(si3,_house_mat_cache[ck])
	# --- collision in the instance's local space (inherits scale/rotation):
	# floor slab at stilt height, wall band with front door gap, stairs ramp.
	# front/stairs face -z locally (glTF conversion); door gap at x~0.9,z~-vd/2
	var body:=StaticBody3D.new()
	h.add_child(body)
	var door_x:float=0.9
	var hw:float=vw/2; var hd:float=vd/2
	# floor: covers interior + porch (front is +z local — scan-proven)
	_hcol(body,Vector3(0,vfh-0.04,vporch/2-0.2),Vector3(vw+0.4,0.09,vd+vporch+0.4))
	# back wall (-z local since front is +z)
	_hcol(body,Vector3(0,vfh+vwh/2,-hd),Vector3(vw,vwh,0.1))
	# side walls
	_hcol(body,Vector3(-hw,vfh+vwh/2,0),Vector3(0.1,vwh,vd))
	_hcol(body,Vector3(hw,vfh+vwh/2,0),Vector3(0.1,vwh,vd))
	# front wall (+z): two segments leaving the door gap at door_x width .84
	var fx0:float=-hw; var fx1:float=door_x-1.05; var fx2:float=door_x+1.05; var fx3:float=hw
	_hcol(body,Vector3((fx0+fx1)/2,vfh+vwh/2,hd),Vector3(fx1-fx0,vwh,0.1))
	_hcol(body,Vector3((fx2+fx3)/2,vfh+vwh/2,hd),Vector3(fx3-fx2,vwh,0.1))
	# front wall lintel above door
	_hcol(body,Vector3(door_x,vfh+vwh-0.1,hd),Vector3(1.16,0.2,0.1))
	# world-space climb ramp — probe-verified climbable; spans ground to porch lip.
	var sc2:float=h.scale.x
	var floor_h:float=vfh*sc2
	var run_len:float=floor_h/0.62
	var slope_len:float=sqrt(floor_h*floor_h+run_len*run_len)+0.3
	var pitch:float=atan2(floor_h,run_len)
	var lip_local:=Vector3(door_x,vfh+0.06,(hd*0.4))
	var foot_local:=Vector3(door_x,0.02,(hd+vporch+run_len/sc2*0.9))
	var lip_w:Vector3=h.global_transform*lip_local
	var foot_w:Vector3=h.global_transform*foot_local
	var mid_w:Vector3=(lip_w+foot_w)*0.5
	var span:Vector3=lip_w-foot_w; span.y=0
	var yaw_r:float=atan2(span.x,span.z)
	var inward:Vector3=lip_w-foot_w
	inward.y=0
	var cp:Array=get_meta("climb_points",[]) 
	cp.append({"foot":foot_w+Vector3(0,0.15,0),"lip":lip_w+Vector3(0,0.1,0),"in":lip_w+inward.normalized()*2.0})
	set_meta("climb_points",cp)
	var rb:=StaticBody3D.new()
	add_child(rb)
	rb.global_position=Vector3(mid_w.x,(lip_w.y+foot_w.y)*0.5-0.06,mid_w.z)
	var rcs:=CollisionShape3D.new()
	var rbox:=BoxShape3D.new(); rbox.size=Vector3(2.1,0.1,slope_len+0.5)
	rcs.shape=rbox
	rb.add_child(rcs)
	rb.rotation.y=yaw_r
	rcs.rotation.x=-pitch
	# interior loot anchors: table top + cabinet top in world space for main.gd
	var tbl:=Node3D.new(); tbl.name="loot_table_"+str(variant)+"_"+str(h.get_instance_id()%97)
	tbl.position=Vector3(-1.2,vfh+0.82,-0.3)
	h.add_child(tbl)
	var cab:=Node3D.new(); cab.name="loot_cabinet_"+str(variant)+"_"+str(h.get_instance_id()%97)
	cab.position=Vector3(hw-0.55,vfh+1.18,hd-0.42)
	h.add_child(cab)

func _walkway(a:Vector3,b:Vector3) -> void:
	# stilted plank RAMP across the marsh: the controller has no auto-step, so the deck
	# slopes from lane height (b end, top -0.02) down to the marsh at the stair base
	# (a end, top -0.40) — walkable both ways; this is also the way back out of the marsh.
	var dir:=b-a; dir.y=0.0
	var len:=dir.length()
	if len<0.8: return
	dir/=len
	var theta:=atan2(-dir.z,dir.x)
	var rise:=0.38  # -0.40 at a -> -0.02 at b
	var pitch:=atan2(rise,len)
	var yaw:=Basis(Vector3.UP,theta)
	var basis:=yaw*Basis(Vector3.FORWARD,pitch)
	var mid:=(a+b)*0.5
	var midy:=-0.21  # deck top at midpoint averages the two ends
	_solid(Vector3(mid.x,midy-0.05,mid.z),Vector3(len+0.6,0.1,1.25),basis)
	# slat visuals follow the slope
	var n:=int(len/0.34)
	for k in n:
		var t:=(k+0.5)/n
		var pos:=a.lerp(b,t)
		var sy:=-0.40+rise*t+0.022
		_block(Vector3(pos.x,sy,pos.z),Vector3(0.24,0.045,1.18),"reed" if k%3 else "teak",yaw*Basis(Vector3.FORWARD,pitch))
	var npost:=int(len/1.6)+1
	for k in npost+1:
		var t2:=float(k)/npost
		var p2:=a.lerp(b,t2)
		var sy2:=-0.40+rise*t2
		for side2 in [-0.5,0.5]:
			var off2:Vector3=Vector3(-dir.z,0.0,dir.x)*side2
			_block(Vector3(p2.x+off2.x,sy2-0.25,p2.z+off2.z),Vector3(0.09,0.62,0.09),"teak")

func _hcol(body:StaticBody3D,local_pos:Vector3,size:Vector3) -> void:
	var cs:=CollisionShape3D.new()
	var sh:=BoxShape3D.new(); sh.size=size
	cs.shape=sh
	body.add_child(cs)
	cs.position=local_pos

func _village() -> void:
	# From the market you look across flooded lanes to one working neighbourhood,
	# not a row of repeated facades. Small houses face the water; larger backs
	# frame the main gate and leave its entrance distinguishable.
	var houses := [[-16,-9,2.6,1.9],[-17,1.6,2.,1.6],[-14.5,10.7,2.4,1.5],[-10.8,-24.4,3.25,2.1],[.0,-27.0,2.6,1.85],[10.3,-24.2,2.1,1.55],[13.8,-8.6,2.7,2.1],[13.9,1.25,2.1,1.75],[12.6,10.8,3.,1.70]]
	for i in houses.size():
		var v:Array=houses[i]
		# face the front/stairs toward the village lane: players must SEE the way in.
		# local front is -z; rotation.y theta puts it along (-sin t, -cos t).
		var to_lane:Vector3=Vector3(0,0,v[1])-Vector3(v[0],0,v[1])
		if abs(v[1])>20.0: to_lane=Vector3(v[0],0,0)-Vector3(v[0],0,v[1])  # southern rows face the village heart
		var face_ang:float=atan2(-to_lane.x,-to_lane.z)+((i*13)%7-3)*0.02
		_shelter(Vector3(v[0],-.03,v[1]),v[2],v[3],i,face_ang)
		# raised plank walkway from the lane edge to the stair base — the flooded-lane
		# vernacular; without it the houses read as decoration across water.
		var front:=Vector3(-sin(face_ang),0,-cos(face_ang))
		var hpos:=Vector3(v[0],0.0,v[1])
		var stair_base:=hpos+front*3.4
		var lane_pt:Vector3
		if abs(v[1])>20.0:
			lane_pt=Vector3(clampf(v[0],-6.5,6.5),0.0,-12.6*signf(v[1]))
		else:
			lane_pt=Vector3(8.6*signf(v[0]),0.0,v[1])
		_walkway(stair_base,lane_pt)
	for v in [[-24,0,18,62],[2,-39,62,25],[21,1,21,60],[1,24,47,15]]:
		_block(Vector3(v[0],-.42,v[1]),Vector3(v[2],.61,v[3]),"moss")
	# the giant moss slabs read as flat carpet without surface variation — scatter
	# irregular worn-earth and dark wet patches across the bowl so the ground has
	# a story: traffic wear near the lane, damp rot under the stilt houses
	for gi in range(70):
		var gx:float=-22.0+float((gi*37)%45)+float((gi*11)%5)*0.31
		var gz:float=-37.0+float((gi*53)%78)+float((gi*7)%7)*0.23
		# keep the walked lane spine mostly clear — patches belong at the edges
		if absf(gx)<2.6 and gz>12.0 and gz<39.0: continue
		var gw:float=0.9+float((gi*13)%6)*0.55
		var gd:float=0.7+float((gi*17)%5)*0.62
		var gmat:String="mud" if gi%3==0 else ("soil" if gi%3==1 else "leaf")
		_block(Vector3(gx,-.105,gz),Vector3(gw,.02,gd),gmat)
	# Batched village palms (35) & broadleaf trees (10) via MultiMeshInstance3D under VillageFoliage
	var foliage_root := Node3D.new()
	foliage_root.name = "VillageFoliage"
	add_child(foliage_root)
	var _add_mm_group := func(glb_paths: Array, xf_groups: Array, tint: Color, cast_off: bool) -> void:
		for vi in glb_paths.size():
			var xfs: Array = xf_groups[vi]
			if xfs.is_empty() or not ResourceLoader.exists(str(glb_paths[vi])): continue
			var tmp: Node3D = (load(str(glb_paths[vi])) as PackedScene).instantiate()
			for mi_n in tmp.find_children("*", "MeshInstance3D", true, false):
				var src_mi := mi_n as MeshInstance3D
				if src_mi.mesh == null: continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = src_mi.mesh
				mm.instance_count = xfs.size()
				for ii in xfs.size():
					mm.set_instance_transform(ii, xfs[ii] as Transform3D)
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				if cast_off:
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var surf_n: int = src_mi.mesh.get_surface_count()
				if surf_n == 1:
					var pm: Material = src_mi.get_active_material(0)
					if pm is StandardMaterial3D:
						var pd: StandardMaterial3D = (pm as StandardMaterial3D).duplicate()
						pd.albedo_color = (pm as StandardMaterial3D).albedo_color * tint
						mmi.material_override = pd
				foliage_root.add_child(mmi)
			tmp.free()
	var palm_paths := ["res://assets/models/flora/palm_v0.glb","res://assets/models/flora/palm_v1.glb","res://assets/models/flora/palm_v2.glb"]
	var palm_xfs: Array = [[], [], []]
	for i in 35:
		var x: float; var z: float
		if i < 12:
			x = -19.0 - 2.7 * sin(i * 2.13); z = -26.0 + i * 4.3
		elif i < 24:
			x = -30.0 + (i - 12) * 5.12; z = -29.0 - 3.0 * cos(i * 2.7)
		else:
			x = 15.0 + 2.9 * sin(i * 1.43); z = -22.0 + (i - 24) * 4.6
		var psc := 0.75 + 0.3 * ((i * 37) % 10) / 10.0
		var pb := Basis(Vector3.UP, i * 0.73).scaled_local(Vector3.ONE * psc)
		palm_xfs[i % 3].append(Transform3D(pb, Vector3(x, -0.10, z)))
	_add_mm_group.call(palm_paths, palm_xfs, Color(0.86, 0.94, 0.78), true)
	var tree_paths := ["res://assets/models/flora/tree_v0.glb","res://assets/models/flora/tree_v1.glb","res://assets/models/flora/tree_v2.glb"]
	var tree_spots := [[-10.6,13.2],[10.4,16.8],[-10.9,21.5],[10.8,27.5],[-10.5,33.0],[9.9,36.4],[-3.2,41.9],[3.6,42.4],[-10.2,17.9],[10.5,31.2]]
	var tree_xfs: Array = [[], [], []]
	for ti in tree_spots.size():
		var v: Array = tree_spots[ti]
		var tsc := 0.55 + 0.35 * ((ti * 29) % 10) / 10.0
		var tb := Basis(Vector3.UP, ti * 1.13).scaled_local(Vector3.ONE * tsc)
		tree_xfs[ti % 3].append(Transform3D(tb, Vector3(v[0], -0.42, v[1])))
	_add_mm_group.call(tree_paths, tree_xfs, Color(1.02, 1.06, 0.96), true)
	# Catchment gutters and a hand-operated water-level board on the pier.
	for side in [-1,1]:
		for i in 9:
			var z:float=11.9-i*.32
			_block(Vector3(side*2.26,-.012,z),Vector3(.22,.035,.31),"mud")
	for j in 12:
		_block(Vector3(-7.97,.05+j*.112,-14.61),Vector3(.148 if j%3==0 else .09,.023,.026),"ink")
	_block(Vector3(-7.99,.51,-14.64),Vector3(.20,2.12,.064),"paper")
	_block(Vector3(-8.01,.44,-14.68),Vector3(.24,2.3,.05),"teak")
	# Narrow pools at the two pier cues, never a camera-attached fill. World
	# layer only: these fixtures cannot wash out the hand-held recorder.
	_pier_spill("Notice_paper_bounce", Vector3(2.87,2.17,-9.82),Vector3(1.87,1.12,-10.60),Color("#d2c69d"),1.24,3.6,52.)
	_pier_spill("Canal_silver_edge",Vector3(-8.56,2.75,-15.75),Vector3(-7.02,1.14,-14.22),Color("#8fa9b8"),1.05,4.4,39.)

func _pier_spill(label:String,source:Vector3,fall:Vector3,tint:Color,energy:float,reach:float,spread:float)->void:
	var l:=SpotLight3D.new();l.name=label;add_child(l)
	l.position=source;l.basis=Basis.looking_at(fall-source,Vector3.UP)
	l.light_color=tint;l.light_energy=energy;l.light_specular=.47;l.light_cull_mask=1
	l.spot_range=reach;l.spot_angle=spread;l.spot_angle_attenuation=.83;l.spot_attenuation=1.
	l.shadow_enabled=false

func _palm(s:SurfaceTool,base:Vector3,h:float,phase:float) -> void:
	var a:=base;var b:=base+Vector3(.27*cos(phase),h*.45,.23*sin(phase));var c:=base+Vector3(.91*cos(phase),h,.58*sin(phase))
	_beam_taper(a,b,.2,"rail"); _beam_taper(b,c,.17,"rail")
	for j in 16:
		var m:float=phase+j*TAU/16.; var d:=Vector3(cos(m),0,sin(m)); var r:=Vector3(-d.z,0,d.x)
		# fronds at varied elevations read as a crown, not a flat cutout disc
		var pitch:float=-.12+.5*sin(j*2.3+phase)
		var dp:Vector3=(d*cos(pitch)+Vector3.UP*sin(pitch)).normalized()
		var span:=2.3+.6*cos(m+j)
		# denser leaflets: sparse wide triangles read as angular paper cutouts,
		# overlapping narrow ones feather into a wet palm crown
		for k in 12:
			var u:=float(k)/12.;var v:float=float(k+1)/12.
			var pa:=c+dp*span*u+Vector3.UP*(.66*sin(u*PI)-u*u*.9)
			var pb:=c+dp*span*v+Vector3.UP*(.66*sin(v*PI)-v*v*.9)
			var color:Color=[Color("#546b45"),Color("#42604a"),Color("#31493a")][(j+k)%3]
			for side in [-1,1]:
				var tip:Vector3=pa+r*side*(.045+.17*sin((u+.08)*PI))+dp*.28-Vector3.UP*.2
				# Prune only far-bank leaflets that would pass through the rebuilt grocery.
				var leaflet_box:=AABB(pa,Vector3.ZERO).expand(pb).expand(tip)
				if not leaflet_box.intersects(AABB(Vector3(-16.97,.15,-5.62),Vector3(9.08,7.55,5.77))):
					_tri(s,pa,pb,tip,color)

func _tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	var n:Vector3=(c-a).cross(b-a).normalized()
	for v in [a,b,c]:
		s.set_normal(n);s.set_color(col);s.add_vertex(v)

func _atmosphere() -> void:
	var env:=Environment.new(); env.background_mode=Environment.BG_SKY
	var sky:=Sky.new();var skyshader:=Shader.new()
	skyshader.code="""
shader_type sky;
float hsh(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);}
float noise2(vec2 p){
 vec2 d=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hsh(d),hsh(d+vec2(1,0)),f.x),mix(hsh(d+vec2(0,1)),hsh(d+vec2(1,1)),f.x),f.y);
}
void sky(){
 vec3 d=EYEDIR;
 float alt=clamp(d.y,0.,1.);
 vec2 uv=d.xz/(.18+alt)*.74;
 vec2 drift=vec2(TIME*.008,TIME*.0025);
 float n=.56*noise2(uv*1.5+vec2(.3,1.7)+drift)+.29*noise2(uv*3.9+drift*2.2)+.15*noise2(uv*8.3-drift*1.4);
 vec2 scud_uv=uv*vec2(2.6,4.8)+vec2(TIME*.045,TIME*.006);
 float scud=smoothstep(.45,.9,noise2(scud_uv))*(1.-smoothstep(.03,.32,d.y));
 float bank = smoothstep(.24,.78,n);
 // Dramatic orange-teal storm dusk horizon (POSTAL: Brain Damaged inspired contrast)
 float west = pow(max(dot(d,normalize(vec3(-.48,.08,-.82))),0.),2.6);
 float south = pow(max(dot(d,normalize(vec3(.25,.05,.92))),0.),3.0);
 vec3 horizon=mix(vec3(.26,.34,.39),vec3(.86,.42,.20),0.45+0.45*max(west,south*0.75));
 vec3 zenith=mix(vec3(.075,.155,.215),vec3(.18,.32,.38),bank);
 vec3 cloud=mix(zenith,vec3(.52,.29,.22),bank*(1.-smoothstep(.06,.45,alt))*0.52);
 cloud=mix(cloud,vec3(.05,.10,.14),scud*.62);
 vec3 c=mix(horizon,cloud,smoothstep(-.02,.38,d.y));
 COLOR=c;
}
"""
	var sky_mat:=ShaderMaterial.new();sky_mat.shader=skyshader; sky.sky_material=sky_mat;sky.radiance_size=Sky.RADIANCE_SIZE_64; env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("#466c82"); env.ambient_light_energy=.60
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES; env.tonemap_exposure=1.12
	env.adjustment_enabled=true; env.adjustment_contrast=1.10; env.adjustment_saturation=1.18
	env.glow_enabled=true; env.glow_intensity=0.32; env.glow_bloom=0.10; env.glow_hdr_threshold=1.15
	# Depth fog starts beyond the market: the interior, paperwork, and hands receive none.
	env.fog_enabled=true;env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=22.;env.fog_depth_end=125.;env.fog_depth_curve=1.5
	env.fog_density=.008;env.fog_light_color=Color("#3a5968");env.fog_sky_affect=0.0
	env.fog_aerial_perspective=0.;env.fog_sun_scatter=0.
	_sky=WorldEnvironment.new(); _sky.environment=env; add_child(_sky)
	_sun=DirectionalLight3D.new(); _sun.light_color=Color("#8ebcd9"); _sun.light_energy=.48; _sun.rotation_degrees=Vector3(-32,38,0); _sun.light_specular=.55
	_sun.shadow_enabled=true; _sun.directional_shadow_max_distance=26.; _sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_sun)


func _pbd_map_dressing() -> void:
	# Phase 6: iconic Thai retro neon signage, utility poles, sagging overhead cables,
	# market festoon string-lights, striped tarps, corrugated flood barricades,
	# sandbag walls, vivid blue drums, and embankment boulders.
	# Every light keeps shadow_enabled=false and omni_range>=9.5 so active_shadows stays 1.
	var place := func(path: String, pos: Vector3, ry: float = 0.0, sc: float = 1.0, nm: String = "") -> Node3D:
		if not ResourceLoader.exists(path):
			return null
		var nd: Node3D = (load(path) as PackedScene).instantiate()
		if nm != "":
			nd.name = nm
		nd.position = pos
		nd.rotation.y = ry
		nd.scale = Vector3.ONE * sc
		add_child(nd)
		return nd

	var pbd_light := func(pos: Vector3, col: Color, energy: float, rng: float) -> void:
		var ol := OmniLight3D.new()
		ol.position = pos
		ol.light_color = col
		ol.light_energy = energy
		ol.omni_range = rng
		ol.omni_attenuation = 1.25
		ol.shadow_enabled = false
		add_child(ol)

	# 1. Iconic glowing Thai market archway sign spanning entrance (z = 8.9)
	place.call("res://assets/models/props/pbd_neon_sign_market.glb", Vector3(0.0, 3.65, 8.9), 0.0, 1.05, "Pbd_MarketSign")
	_block(Vector3(-2.35, 1.95, 8.9), Vector3(0.22, 3.9, 0.22), "teak")
	_block(Vector3(2.35, 1.95, 8.9), Vector3(0.22, 3.9, 0.22), "teak")
	pbd_light.call(Vector3(0.0, 3.2, 8.5), Color("#ff8a52"), 1.20, 11.5)

	# 2. Glowing boatyard / pier neon sign near canal pier approach
	place.call("res://assets/models/props/pbd_neon_sign_pier.glb", Vector3(2.55, 2.95, -10.8), 0.18, 0.85, "Pbd_PierSign")
	_block(Vector3(2.55, 1.4, -10.8), Vector3(0.14, 2.8, 0.14), "rail")
	pbd_light.call(Vector3(2.2, 2.7, -10.2), Color("#6be8f6"), 1.15, 10.0)

	# 3. Overhead market string-bulb festoons (stopped at z=4.2 so market sign stays clear; 30 meshes -> 2 MultiMeshes)
	var wire_m := StandardMaterial3D.new()
	wire_m.albedo_color = Color("#1c2426")
	wire_m.roughness = 0.85
	var warm_bulb := StandardMaterial3D.new()
	warm_bulb.albedo_color = Color("#ffde86")
	warm_bulb.emission_enabled = true
	warm_bulb.emission = Color("#ffa838")
	warm_bulb.emission_energy_multiplier = 2.0
	var fw_mm := MultiMesh.new(); fw_mm.transform_format = MultiMesh.TRANSFORM_3D
	var fw_mesh := BoxMesh.new(); fw_mesh.size = Vector3(4.8, 0.025, 0.025)
	fw_mm.mesh = fw_mesh; fw_mm.instance_count = 5
	var fb_mm := MultiMesh.new(); fb_mm.transform_format = MultiMesh.TRANSFORM_3D
	var fb_mesh := SphereMesh.new(); fb_mesh.radius = 0.060; fb_mesh.height = 0.12; fb_mesh.radial_segments = 8; fb_mesh.rings = 4
	fb_mm.mesh = fb_mesh; fb_mm.instance_count = 25
	var fb_idx := 0
	for fi in range(5):
		var z0 := -7.2 + fi * 2.85
		fw_mm.set_instance_transform(fi, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.35, z0)))
		for bi in range(5):
			var t := float(bi) / 4.0
			var bx := lerpf(-2.1, 2.1, t)
			var sag := sin(t * PI) * 0.28
			fb_mm.set_instance_transform(fb_idx, Transform3D(Basis.IDENTITY, Vector3(bx, 3.24 - sag, z0)))
			fb_idx += 1
	var fw_mmi := MultiMeshInstance3D.new()
	fw_mmi.name = "Pbd_FestoonWires"; fw_mmi.multimesh = fw_mm; fw_mmi.material_override = wire_m
	fw_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fw_mmi)
	var fb_mmi := MultiMeshInstance3D.new()
	fb_mmi.name = "Pbd_FestoonBulbs"; fb_mmi.multimesh = fb_mm; fb_mmi.material_override = warm_bulb
	fb_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fb_mmi)
	pbd_light.call(Vector3(0.0, 2.95, 2.4), Color("#ffbc66"), 1.15, 12.0)
	pbd_light.call(Vector3(0.0, 2.95, -4.6), Color("#ffba64"), 1.10, 11.5)

	# 4. Thai utility poles + sagging overhead power cables + streetlamps down market & village road
	var pole_pts: Array = [
		[Vector3(-3.9, -0.05, -7.8), -PI * 0.5],
		[Vector3(3.8, -0.05, 5.8), PI * 0.5],
		[Vector3(-3.6, -0.42, 17.5), -PI * 0.5],
		[Vector3(3.7, -0.42, 28.5), PI * 0.5],
		[Vector3(-3.5, -0.42, 39.2), -PI * 0.5],
	]
	for pi in pole_pts.size():
		var pp: Vector3 = pole_pts[pi][0]
		var pyaw: float = pole_pts[pi][1]
		place.call("res://assets/models/props/pbd_utility_pole.glb", pp, pyaw, 1.0, "Pbd_Pole_%d" % pi)
		var lpos := pp + Basis(Vector3.UP, pyaw) * Vector3(0.0, 4.05, 1.15)
		pbd_light.call(lpos, Color("#ffbe68"), 1.15, 13.0)
	# Sagging catenary power cables linking poles
	for pi in range(pole_pts.size() - 1):
		var a: Vector3 = pole_pts[pi][0] + Vector3(0.0, 5.05, 0.0)
		var b: Vector3 = pole_pts[pi + 1][0] + Vector3(0.0, 5.05, 0.0)
		for seg in range(6):
			var t0 := float(seg) / 6.0
			var t1 := float(seg + 1) / 6.0
			var p0 := a.lerp(b, t0) - Vector3(0.0, sin(t0 * PI) * 0.62, 0.0)
			var p1 := a.lerp(b, t1) - Vector3(0.0, sin(t1 * PI) * 0.62, 0.0)
			_beam(p0, p1, 0.022, "ink")

	# 5. Flood barricades, sandbag walls, vivid blue/oxide drums, striped tarps & embankment rocks
	place.call("res://assets/models/props/pbd_market_tarp.glb", Vector3(-3.8, 0.0, 3.2), PI * 0.5, 0.85)
	place.call("res://assets/models/props/pbd_market_tarp.glb", Vector3(3.9, 0.0, -3.4), -PI * 0.5, 0.85)
	place.call("res://assets/models/props/pbd_zinc_barricade.glb", Vector3(-4.2, -0.42, 14.8), 0.35, 0.92)
	place.call("res://assets/models/props/pbd_zinc_barricade.glb", Vector3(4.3, -0.42, 22.8), -0.45, 0.92)
	place.call("res://assets/models/props/pbd_zinc_barricade.glb", Vector3(-4.1, -0.42, 34.4), 0.25, 0.92)
	for sb in [
		[Vector3(-3.8, 0.0, -12.6), 0.12],
		[Vector3(4.6, 0.0, -12.8), -0.18],
		[Vector3(3.4, -0.42, 15.6), 1.45],
		[Vector3(-3.3, -0.42, 26.8), 1.62],
	]:
		place.call("res://assets/models/props/pbd_sandbag_wall.glb", sb[0], sb[1], 0.92)
	for dr in [
		[Vector3(-3.4, 0.0, -9.8), 0.4],
		[Vector3(3.5, 0.0, 8.2), 1.8],
		[Vector3(3.3, -0.42, 19.6), 0.9],
		[Vector3(-3.2, -0.42, 31.4), 2.3],
		[Vector3(3.2, -0.42, 36.2), 0.2],
	]:
		place.call("res://assets/models/props/pbd_water_drum.glb", dr[0], dr[1], 0.95)
	for bc in [
		[Vector3(-8.4, -0.35, -14.8), 0.5],
		[Vector3(6.8, -0.35, -14.6), 1.7],
		[Vector3(-4.8, -0.42, 21.2), 0.9],
		[Vector3(5.0, -0.42, 31.8), 2.4],
	]:
		place.call("res://assets/models/props/pbd_boulder_cluster.glb", bc[0], bc[1], 0.95)


func _evidence_paper(id:String, pos:Vector3, size:Vector3, basis:Basis=Basis.IDENTITY) -> void:
	var m:=MeshInstance3D.new()
	var b:=BoxMesh.new(); b.size=size; b.material=_mat("paper")
	m.mesh=b
	m.transform=Transform3D(basis,pos)
	m.name="EvidenceVisual_"+id
	add_child(m)

func _evidence_line(id:String, pos:Vector3, size:Vector3) -> void:
	var m:=MeshInstance3D.new()
	var b:=BoxMesh.new(); b.size=size; b.material=_mat("faded")
	m.mesh=b
	m.position=pos
	m.name="EvidenceLine_"+id
	add_child(m)
