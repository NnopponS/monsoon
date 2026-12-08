extends Node3D
## Real folded leaf meshes grouped by local sightline. Only soil margins are
## planted; water-dependent species follow the measured edge of the two canals.
## No collision, physics, texture-alpha overdraw, timers, or per-frame rebuild.
const TUFT:=0
const SEDGE:=1
const TARO:=2
const SAPLING:=3
const INK:=Color("#403e2e")
const STALK:=Color("#8e8756")
const DRY:=[Color("#708149"),Color("#738749"),Color("#809357"),Color("#95915b")]
const WET:=[Color("#557547"),Color("#65855a"),Color("#557f62"),Color("#739157")]
const TARO_GREEN:=[Color("#477c62"),Color("#5a8964"),Color("#69874c")]
const BOUNDS:=[Rect2(-17.7,1.5,10.7,9.0),Rect2(93.5,-109.2,10.1,10.7)]
const NEAR_STORY:=[Vector2(-91.6,74.6),Vector2(-76.4,-94.8),Vector2(78.6,-100.6),Vector2(-92.3,-76.6),Vector2(-105.1,72.3),Vector2(90.4,102.1),Vector2(6.25,-159.4),Vector2(90.2,-88.35),Vector2(-89.3,87.1),Vector2(102.,90.4),Vector2(0.,12.),Vector2(-3.4,5.2)]
# Vectors define connected beds, not area-wide random positions.
const BEDS:=[
	[Vector2(5.68,-3.5),Vector2(6.12,-5.30),TUFT],
	[Vector2(5.18,-10.35),Vector2(4.64,-12.15),TUFT],
	[Vector2(-5.5,-11.1),Vector2(-5.68,-14.05),TARO],
	[Vector2(4.9,-25.75),Vector2(4.20,-30.6),TUFT],
	[Vector2(-6.85,-25.3),Vector2(-5.68,-27.55),TARO],
	[Vector2(7.3,8.1),Vector2(9.5,11.2),TUFT],
	[Vector2(-11.2,13.35),Vector2(-14.6,13.8),TARO],
	[Vector2(-93.8,-99.0),Vector2(-97.6,-98.6),TUFT],
	[Vector2(-76.4,-87.85),Vector2(-75.3,-92.4),TUFT],
	[Vector2(91.25,-111.95),Vector2(94.05,-110.9),TUFT],
	[Vector2(87.75,-101.8),Vector2(90.15,-103.9),TARO],
	[Vector2(-102.5,84.8),Vector2(-104.6,86.9),TUFT],
	[Vector2(-97.75,91.2),Vector2(-95.4,93.1),TARO],
	[Vector2(99.3,102.1),Vector2(101.05,105.3),TUFT],
	[Vector2(108.1,91.2),Vector2(110.05,93.2),TARO],
	[Vector2(7.85,-153.8),Vector2(8.75,-157.4),TUFT]
]
const RELIEF_BEDS:=[
	[Vector2(-5.63,-136.4),Vector2(-6.17,-140.3),TARO],
	[Vector2(-6.81,-142.6),Vector2(-7.08,-146.0),TUFT],
	[Vector2(8.62,-144.1),Vector2(8.98,-150.2),TUFT],
	[Vector2(-14.9,-154.0),Vector2(-15.2,-160.2),TARO],
	[Vector2(13.7,-163.5),Vector2(17.2,-165.4),TARO]
]
const TREES:=[Vector2(12.65,-13.05),Vector2(-18.8,17.7),Vector2(-73.4,-88.7),Vector2(76.5,-111.),Vector2(-96.8,96.75),Vector2(109.25,87.9),Vector2(12.5,-151.8)]
var stats:Dictionary={"grass":0,"sedge":0,"taro":0,"tree":0,"triangles":0,"batches":0}
var instances:Array[Dictionary]=[]
var _blocks:Array[Rect2]=[]
var _tools:Dictionary={}
var _ready_once:=false
var _r:=RandomNumberGenerator.new()
var _s:SurfaceTool
var _mat:=StandardMaterial3D.new()

func build(world:Node3D)->void:
	if _ready_once:return
	_ready_once=true;name="MonsoonVerge"
	_r.seed=20041017
	_mat.vertex_color_use_as_albedo=true;_mat.vertex_color_is_srgb=true
	_mat.roughness=.82;_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	for obj in world.blockers.get_children():
		if not obj is CollisionShape3D or not obj.shape is BoxShape3D:continue
		var dim:Vector3=obj.shape.size;var center:Vector3=obj.position
		if center.y<=0.0 or dim.x>100.0 or dim.z>100.0:continue
		_blocks.append(Rect2(Vector2(center.x-dim.x*.5,center.z-dim.z*.5),Vector2(dim.x,dim.z)))
	for row:Array in BEDS:
		_bed(world,row[0],row[1],int(row[2]))
	for canal:Array in world.CANALS:
		for side:float in [-1.,1.]:
			var x:=float(canal[0])+side*(float(canal[1])*.5-.40)
			var zs:Array=[-84.,-25.0,-4.5,12.3,39.8,73.] if x<0. else [-103.,-53.,21.,67.]
			for z:float in zs:
				_bed(world,Vector2(x,z),Vector2(x+side*.20,z+3.45+fposmod(z,2.)),SEDGE)
	for p:Vector2 in TREES:
		if _clear(world,p,2.0):
			_record(p,SAPLING);_tree(_loc(p),_r.randf_range(2.65,3.3))
	# New district foliage must not reseed or relocate established gardens.
	_r.seed=291004
	for row:Array in RELIEF_BEDS:
		_bed(world,row[0],row[1],int(row[2]))
	for key:Vector2i in _tools:
		var tool:SurfaceTool=_tools[key];tool.index()
		var mesh:=MeshInstance3D.new();mesh.name="Garden_%s_%s"%[key.x,key.y]
		mesh.mesh=tool.commit();mesh.material_override=_mat;mesh.visibility_range_end=75.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh);stats.batches+=1
	_tools.clear();_blocks.clear();_s=null

func _clear(world:Node3D,p:Vector2,pad:float)->bool:
	for road:Array in world.roads:
		if Geometry2D.get_closest_point_to_segment(p,road[0],road[1]).distance_to(p)<float(road[2])*.5+.43+pad:return false
	# The river boardwalks are visual planks, not navigation roads.
	for bx:float in [-41.2,-50.6,140.6,153.8]:
		if absf(p.x-bx) < .855+pad:
			for span:Vector2 in [Vector2(-18.,16.),Vector2(23.,43.),Vector2(-47.,-25.)]:
				if p.y>span.x-pad and p.y<span.y+pad:return false
	for rect:Rect2 in _blocks+BOUNDS:
		if rect.grow(pad+.10).has_point(p):return false
	for pin:Vector2 in NEAR_STORY:
		if p.distance_to(pin)<2.55+pad:return false
	return true
func _loc(p:Vector2)->Vector3:return Vector3(p.x,.032,p.y)
func _record(p:Vector2,kind:int)->void:
	var key:=Vector2i(floori((p.x+24.)/48.),floori((p.y+24.)/48.))
	if not _tools.has(key):
		var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);_tools[key]=tool
	_s=_tools[key]; stats[["grass","sedge","taro","tree"][kind]]+=1
	instances.append({"at":p,"kind":kind})
func _bed(world:Node3D,a:Vector2,b:Vector2,kind:int)->void:
	var flank:Vector2=(b-a).normalized().orthogonal()
	var qty:=maxi(4,roundi(a.distance_to(b)*1.65))
	for i in qty:
		var t:float=(i+_r.randf_range(.09,.91))/qty
		var fade:=.26+.74*sin(t*PI)
		var p:=a.lerp(b,t)+flank*(_r.randf_range(-.46,.46)*fade)
		var botanical:=kind
		if kind==TARO and i%3!=1:botanical=TUFT
		var reach:=.67 if botanical==TARO else .43
		if not _clear(world,p,reach):continue
		_record(p,botanical)
		var h:=_r.randf_range(.28,.57)*(.71+.29*fade)
		if botanical==TARO:_taro(_loc(p),h*1.55)
		else:
			_tuft(_loc(p),h*(1.9 if botanical==SEDGE else 1.0),botanical==SEDGE)
			if botanical==TUFT:
				# A second, shorter growth hummock fills the gap at the
				# bases without making a uniform fence of identical tips.
				var sidep:=p+flank*_r.randf_range(-.28,.28)+(b-a).normalized()*.19
				if _clear(world,sidep,.43):
					_record(sidep,TUFT);_tuft(_loc(sidep),h*.63,false)
			elif botanical==SEDGE and i%4==1:
				var tuber:=p+Vector2(0.,.25)
				if _clear(world,tuber,.68):
					_record(tuber,TARO);_taro(_loc(tuber),h*1.73)

func _tri(a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color)->void:
	var n:Vector3=(b-a).cross(c-a).normalized()
	if n.length_squared()<.5:return
	if n.y<0.:n=-n
	_s.set_normal(n);_s.set_color(ca);_s.add_vertex(a)
	_s.set_normal(n);_s.set_color(cc);_s.add_vertex(c)
	_s.set_normal(n);_s.set_color(cb);_s.add_vertex(b)
	stats.triangles+=1
func _stem(a:Vector3,b:Vector3,ra:float,rb:float,co:Color,sides:int=4)->void:
	var d:Vector3=(b-a).normalized()
	var k:=d.cross(Vector3.RIGHT).normalized()
	if k.length_squared()<.1:k=d.cross(Vector3.FORWARD).normalized()
	var v:=d.cross(k).normalized()
	for j in sides:
		var g:=k*cos(TAU*j/sides)+v*sin(TAU*j/sides)
		var h:=k*cos(TAU*(j+1)/sides)+v*sin(TAU*(j+1)/sides)
		_tri(a+g*ra,b+g*rb,b+h*rb,co.darkened(.22),co,co)
		_tri(a+g*ra,b+h*rb,a+h*ra,co.darkened(.22),co,co.darkened(.18))
func _leaf(base:Vector3,dir:Vector3,height:float,reach:float,w:float,co:Color)->void:
	var side:=Vector3(-dir.z,0.,dir.x)*w
	var mid:=base+dir*reach*.33+Vector3.UP*height*.77
	var ridge:=mid+Vector3.UP*w*.45
	var tip:=base+dir*reach+Vector3.UP*height
	var toe:=base+dir*reach*.04
	var low:=co.darkened(.40);var bright:=co.lightened(.11)
	_tri(toe,mid-side,ridge,low,co.darkened(.11),bright)
	_tri(toe,ridge,mid+side,low,bright,co)
	_tri(mid-side,tip,ridge,co.darkened(.11),bright,co)
	_tri(ridge,tip,mid+side,co,bright,co)
func _tuft(p:Vector3,h:float,wet:bool)->void:
	var phase:=_r.randf_range(0.,TAU)
	var blades:=7 if wet else 9
	for j in blades:
		var a:=phase+2.39996*j;var d:=Vector3(cos(a),0.,sin(a))
		var co:Color=WET[_r.randi_range(0,3)] if wet else DRY[_r.randi_range(0,3)]
		var ah:=h*_r.randf_range(.63,1.13)
		_leaf(p+d*_r.randf_range(.025,.11),d,ah,_r.randf_range(.27,.68)*ah,ah*(.068 if wet else .056),co)
	if wet:
		# Bent umbrella-sedge stems with a real whorl of flower spikelets.
		var crown:=p+Vector3(.053,h*1.18,.03)
		_stem(p,crown,h*.024,h*.012,Color("#768958"))
		for j in 5:
			var a:=phase+TAU*j/5;var d:=Vector3(cos(a),0.,sin(a))
			_leaf(crown,d,-h*.055,h*.17,.011,STALK.lightened(.06))
func _taro(p:Vector3,h:float)->void:
	for j in 4:
		var a:=TAU*j/4.+_r.randf_range(-.41,.41)
		var d:=Vector3(cos(a),0.,sin(a));var side:=Vector3(-d.z,0.,d.x)
		var s:=h*_r.randf_range(.70,1.06)
		var heart:=p+d*s*.27+Vector3.UP*s*.77
		_stem(p+d*.05,heart,.018,.009,Color("#769565"))
		var co:Color=TARO_GREEN[_r.randi_range(0,2)]
		var curve:Array[Vector2]=[Vector2(-.12,-.12),Vector2(-.28,-.23),Vector2(-.47,-.14),Vector2(-.49,.06),Vector2(-.29,.29),Vector2(0.,.54),Vector2(.30,.30),Vector2(.48,.08),Vector2(.43,-.16),Vector2(.24,-.24),Vector2(.12,-.13),Vector2(0.,-.025)]
		var rim:Array[Vector3]=[]
		for uv in curve:rim.append(heart+(side*uv.x+d*uv.y)*s+Vector3.DOWN*(absf(uv.x)*.16+maxf(uv.y,0.)*.36)*s)
		for k in rim.size():
			_tri(heart,rim[k],rim[(k+1)%rim.size()],co.lightened(.17),co,co.darkened(.10 if k%2==0 else .03))
func _tree(p:Vector3,h:float)->void:
	# Pruned yard tree: forked trunk, exposed roots and five drooping leaf sprays
	# per crown. Sky shows through; it is not a low-poly opaque sphere.
	var fork:=p+Vector3(.12*h,.48*h,-.044*h)
	_stem(p,fork,.055*h,.032*h,Color("#746855"),7)
	for i in 4:
		var a:=TAU*i/4+.37;var d:=Vector3(cos(a),0.,sin(a))
		_stem(p+Vector3.UP*.25,p+d*h*.165,.07,.009,Color("#6f6352"),5)
	for i in 7:
		var a:=i*2.39996+.43;var d:=Vector3(cos(a),0.,sin(a));var side:=Vector3(-d.z,0.,d.x)
		var joint:=fork+d*h*_r.randf_range(.085,.19)+Vector3.UP*h*_r.randf_range(.17,.32)
		var end:=joint+d*h*_r.randf_range(.09,.22)+Vector3.UP*h*_r.randf_range(.06,.27)
		_stem(fork,joint,.023*h,.014*h,Color("#766c51"),5)
		_stem(joint,end,.014*h,.006*h,Color("#8d8062"),5)
		for k in 5:
			var angle:=a+k*1.2566
			var out:=Vector3(cos(angle),0.,sin(angle))
			var tip:=end+out*h*.19+Vector3.DOWN*.06*h
			_stem(end,tip,.007*h,.002*h,Color("#8c8d62"),3)
			for m in 6:
				var start:=end.lerp(tip,(m+.2)/6.)
				var across:=Vector3(-out.z,0.,out.x)*(-1. if m%2==0 else 1.)
				var nr:Vector3=(out*.5+across+side*.12).normalized()
				var col:Color=[Color("#51764f"),Color("#587b4f"),Color("#698b58"),Color("#789067")][(i+k+m)%4]
				_leaf(start,nr,-.045*h,.102*h,.023*h,col)
