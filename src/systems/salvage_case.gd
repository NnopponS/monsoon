extends Node3D
## A grounded teak/canvas field case. The lid retains its state after a save;
## only the functional hardware on its front changes between cache recipes.
var lid:Node3D
var eye:MeshInstance3D
var is_open:=false
var moved:Tween
var current_meter:Node3D

func _mat(col:Color,metallic:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=col;m.metallic=metallic;m.roughness=.66
	return m

func _part(parent:Node3D,mesh:Mesh,at:Vector3,material:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh;node.position=at;node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _box(parent:Node3D,at:Vector3,sz:Vector3,m:Material)->MeshInstance3D:
	var b:=BoxMesh.new();b.size=sz
	return _part(parent,b,at,m)

func _round(parent:Node3D,at:Vector3,r:float,d:float,m:Material)->MeshInstance3D:
	var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=d;c.radial_segments=18
	var out:=_part(parent,c,at,m)
	out.rotation.x=PI*.5
	return out

func build(kind:String)->void:
	var planks:=_mat(Color("#755031"))
	var edge:=_mat(Color("#54372c"))
	var brass:=_mat(Color("#b2905e"),.42)
	var black:=_mat(Color("#243139"),.16)
	_box(self,Vector3(0,.15,0),Vector3(.58,.27,.40),planks)
	_box(self,Vector3(0,.055,0),Vector3(.60,.08,.42),edge)
	for band in [-.198,.198]:
		_box(self,Vector3(band,.155,.203),Vector3(.047,.23,.015),brass)
		for h in [.09,.225]:_round(self,Vector3(band,h,.215),.008,.012,black)
	for i in 3:_box(self,Vector3(0,.09+i*.040,.204),Vector3(.53,.002,.002),edge)
	lid=Node3D.new()
	lid.position=Vector3(0,.29,-.20)
	add_child(lid)
	_box(lid,Vector3(0,0,.20),Vector3(.592,.039,.419),edge)
	for i in 4:_box(lid,Vector3(-.217+i*.145,.02,.20),Vector3(.142,.018,.406),planks)
	for p in [-.17,.17]:_round(self,Vector3(p,.282,-.194),.013,.054,brass).rotate_y(PI*.5)
	_box(self,Vector3(0,.200,.216),Vector3(.194,.120,.018),black)
	match kind:
		"tuner":
			_round(self,Vector3(0,.201,.239),.048,.025,brass)
			current_meter=Node3D.new();current_meter.position=Vector3(0,.201,.255)
			add_child(current_meter)
			_box(current_meter,Vector3(0,.025,0),Vector3(.008,.039,.011),black)
		"jumper":
			for i in 3:_round(self,Vector3(-.052+i*.052,.20,.234),.017,.021,brass)
		"latch":
			_box(lid,Vector3(0,-.024,.433),Vector3(.062,.086,.015),brass)
			_box(self,Vector3(0,.173,.241),Vector3(.112,.016,.022),black)
	eye=_round(self,Vector3(.070,.236,.231),.011,.010,_mat(Color("#d2b472")))

func show_state(opened:bool,needle:int=-1)->void:
	if needle>=0 and is_instance_valid(current_meter):current_meter.rotation.z=-needle*TAU*.25
	if opened==is_open or not is_instance_valid(lid):return
	is_open=opened
	if moved and moved.is_valid():moved.kill()
	moved=create_tween()
	moved.tween_property(lid,"rotation:x",-1.16 if is_open else 0.0,.28).set_trans(Tween.TRANS_CUBIC)
