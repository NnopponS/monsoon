extends SceneTree
var checks:=0
var failures:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok: failures+=1;printerr(why)
func _initialize()->void: run.call_deferred()
func run()->void:
	var hands:=preload("res://src/systems/recorder_hands.gd").new()
	root.add_child(hands)
	var indices:=0
	var draws:=0
	for joint:BoneAttachment3D in hands.rig.get_children():
		for node:MeshInstance3D in joint.get_children():
			check(node.mesh is ArrayMesh,"authored contour instead of primitive")
			var surf:Array=node.mesh.surface_get_arrays(0)
			var v:PackedVector3Array=surf[Mesh.ARRAY_VERTEX]
			var n:PackedVector3Array=surf[Mesh.ARRAY_NORMAL]
			var ix:PackedInt32Array=surf[Mesh.ARRAY_INDEX]
			var valid:=n.size()==v.size() and ix.size()%3==0
			for i in v.size():
				valid=valid and v[i].is_finite() and n[i].is_normalized()
			for i in ix:valid=valid and i>=0 and i<v.size()
			check(valid and ix.size()>=300,"hand geometry has valid vertices, normals and indices")
			indices+=ix.size();draws+=1
	check(draws==14,"two wrist surfaces, one surface per finger")
	check(indices/3<5000,"first-person hands triangle budget")
	print("GRIP DETAIL ",checks," checks, ",failures," failures; ",indices/3," triangles in ",draws," meshes")
	quit(int(failures>0))
