extends Node3D
## Original fictional flood-survey instrument. Camera-local, forward is -Z.
## Stable cross-section around the existing grip. All case parts are batched.
const ATLAS=preload("res://assets/characters/signal-cast-atlas.png")
const NAMES=["Alloy","Brass","Enamel","ServiceMark","Grip","Patina","Hazard","Trace"]
var frame:MeshInstance3D
var cell:Node3D
var emitter:Node3D
var meter:Node3D
var tip:Marker3D
var _bulbs:Array[MeshInstance3D]=[]
var _live:StandardMaterial3D
var _dark:StandardMaterial3D
var _atlas_paint:StandardMaterial3D
var _glow:=Color("#a5e394")
var _old_charge:=-1
var _tool:SurfaceTool

func _ready()->void:
	name="SignalCastViewmodel"
	_atlas_paint=StandardMaterial3D.new()
	_atlas_paint.albedo_texture=ATLAS
	_atlas_paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_atlas_paint.roughness=.86
	_atlas_paint.metallic=.12
	_atlas_paint.vertex_color_use_as_albedo=true
	_atlas_paint.emission_enabled=true
	_atlas_paint.emission_texture=ATLAS
	_atlas_paint.emission_energy_multiplier=.18
	_live=_light(_glow,1.4);_dark=_light(Color("#263f34"),.09)
	# Two-tier cast chassis, chunky ribs over the copper yoke and side service plate.
	_begin()
	_cast(Vector3(0,-.028,.005),Vector3(.276,.119,.255),.026,0)
	_cast(Vector3(0,-.035,.104),Vector3(.222,.09,.070),.015,4)
	_cast(Vector3(0,.038,-.052),Vector3(.205,.083,.232),.021,2)
	_cast(Vector3(0,.011,.112),Vector3(.153,.092,.041),.014,0)
	_cast(Vector3(0,.020,.135),Vector3(.131,.063,.012),.009,7)
	_cast(Vector3(.007,.035,.017),Vector3(.118,.035,.117),.005,3)
	_cast(Vector3(-.102,-.002,.047),Vector3(.024,.064,.154),.007,5)
	_cast(Vector3(-.115,-.001,.064),Vector3(.012,.05,.064),.004,6)
	for s:float in [-1.,1.]:
		_cast(Vector3(s*.101,.031,-.086),Vector3(.054,.085,.177),.011,5)
		_cast(Vector3(s*.106,-.045,.049),Vector3(.058,.041,.147),.011,4)
		_cast(Vector3(s*.111,-.022,.122),Vector3(.049,.066,.036),.011,1)
		for j in 4:
			_cast(Vector3(s*.122,.037,-.018-.023*j),Vector3(.026,.069,.014),.004,0)
		for z:float in [.102,-.048]:
			_cast(Vector3(s*.117,.072,z),Vector3(.021,.016,.021),.004,1)
		frame=_flush(self,"CastFrame")
	_breakaway_meshes()
	present(1.,-1.,0.,false)

func _breakaway_meshes()->void:
	cell=Node3D.new();cell.name="PowerCartridge";add_child(cell)
	_begin()
	_cast(Vector3(0,-.068,.099),Vector3(.132,.072,.135),.013,5)
	_cast(Vector3(0,-.071,.160),Vector3(.111,.060,.025),.008,6)
	_cast(Vector3(0,-.071,.174),Vector3(.068,.026,.010),.004,7)
	_flush(cell,"IndexedTray")
	emitter=Node3D.new();emitter.name="CoilAssembly";add_child(emitter)
	_begin()
	_cast(Vector3(0,.04,-.153),Vector3(.189,.058,.084),.011,1)
	for s:float in [-1.,1.]:
		_cast(Vector3(s*.064,.059,-.19),Vector3(.038,.082,.101),.012,1)
		_cast(Vector3(s*.064,.080,-.226),Vector3(.043,.054,.034),.009,2)
		_cast(Vector3(s*.055,.080,-.251),Vector3(.036,.046,.039),.008,5)
		_cast(Vector3(s*.041,.082,-.267),Vector3(.028,.043,.029),.006,1)
	_flush(emitter,"CastYoke")
	_begin()
	for s:float in [-1.,1.]:
		_cast(Vector3(s*.032,.082,-.269),Vector3(.013,.035,.025),.004,3)
	_flush(emitter,"PoleInsulators",_live)
	tip=Marker3D.new();tip.name="Tip";tip.position=Vector3(0,.082,-.294);emitter.add_child(tip)
	meter=Node3D.new();meter.name="MeterStack";add_child(meter)
	for i in 5:
		_begin();_cast(Vector3(float(i-2)*.024,.028,.145),Vector3(.015,.011,.004),.0015,3)
		_bulbs.append(_flush(meter,"Cell%d"%i,_dark))

func set_tint(tint:Color)->void:
	_glow=tint
	if _live:
		_live.albedo_color=tint
		_live.emission=tint

func present(charge01:float,refit_progress:float,recoil:float,reduced:bool)->void:
	if not is_instance_valid(cell):return
	var available:=ceili(clampf(charge01,0.,1.)*float(_bulbs.size()))
	if available!=_old_charge:
		for i in _bulbs.size():_bulbs[i].material_override=_live if i<available else _dark
		_old_charge=available
	var slide:=sin(PI*clampf(refit_progress,0.,1.)) if refit_progress>=0. and not reduced else 0.
	cell.position=Vector3(0,-.042*slide,.05*slide)
	cell.rotation.x=-.21*slide
	emitter.position.z=.015*clampf(recoil,0.,1.0) if not reduced else 0.
	_live.emission_energy_multiplier=.75+clampf(recoil,0.,1.)*1.75 if not reduced else .75

func _light(tone:Color,strength:float)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=tone
	mat.emission_enabled=true
	mat.emission=tone
	mat.emission_energy_multiplier=strength
	return mat

func _begin()->void:
	_tool=SurfaceTool.new();_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func _flush(p:Node3D,n:String,mat:Material=null)->MeshInstance3D:
	_tool.index()
	var node:=MeshInstance3D.new();node.name=n;node.mesh=_tool.commit()
	node.material_override=_atlas_paint if mat==null else mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(node)
	return node

func _cast(at:Vector3,size:Vector3,bevel:float,paint:int)->void:
	var h:=size*.5
	var b:=minf(bevel,minf(h.x,minf(h.y,h.z))*.77)
	var small:=Vector2(h.x-b,h.y-b)
	var full:=Vector2(h.x,h.y)
	var rings:Array=[]
	for k in 4:
		var f:=k==0 or k==3
		var half:=small if f else full
		var cut:=b*.26 if f else b
		var z:float=[-h.z,-h.z+b,h.z-b,h.z][k]
		var points:=PackedVector3Array()
		for p:Vector2 in [Vector2(-half.x+cut,-half.y),Vector2(half.x-cut,-half.y),Vector2(half.x,-half.y+cut),Vector2(half.x,half.y-cut),Vector2(half.x-cut,half.y),Vector2(-half.x+cut,half.y),Vector2(-half.x,half.y-cut),Vector2(-half.x,-half.y+cut)]:
			points.append(at+Vector3(p.x,p.y,z))
		rings.append(points)
	for j in 8:
		var n:=(j+1)%8
		for t in 3:
			_band(rings[t][j],rings[t][n],rings[t+1][n],rings[t+1][j],paint,t!=1)
		for front:bool in [true,false]:
			var k:=3 if front else 0
			var centre:=at+Vector3(0,0,h.z if front else -h.z)
			_face(centre,rings[k][j if front else n],rings[k][n if front else j],at,h,paint,front)

func _band(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tile:int,edge:bool)->void:
	var n:=(b-a).cross(c-a).normalized()
	var shade:=1.04 if edge else (.91 if n.y<-.3 else 1.)
	_v(a,n,Vector2(.06,.08),tile,shade);_v(c,n,Vector2(.94,.92),tile,shade);_v(b,n,Vector2(.94,.08),tile,shade)
	_v(a,n,Vector2(.06,.08),tile,shade);_v(d,n,Vector2(.06,.92),tile,shade);_v(c,n,Vector2(.94,.92),tile,shade)

func _face(a:Vector3,b:Vector3,c:Vector3,at:Vector3,h:Vector3,tile:int,front:bool)->void:
	for v:Vector3 in [a,c,b]:
		var u:=Vector2((v.x-at.x)/h.x,-(v.y-at.y)/h.y)*.4375+Vector2(.5,.5)
		_v(v,Vector3.BACK if front else Vector3.FORWARD,u,tile,1.)

func _v(p:Vector3,n:Vector3,uv:Vector2,tile:int,shade:float)->void:
	_tool.set_normal(n);_tool.set_uv((Vector2(tile%4,floori(float(tile)/4.))+uv)/Vector2(4,2))
	_tool.set_color(Color(shade,shade,shade));_tool.add_vertex(p)
