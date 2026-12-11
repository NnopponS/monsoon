extends Node3D
## A splice in a market gutter, not another painted navigation stripe.
## The shop keeps its own sign and its own practical light; everything outside
## the west inlet stays at its original world coordinate. build() is idempotent.
const RAIN := preload("res://assets/ch1_market_arrival/rainwashed_concrete.gdshader")
var _done:=false
var _surface:SurfaceTool

func build(world:Node3D) -> void:
	if _done:return
	_done=true
	var drainage:=world.find_child("KhlongTan_Canal_Drains_and_Landing",true,false) as MeshInstance3D
	if drainage and drainage.mesh:
		for i in drainage.mesh.get_surface_count():
			var base:=drainage.get_active_material(i) as StandardMaterial3D
			if not base or base.resource_name!="KhlongTan_market_concrete":continue
			var skin:=ShaderMaterial.new();skin.shader=RAIN
			skin.set_shader_parameter("stone",base.albedo_texture)
			skin.set_shader_parameter("original_tint",base.albedo_color)
			skin.set_shader_parameter("original_roughness",base.roughness)
			drainage.set_surface_override_material(i,skin);break
	# Worn end grain, slotted nail heads, two hidden bearers, five individually
	# chamfered salvaged boards (real 15-27 cm widths, long axes span the gully).
	_surface=SurfaceTool.new();_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-2.54,-1.94]:
		_timber(x,-2.89,.085,1.29,.018,.056,.009,Color("#453c32"),0,0,false)
	var planks:=[
		[-3.435,.213,.95,-.021,-.01,"#775f47",.007],
		[-3.202,.233,.91,.011,-.006,"#82705a",.002],
		[-2.958,.234,.98,-.013,.008,"#71604d",.006],
		[-2.707,.243,.95,.009,.006,"#846e53",.006],
		[-2.459,.226,.92,-.018,-.008,"#735d46",.007],
		[-2.269,.134,.90,.025,-.009,"#6e604e",.004]
	]
	for i in planks.size():
		var v:Array=planks[i];var cx:float=-2.24+float(v[3]);var top:float=.104+float(v[6]);var col:=Color(v[5])
		_timber(cx,v[0],v[2],v[1],.043,top,.017,col,i,v[4],true)
		for side in [-1.,1.]:
			var x:float=cx+side*(float(v[2])*.5-.083)
			_nail(x,top+.0008,float(v[0])+side*float(v[4])*.35)
	var wood:=StandardMaterial3D.new();wood.vertex_color_use_as_albedo=true
	wood.vertex_color_is_srgb=true;wood.roughness=.76;wood.cull_mode=BaseMaterial3D.CULL_DISABLED
	_surface.set_material(wood)
	var bridge:=MeshInstance3D.new();bridge.name="Teak_scupper_crossing";bridge.mesh=_surface.commit()
	bridge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bridge);_surface=null

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	var n=(c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c]:
		_surface.set_normal(n);_surface.set_color(col);_surface.add_vertex(p)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col);_tri(a,c,d,col)

func _timber(cx:float,cz:float,w:float,d:float,lo:float,hi:float,chip:float,col:Color,idx:int,skew:float,grain:bool) -> void:
	var pts:Array[Vector2]=[Vector2(-w*.5+chip,-d*.5),Vector2(w*.5-chip,-d*.5),Vector2(w*.5,-d*.5+chip),Vector2(w*.5,d*.5-chip*1.5),Vector2(w*.5-chip*1.5,d*.5),Vector2(-w*.5+chip,d*.5),Vector2(-w*.5,d*.5-chip),Vector2(-w*.5,-d*.5+chip)]
	for i in pts.size():
		var j=(i+1)%pts.size()
		var a:=Vector3(cx+pts[i].x,hi,cz+pts[i].y+skew*pts[i].x)
		var b:=Vector3(cx+pts[j].x,hi,cz+pts[j].y+skew*pts[j].x)
		_tri(Vector3(cx,hi,cz),a,b,col)
		var bot_a:=Vector3(a.x,lo,a.z);var bot_b:=Vector3(b.x,lo,b.z)
		_quad(a,bot_a,bot_b,b,col.darkened(.22))
	if not grain:return
	# Broken, tapered grain follows each sawn face; no noisy black parallel lines.
	for k in 4:
		var frac:=float(k+1)/5.;var z:=cz+(frac-.5)*d*.85
		var start:float=cx-w*.42+.035*float((idx+k*7)%6)
		var stop:float=cx+w*.39-.058*float((idx*3+k)%4)
		var y:=hi+.0006;var mid_x=(start+stop)*.5;var mid_z=z+sin(float(idx*5+k))*.004
		var left:=Vector3(start,y,z+skew*(start-cx));var right:=Vector3(stop,y,z+skew*(stop-cx))
		var tint:=col.lightened(.045) if (k+idx)%3==0 else col.darkened(.10)
		_tri(left,Vector3(mid_x,y,mid_z-.0015),right,tint)
		_tri(left,right,Vector3(mid_x,y,mid_z+.002),tint)

func _nail(x:float,y:float,z:float) -> void:
	for i in 7:
		var t:=TAU*i/7.;var s:=TAU*(i+1)/7.
		_tri(Vector3(x,y,z),Vector3(x+.010*cos(t),y,z+.010*sin(t)),Vector3(x+.010*cos(s),y,z+.010*sin(s)),Color("#514e48"))
