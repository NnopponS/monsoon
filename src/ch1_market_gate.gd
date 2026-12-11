extends Node3D
## The bolt clears before the grille moves. This assembly adds no collision or
## network state; the existing gate owner controls whether players can pass.
const TonArm:=preload("res://src/ch1_ton_arm.gd")
const FORGED_PULL:=preload("res://assets/ch1_gate/forge_pull.glb")
const SLOT_Z:=10.28
const CONTACT:=Vector3(1.33,1.01,10.43)
const THROW:=0.127
var bolt:Node3D
var hand:Node3D
var guide:Marker3D
var grip_center:Marker3D
var iron:StandardMaterial3D
var edge:StandardMaterial3D
var zinc:StandardMaterial3D
var wood:StandardMaterial3D
var brass:StandardMaterial3D
var sliding:Node3D
var _slide_home:=Vector3.ZERO

func build(world:Node3D,gate:Node3D):
	iron=_metal(Color("#4a5b55"),.39,.67)
	edge=_metal(Color("#797b61"),.46,.58)
	zinc=_metal(Color("#adb1a1"),.56,.43)
	wood=_metal(Color("#524137"),0.0,.94)
	brass=_metal(Color("#9c7950"),.58,.39)
	position=Vector3(0,0,SLOT_Z)
	# The receiver is bolted to the fixed jamb. The stave and bolt on the
	# moving leaf rise as a unit. Clear separation reads even in dim moonlight.
	_box(self,"GateJambTimber",Vector3(1.731,1.22,.085),Vector3(.185,2.46,.10),wood)
	_box(self,"JambKeeperPlate",Vector3(1.61,1.01,.156),Vector3(.115,.178,.038),edge)
	_box(self,"KeeperMouth",Vector3(1.58,1.01,.183),Vector3(.072,.057,.050),iron)
	for d in [-1.0,1.0]:
		_cylinder(self,"KeeperRivet",Vector3(1.630,1.01+d*.064,.182),Vector3(1.63,1.01+d*.064,.194),.010,zinc,8)
	var plate:=Node3D.new();plate.name="GateHardware";gate.add_child(plate)
	plate.global_position=Vector3(1.32,1.01,SLOT_Z)
	_box(plate,"GateStave",Vector3(.116,.237,.020),Vector3(.173,1.01,.040),iron)
	_box(plate,"ForgedPlate",Vector3(.054,0,.102),Vector3(.326,.113,.041),iron)
	_box(plate,"PolishedUpperRim",Vector3(.054,.053,.124),Vector3(.302,.009,.010),edge)
	_box(plate,"LowerOxideSeam",Vector3(.054,-.058,.103),Vector3(.299,.008,.012),wood)
	for x in [-.080,.196]:
		for y in [-.037,.037]:
			_cylinder(plate,"PlateRivet",Vector3(x,y,.119),Vector3(x,y,.133),.009,zinc,8)
	for x in [-.055,.177]:
		_box(plate,"BoltGuide",Vector3(x,0,.148),Vector3(.035,.064,.041),edge)
		_box(plate,"GuideStop",Vector3(x,.033,.143),Vector3(.045,.009,.040),zinc)
	bolt=Node3D.new();bolt.name="FieldSlidingBolt";plate.add_child(bolt)
	_cylinder(bolt,"SlidingBoltRod",Vector3(-.060,0,.153),Vector3(.288,0,.153),.014,zinc)
	_cylinder(bolt,"HandForgedTongue",Vector3(.241,0,.153),Vector3(.288,0,.153),.015,brass,8)
	# Rounded bent handle. The grip position is the visible center of the
	# handle; the rig is placed against it, not against the screen overlay.
	var grip:=FORGED_PULL.instantiate();grip.name="ForgedPull";bolt.add_child(grip)
	grip_center=Marker3D.new();grip_center.name="FieldGripCenter"
	bolt.add_child(grip_center);grip_center.position=Vector3(.004,-.039,.204)
	for item in grip.find_children("*","MeshInstance3D",true,false):
		var m:=item as MeshInstance3D
		var baked:=m.get_active_material(0) as StandardMaterial3D
		if baked:
			var damp:=baked.duplicate() as StandardMaterial3D
			damp.albedo_color=Color("#817065");damp.metallic=.44;damp.roughness=.61
			m.set_surface_override_material(0,damp)
	guide=Marker3D.new();guide.name="market_latch_view";world.add_child(guide)
	guide.position=CONTACT
	var l:=OmniLight3D.new();l.name="GateHoodSpill";add_child(l)
	l.position=Vector3(1.49,1.66,.60);l.omni_range=1.93;l.omni_attenuation=1.38
	l.light_color=Color("#ffe4b5");l.light_energy=1.06;l.light_specular=.31
	l.shadow_enabled=false
	var base:=Vector3(1.56,2.06,.147)
	_box(self,"FixtureBackplate",base,Vector3(.172,.19,.058),iron)
	_cylinder(self,"ShieldedLens",base+Vector3(0,-.080,.145),base+Vector3(0,-.148,.145),.063,brass,12)
	var lens:=_metal(Color("#e7c899"),.0,.42);lens.emission_enabled=true;lens.emission=Color("#e9b674");lens.emission_energy_multiplier=.46
	_cylinder(self,"OpalGlass",base+Vector3(0,-.148,.145),base+Vector3(0,-.177,.145),.052,lens,12)
	_place_hand()
	# Explicit references remain handy for validation of the real geometry.
	_slide_home=bolt.position

func _place_hand():
	hand=TonArm.new();hand.name="FieldRightHand";add_child(hand)
	hand.setup()

func animate_release(tween:Tween):
	var grip_pose:=to_local(grip_center.global_position)
	var rest:=grip_pose+Vector3(.11,-.185,.105)
	hand.set_pose(rest)
	hand.set_reach(1.0)
	hand.show()
	tween.tween_method(func(t:float):
		var travel:=sin(t*PI*.5)
		hand.set_pose(rest.lerp(grip_pose,travel))
		hand.set_reach(1.0-smoothstep(.26,1.0,t)),0.,1.,.165)
	tween.tween_method(func(t:float):
		bolt.position.x=_slide_home.x-THROW*t
		hand.set_pose(to_local(grip_center.global_position)),0.,1.,.255).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(.048)

func finish_hand():
	var grip_pose:Vector3=hand.position
	var lower:=grip_pose+Vector3(.13,-.197,.144)
	var out:=create_tween()
	out.tween_method(func(t:float):
		hand.set_pose(grip_pose.lerp(lower,t))
		hand.set_reach(.74*smoothstep(0.0,.60,t)),0.,1.,.18).set_trans(Tween.TRANS_SINE)
	out.tween_callback(hand.hide)

func _metal(c:Color,metallic:float,rough:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.metallic=metallic;m.roughness=rough
	return m

func _box(parent:Node3D,n:String,at:Vector3,size:Vector3,mat:Material):
	var mesh:=BoxMesh.new();mesh.size=size
	var instance:=MeshInstance3D.new();instance.name=n;instance.mesh=mesh;instance.material_override=mat
	parent.add_child(instance);instance.position=at

func _cylinder(parent:Node3D,n:String,a:Vector3,b:Vector3,r:float,mat:Material,segments:int=12):
	var h:=b-a
	var mesh:=CylinderMesh.new();mesh.height=h.length();mesh.top_radius=r;mesh.bottom_radius=r
	mesh.radial_segments=segments;mesh.rings=1
	var instance:=MeshInstance3D.new();instance.mesh=mesh;instance.name=n;instance.material_override=mat
	parent.add_child(instance);instance.position=(a+b)*.5
	instance.quaternion=Quaternion(Vector3.UP,h.normalized())

static func slat_surface()->ShaderMaterial:
	var s:=Shader.new()
	s.code="""
shader_type spatial;
varying vec3 from_world;
varying vec3 from_mesh;
void vertex() {
	from_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	from_mesh=VERTEX;
}
void fragment(){
	vec2 v=from_world.xy;
	float stain=sin(v.x*19.3)*sin(v.y*31.7)+.35*sin(v.x*103.0+v.y*194.0);
	float stripe=.5+.5*sin(v.x*36.1+0.3*sin(v.y*12.0));
	float cut=pow(clamp(abs(from_mesh.y)/.035,0.0,1.0),6.0);
	float rust=smoothstep(.79,1.15,stain)*cut;
	vec3 oxidized=mix(vec3(.095,.163,.151),vec3(.13,.212,.191),.48+.22*stain);
	ALBEDO=mix(oxidized,vec3(.27,.16,.109),rust*.55)+cut*.033+stripe*.009;
	METALLIC=.25;
	ROUGHNESS=.66-rust*.05-cut*.09;
}
"""
	var mat:=ShaderMaterial.new();mat.shader=s
	return mat
