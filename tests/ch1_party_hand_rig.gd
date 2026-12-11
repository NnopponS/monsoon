extends SceneTree
## Exercise the imported party wrists with each actor's existing animation libraries.
var checks:=0
var issues:=0
func ck(v:bool,msg:String):
	checks+=1
	if not v:issues+=1;push_error(msg)
func _initialize():call_deferred("go")
func go():
	var game=load("res://main.tscn").instantiate();root.add_child(game)
	await physics_frame
	for id in ["party_khim","party_aom","party_ek"]:
		var actor:Node3D=game.actors[id];var inst:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
		var ske:=inst.get_node(inst.skeleton) as Skeleton3D
		var anim:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		ck(actor.is_inside_tree() and actor.is_visible_in_tree(),id+" actually staged in market")
		ck(inst.mesh.get_surface_count()==1 and inst.get_active_material(0) is StandardMaterial3D,id+" same atlas in a single character draw")
		ck(ske.get_bone_count()==19 and anim.get_animation_list().size()==3,id+" source rig and animations")
		var a:=inst.mesh.surface_get_arrays(0);var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=a[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		for bone in ["wrist_L","wrist_R"]:
			var slot:=-1
			for i in inst.skin.get_bind_count():
				if inst.skin.get_bind_name(i)==bone:slot=i
			ck(slot!=-1,id+" wrist bind "+bone)
			if slot<0:continue
			var selected:=PackedVector3Array()
			for j in verts.size():
				if ids[j*4]==slot and weights[j*4]>.999:selected.append(verts[j])
			ck(selected.size()>=900 and selected.size()<=1800,id+" connected sculpt imported "+bone)
			for name in anim.get_animation_list():
				anim.play(name);anim.seek(anim.get_animation(name).length*.5,true)
				var skinned:=ske.global_transform*ske.get_bone_global_pose(ske.find_bone(bone))*inst.skin.get_bind_pose(slot)
				var bb:=AABB(skinned*selected[0],Vector3.ZERO)
				for v in selected:bb=bb.expand(skinned*v)
				ck(bb.size.is_finite() and bb.size.length()>.145 and bb.size.length()<.280,id+" human-scale hand during "+name)
			anim.stop()
	print("Chapter 1 party wrists: ",checks," native checks, ",issues," failures")
	quit(1 if issues else 0)
