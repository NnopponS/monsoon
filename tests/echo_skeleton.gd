extends SceneTree
const E:=preload("res://src/core/echo.gd")
const EXPECTED := [
	["Chassis","Mechanism","WingL","HindwingL","WingR","HindwingR"],
	["Chassis","Mechanism","AxleL","AxleR"],
	["Chassis","Mechanism","Foot0","Knee0","Foot1","Knee1","Foot2","Knee2","Foot3","Knee3","Foot4","Knee4","Foot5","Knee5"],
	["Chassis","Mechanism","YokeL","ClawL","YokeR","ClawR"],
	["Chassis","Mechanism","Pendulum"],
	["Chassis","Vertebra0","Vertebra1","Vertebra2","Vertebra3","Vertebra4","Vertebra5","TailFluke"],
]
var checks:=0
var failures:=0
func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize() -> void:
	call_deferred("run")

func parent_is(arm:Skeleton3D,child:String,parent:String) -> bool:
	var i:=arm.find_bone(child)
	return i>=0 and arm.get_bone_parent(i)==arm.find_bone(parent)

func run() -> void:
	for kind:int in EXPECTED.size():
		var enemy:=E.new()
		root.add_child(enemy)
		enemy.setup(null,1,kind)
		enemy.set_physics_process(false)
		var arm:Skeleton3D=enemy._skeleton
		var hull:MeshInstance3D=enemy._skinned_hull
		check(arm.get_bone_count()==EXPECTED[kind].size() and hull.get_node(hull.skeleton)==arm,"actual armature attached to "+E.TITLES[kind])
		check(hull.skin!=null and hull.skin.get_bind_count()==arm.get_bone_count(),"bound mesh tracks all bones")
		check((hull.mesh as ArrayMesh).get_surface_count()==1,"one paid hull draw even for nested joints")
		var ar:Array=hull.mesh.surface_get_arrays(0)
		var triangles:=float(ar[Mesh.ARRAY_INDEX].size())/3.0
		check(triangles<=24000.0 if kind==3 else triangles<=11500.0,"bounded detail triangles")
		print(E.TITLES[kind],": ",int(triangles)," skinned triangles, ",arm.get_bone_count()," bones")
		var vertices:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=ar[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
		check(vertices.size()>300 and ids.size()==vertices.size()*4 and weights.size()==ids.size(),"each real hull vertex has skin attributes")
		var sample:Dictionary={}
		var normalized:=true
		for n in vertices.size():
			var bone_id:=ids[n*4]
			if bone_id<0 or bone_id>=arm.get_bone_count() or weights[n*4]!=1.0 or weights[n*4+1]!=0.0 or weights[n*4+2]!=0.0 or weights[n*4+3]!=0.0:
				normalized=false
				break
			if not sample.has(bone_id): sample[bone_id]=n
		check(normalized and sample.size()==arm.get_bone_count(),"all bones own real vertices with normalized rigid weights")
		var before:Dictionary={}
		enemy._phase=.23
		enemy._animate(.016)
		for bone_name:String in EXPECTED[kind]:
			var id:=arm.find_bone(bone_name)
			check(id>=0 and sample.has(id),"connected bone "+bone_name)
			if id<0 or not sample.has(id): continue
			var bind:Transform3D=hull.skin.get_bind_pose(id)
			var rest:Transform3D=arm.get_bone_global_rest(id)
			check((rest*bind).is_equal_approx(Transform3D.IDENTITY),"correct inverse bind for "+bone_name)
			before[id]=arm.get_bone_global_pose(id)*bind*vertices[sample[id]]
		enemy._phase=1.71
		enemy._animate(.26)
		for id:int in before:
			if id==0: continue
			var pose:=arm.get_bone_global_pose(id)
			var actual:=pose*hull.skin.get_bind_pose(id)*vertices[sample[id]]
			check(actual.is_finite() and actual.distance_to(before[id])>.00013,"bone pose moves owned geometry "+arm.get_bone_name(id))
		if kind==0: check(parent_is(arm,"HindwingL","WingL") and parent_is(arm,"HindwingR","WingR"),"hindwings follow their shoulder pivots")
		if kind==2:
			for i in 6: check(parent_is(arm,"Knee%d"%i,"Foot%d"%i),"each knee inherits its hip")
		if kind==3: check(parent_is(arm,"ClawL","YokeL") and parent_is(arm,"ClawR","YokeR"),"both claws inherit the boss yoke")
		if kind==5:
			for i in range(1,6): check(parent_is(arm,"Vertebra%d"%i,"Vertebra%d"%(i-1)),"nested tail links")
			check(parent_is(arm,"TailFluke","Vertebra5"),"tail fluke anchored to the chain")
		var expected_pos:=Vector3(2.,.16,3.)
		enemy.apply_warning(E.Warning.LANE,expected_pos,.37,Vector3(1.2,1.,5.))
		enemy._mode=E.Move.WARN
		enemy._animate(.017)
		check(enemy._marker.visible and enemy._marker.global_position.is_equal_approx(expected_pos) and enemy._charge_band.visible,"copied co-op warning stays in world space")
		var cap:CapsuleShape3D=enemy.get_child(0).shape
		check(is_equal_approx(cap.radius,.42) and is_equal_approx(cap.height,1.64),"skeleton cannot affect damage/collision bounds")
		var replica:=E.new()
		root.add_child(replica);replica.setup(null,1,kind);replica.set_physics_process(false)
		check(replica._skinned_hull.mesh==hull.mesh and replica._skinned_hull.skin==hull.skin and replica._skeleton!=arm,"same asset and bind, independent live skeletons")
		replica.free()
		enemy.free()
	print("Echo skeletons: ",checks," checks, ",failures," failures")
	quit(failures)
