extends Node3D
## Rain-laid grasses on the open ground between village buildings. Each entry
## follows a real verge or field edge, rather than scattering over the map.
## Low runners fringe maintained paths; taller seed heads sit further out.
const VERGE := preload("res://src/world/monsoon_verge.gd")
const SOD := 0
const FOXTAIL := 1
const DITCH := 2
# district, start, finish, half width in metres, stature, botanical profile
const SWATHES := [
	["school", Vector2(98.7,-93.1), Vector2(114.5,-87.8), 2.55,.78,SOD],
	["school", Vector2(106.7,-94.9), Vector2(120.7,-96.1), 1.90,1.13,FOXTAIL],
	["school", Vector2(115.,-102.), Vector2(134.5,-102.8), 3.2,1.02,DITCH],
	["school", Vector2(119.,-90.), Vector2(136.,-93.), 2.68,1.16,FOXTAIL],
	["school", Vector2(68.,-94.), Vector2(80.5,-88.6), 2.60,.85,SOD],
	["landing", Vector2(7.8,18.2), Vector2(23.4,24.6), 2.20,.81,SOD],
	["landing", Vector2(-26.1,13.1), Vector2(-17.3,27.8), 2.70,.91,DITCH],
	["market", Vector2(-73.,-58.3), Vector2(-87.3,-66.3), 2.85,.84,SOD],
	["market", Vector2(-62.8,-64.3), Vector2(-67.9,-80.6), 2.35,.98,FOXTAIL],
	["pump", Vector2(-75.4,59.8), Vector2(-94.6,62.8), 2.60,1.05,DITCH],
	["pump", Vector2(-81.2,77.4), Vector2(-78.6,93.), 2.72,.90,SOD],
	["radio", Vector2(77.3,60.7), Vector2(101.2,80.), 2.80,1.06,FOXTAIL],
	["radio", Vector2(65.8,71.), Vector2(86.3,91.8), 2.70,.83,SOD],
	["radio", Vector2(100.4,84.8), Vector2(115.8,86.7), 2.32,1.05,DITCH],
	["finale", Vector2(7.4,-126.5), Vector2(12.6,-140.5), 2.20,1.04,FOXTAIL],
	["finale", Vector2(-9.4,-124.4), Vector2(-13.8,-141.4), 2.12,.85,SOD]
]
const FOOTPRINT := .86 # covers widest tip displacement, not just root point
const TIPS := [Color("#adb76c"), Color("#c4b777"), Color("#a1b987")]
const MID := [Color("#7e985a"), Color("#8a9a57"), Color("#779b72")]
const BASE := [Color("#547044"), Color("#65764b"), Color("#4b7059")]
var instances: Array[Dictionary] = []
var stats := {"batches":0,"triangles":0}
var _done := false

func build(world: Node3D) -> void:
	if _done: return
	_done = true
	name = "MonsoonMeadow"
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .88
	var profiles: Array[ArrayMesh] = []
	for style in 3: profiles.append(_grass_mesh(style,material))
	var reserved := _reserved_ground(world)
	for i in SWATHES.size():
		_plant(world,SWATHES[i],i,profiles,reserved)

func _reserved_ground(world: Node3D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect:Rect2 in VERGE.BOUNDS: out.append(rect.grow(FOOTPRINT))
	for loc:Vector2 in [Vector2(-145,115),Vector2(47,110),Vector2(105,-37),Vector2(-100,-137)]:
		out.append(Rect2(loc-Vector2(12.5,11),Vector2(25,22)).grow(FOOTPRINT))
	for row:Dictionary in world.independent_shells: out.append(row.roof.grow(FOOTPRINT))
	# Keep the rain-jar bed and flagpole, classrooms' roofed walk, storm pool
	# and the whole working pump pad bare even where their mesh has no collider.
	for rect:Rect2 in [Rect2(99.8,-100.5,13.,5.65),Rect2(102.6,-95.4,.8,.8),
		Rect2(68.1,-114.2,34.,4.2),Rect2(5.8,1.4,12.2,12.7),Rect2(-106.6,70.2,17.,21.9)]:
		out.append(rect.grow(FOOTPRINT))
	for pin:Vector2 in VERGE.NEAR_STORY:
		out.append(Rect2(pin-Vector2(2.5,2.5),Vector2(5,5)).grow(FOOTPRINT))
	for i in world.ZONES.size():
		var sizes: Array[Vector2]=[Vector2(7.5,6),Vector2(15,12),Vector2(13,12),Vector2(10,8),Vector2(10,10),Vector2(13,10)]
		out.append(Rect2(world.ZONES[i]-sizes[i]*.5,sizes[i]).grow(FOOTPRINT))
	for site:Dictionary in world.STAGE_LAYOUT.SITES:
		var q:Vector3=site.position
		out.append(Rect2(q.x-9.,q.z-9.,18.,18.).grow(FOOTPRINT))
	for s:CollisionShape3D in world.find_children("*","CollisionShape3D",true,false):
		var box:=s.shape as BoxShape3D
		if box==null or box.size.x>100. or box.size.z>100.: continue
		var xf:=s.transform
		var ancestor:=s.get_parent()
		while ancestor!=null and ancestor!=world:
			if ancestor is Node3D: xf=ancestor.transform*xf
			ancestor=ancestor.get_parent()
		var bound:=xf*AABB(-box.size*.5,box.size)
		if bound.end.y<.03 or bound.position.y>1.8: continue
		out.append(Rect2(bound.position.x,bound.position.z,bound.size.x,bound.size.z).grow(FOOTPRINT))
	return out

func _plant(world:Node3D,spec:Array,bed:int,profiles:Array[ArrayMesh],all_reserved:Array[Rect2])->void:
	var district:String=spec[0]
	var a:Vector2=spec[1]; var b:Vector2=spec[2]
	var half_width:float=spec[3]; var stature:float=spec[4]; var style:int=spec[5]
	var spine:=a.direction_to(b); var side:=spine.orthogonal()
	var origin:=Vector3((a.x+b.x)*.5,0.,(a.y+b.y)*.5)
	var box:=Rect2(a,Vector2.ZERO).expand(b).grow(half_width+2.0)
	var blockers:Array[Rect2]=[]
	for rect:Rect2 in all_reserved:
		if box.intersects(rect): blockers.append(rect)
	var close_roads:Array=[]
	for road:Array in world.roads:
		var rbox:=Rect2(road[0],Vector2.ZERO).expand(road[1]).grow(float(road[2])*.5+2.)
		if rbox.intersects(box): close_roads.append(road)
	var rng:=RandomNumberGenerator.new()
	rng.seed=4101707 + 113*bed
	var rows:Array[Transform3D]=[]
	var qty:=ceili(a.distance_to(b)*half_width*2.75)
	for i in qty:
		var t:float=(i+rng.randf())/qty
		var envelope:=pow(sin(PI*t),.50)
		var lobe:=.72+.20*sin(3.3*PI*t+bed)+.08*sin(7.0*PI*t)
		var arc:=side*(.59*sin(TAU*t+bed*.64)+.41*sin(3.7*PI*t)) * envelope
		var offset:=rng.randf_range(-1.,1.)
		var p:=a.lerp(b,t)+arc+side*offset*envelope*lobe*half_width
		var blocked:=false
		for rect:Rect2 in blockers:
			if rect.has_point(p): blocked=true; break
		if blocked: continue
		for road:Array in close_roads:
			var nearest:=Geometry2D.get_closest_point_to_segment(p,road[0],road[1])
			if p.distance_to(nearest)<float(road[2])*.5+FOOTPRINT+.54:
				blocked=true; break
		if blocked: continue
		for canal:Array in world.CANALS:
			if absf(p.x-float(canal[0]))<float(canal[1])*.5+FOOTPRINT+.65: blocked=true; break
		if blocked: continue
		for bx:float in [-41.2,-50.6,140.6,153.8]:
			if absf(p.x-bx)<.86+FOOTPRINT:
				for span:Vector2 in [Vector2(-18.,16.),Vector2(23.,43.),Vector2(-47.,-25.)]:
					if p.y>span.x-FOOTPRINT and p.y<span.y+FOOTPRINT: blocked=true; break
		if blocked: continue
		var growth:=rng.randf_range(.77,1.12)*(.64+.36*envelope)*stature
		var width:=rng.randf_range(.82,1.15)
		var yaw:=rng.randf_range(-PI,PI)
		var basis:=Basis(Vector3.UP,yaw).scaled(Vector3(width,growth,width))
		rows.append(Transform3D(basis,Vector3(p.x,.007,p.y)-origin))
		instances.append({"at":p,"district":district})
	if rows.is_empty(): return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=profiles[style]
	mm.instance_count=rows.size()
	for i in rows.size(): mm.set_instance_transform(i,rows[i])
	var part:=MultiMeshInstance3D.new()
	part.name="Grass_%s_%02d"%[district,bed]
	part.multimesh=mm
	part.position=origin
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end=70.
	part.visibility_range_end_margin=6.
	add_child(part)
	stats.batches+=1
	stats.triangles+=rows.size()*int(mm.mesh.surface_get_array_index_len(0)/3)

# Sculpt the tuft once per species. Each blade has a broad, keeled base and a
# drooping cut-paper silhouette. Sparse seed heads separate the long bank swaths
# from the shorter, darker runners in the trampled plots near buildings.
func _grass_mesh(style:int,material:Material)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=71+style*43
	var blades:=9 if style==SOD else 7
	for j in blades:
		var angle:=j*2.39996+rng.randf_range(-.24,.24)
		var d:=Vector3(cos(angle),0.,sin(angle))
		var across:=Vector3(-d.z,0.,d.x)
		var reach:=rng.randf_range(.24,.46)
		var h:=rng.randf_range(.30,.57)*([.80,1.18,1.04][style] as float)
		var root:=d*rng.randf_range(.026,.12)
		var wide:=rng.randf_range(.029,.059)
		var shoulder:=root+d*reach*.37+Vector3.UP*h*.78
		var ridge:=shoulder+Vector3.UP*.035
		var tip:=root+d*reach+Vector3.UP*h*(.81 if j%3==0 else 1.07)
		var normal:=(Vector3.UP*.91+d*.30).normalized()
		_blade_tri(st,root-across*wide*.55,shoulder-across*wide,ridge,BASE[style],MID[style],TIPS[style],normal)
		_blade_tri(st,root-across*wide*.55,ridge,root+across*wide*.55,BASE[style],TIPS[style],BASE[style],normal)
		_blade_tri(st,root+across*wide*.55,ridge,shoulder+across*wide,BASE[style],TIPS[style],MID[style],normal)
		_blade_tri(st,shoulder-across*wide,tip,ridge,MID[style],TIPS[style],TIPS[style],normal)
		_blade_tri(st,ridge,tip,shoulder+across*wide,TIPS[style],TIPS[style],MID[style],normal)
	if style==FOXTAIL:
		# A warm, slightly hooked seed panicle, visible edge-on as well as broadside.
		for j in 2:
			var offset:=Vector3(.06*j,0.,-.06*j)
			var knee:=offset+Vector3(.045+.09*j,.42,.05)
			var top:=knee+Vector3(.062,.18+.12*j,-.02)
			var tip:=top+Vector3(.095,.079,0.)
			var aw:=Vector3(.010,0.,.008)
			_blade_tri(st,offset-aw,knee+aw,knee-aw,BASE[style],MID[style],MID[style],Vector3.UP)
			_blade_tri(st,knee-aw,knee+aw,top,MID[style],MID[style],TIPS[style],Vector3.UP)
			for width:Vector3 in [Vector3(.015,-.008,.005),Vector3(.003,.004,.020)]:
				var bulb:=top.lerp(tip,.46)+Vector3.UP*.014
				_blade_tri(st,top,bulb-width,bulb+width,Color("#a2955f"),Color("#cebb83"),Color("#ddc68d"),Vector3.UP)
				_blade_tri(st,bulb-width,tip,bulb+width,Color("#b6a171"),Color("#dfd4a1"),Color("#ddc68d"),Vector3.UP)
	st.set_material(material)
	st.index()
	return st.commit()

func _blade_tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color,n:Vector3)->void:
	for pair:Array in [[a,ca],[c,cc],[b,cb]]:
		st.set_normal(n); st.set_color(pair[1]); st.add_vertex(pair[0])
