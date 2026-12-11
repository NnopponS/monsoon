extends Node3D
## Game meters. The wrist follows the actual forged pull; an anatomical
## two-link solve keeps both limb lengths fixed as the hand reaches and slides.
const FOREARM:=.272
const UPPER_ARM:=.309
const WRIST:=Vector3(.039,-.048,.085)
const WRIST_TO_ELBOW:=Vector3(.32,-.50,.80)
const SHOULDER_IN_FRAME:=Vector3(1.765,.875,.465)
const HAND_PATH:="res://assets/ch1_gate/ton_latch_hand.glb"
const RING_COUNT:=20
const LINEN:=preload("res://assets/models/weapons/fp_hands_cloth.png")

var wrist:Marker3D
var elbow:Marker3D
var shoulder:Marker3D
var sleeve:MeshInstance3D
var sleeve_mesh:=ArrayMesh.new()
var skin:Node3D
var fingers:MeshInstance3D
var reach_index:=-1
var cloth:StandardMaterial3D
var indices:=PackedInt32Array()
var uv:=PackedVector2Array()

func setup():
	wrist=_anchor("FieldWristCenter",WRIST)
	elbow=_anchor("FieldElbowCenter",WRIST)
	shoulder=_anchor("FieldShoulderCenter",SHOULDER_IN_FRAME)
	if ResourceLoader.exists(HAND_PATH,"PackedScene"):
		skin=(load(HAND_PATH) as PackedScene).instantiate()
		skin.name="TonUnifiedRightHand"
		add_child(skin)
		for m in skin.find_children("*","MeshInstance3D",true,false):
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var shape:int=m.find_blend_shape_by_name(&"Reach")
			if shape>=0:
				fingers=m
				reach_index=shape
	cloth=StandardMaterial3D.new()
	cloth.albedo_color=Color("#4f6968")
	cloth.albedo_texture=LINEN
	cloth.roughness=.93
	cloth.vertex_color_use_as_albedo=true
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	sleeve=MeshInstance3D.new();sleeve.name="FittedFieldJacketSleeve";sleeve.mesh=sleeve_mesh
	sleeve.material_override=cloth;sleeve.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sleeve)
	_stitch()
	set_pose(Vector3(1.324,.971,.204))
	hide()

func _anchor(id:String,at:Vector3)->Marker3D:
	var m:=Marker3D.new();m.name=id;add_child(m);m.position=at
	return m

func _stitch():
	for i in 10:
		for j in RING_COUNT+1:uv.append(Vector2(j/float(RING_COUNT),i*.15))
	for i in 9:
		for j in RING_COUNT:
			var a:=i*(RING_COUNT+1)+j
			var b:=a+RING_COUNT+1
			indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
	# Solid covered end remains invisible outside the camera; cap it so a
	# tall or wider viewport can never look through the inside of the jacket.
	var end_base:=9*(RING_COUNT+1)
	for j in RING_COUNT:indices.append_array(PackedInt32Array([end_base+j,end_base+j+1,10*(RING_COUNT+1)]))
	uv.append(Vector2(.5,1.35))

func set_reach(amount:float) -> void:
	if is_instance_valid(fingers) and reach_index>=0:
		fingers.set_blend_shape_value(reach_index,clampf(amount,0.0,1.0))

func set_pose(at:Vector3):
	position=at
	wrist.position=WRIST
	# The hand may travel with the bolt but the torso stays put (parent's frame).
	shoulder.position=SHOULDER_IN_FRAME-position
	var from:=wrist.position
	var to:=shoulder.position
	var axis:Vector3=(to-from).normalized()
	var d:=clampf(from.distance_to(to),absf(FOREARM-UPPER_ARM)+.004,FOREARM+UPPER_ARM-.004)
	shoulder.position=from+axis*d
	var lateral:=Vector3(.27,-.90,.36)
	lateral=(lateral-axis*axis.dot(lateral)).normalized()
	var along:=(FOREARM*FOREARM-UPPER_ARM*UPPER_ARM+d*d)/(2.0*d)
	var offset:=sqrt(maxf(0.0,FOREARM*FOREARM-along*along))
	elbow.position=from+axis*along+lateral*offset
	_fit_sleeve(from,elbow.position,shoulder.position)

func _fit_sleeve(w:Vector3,e:Vector3,s:Vector3):
	var fw:=(e-w).normalized()
	var up:=(s-e).normalized()
	var cuffaxis:=WRIST_TO_ELBOW.normalized()
	var p:=[w-cuffaxis*.005,w+cuffaxis*.017,w.lerp(e,.19),w.lerp(e,.42),w.lerp(e,.70),
		w.lerp(e,.91),e,e.lerp(s,.22),e.lerp(s,.62),s]
	var widths:=[.030,.032,.034,.039,.044,.047,.048,.050,.056,.062]
	var depth:=[.021,.024,.028,.034,.040,.043,.044,.046,.051,.055]
	var verts:=PackedVector3Array();var norms:=PackedVector3Array()
	var colors:=PackedColorArray()
	for i in p.size():
		var axial:=cuffaxis if i<2 else fw if i<6 else (fw+up).normalized() if i==6 else up
		var wide:=(Vector3.RIGHT-axial*axial.dot(Vector3.RIGHT)).normalized()
		var other:=axial.cross(wide).normalized()
		for j in RING_COUNT+1:
			var t:=TAU*j/RING_COUNT
			var oblong:=wide*cos(t)*float(widths[i])+other*sin(t)*float(depth[i])
			var scrunch:=(.022 if i<2 else .049)*(sin(i*2.1+t*2.0)+.38*cos(i*3.2-t*5.0))
			var normal:=(wide*cos(t)+other*sin(t)).normalized()
			verts.append(p[i]+oblong*(1.0+scrunch))
			norms.append(normal)
			var tone:=.87 if i==0 else .93 if i==6 else 1.0
			colors.append(Color(tone,tone,tone))
	verts.append(s);norms.append(up);colors.append(Color.WHITE)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	sleeve_mesh.clear_surfaces()
	sleeve_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
