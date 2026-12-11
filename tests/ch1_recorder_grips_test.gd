extends SceneTree
# Features of the physical prop independent of page, locale and viewport.
var checks:=0
var failure:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failure+=1
		printerr("Recorder hand: ",label)
func _initialize(): call_deferred("run")
func run():
	var view=load("res://src/ch1_recorder_view.gd").new()
	var cam:=Camera3D.new()
	root.add_child(cam);cam.add_child(view)
	view.set_reduced_motion(true);view.set_drawn(true)
	var rig:Skeleton3D
	for found in view.find_children("*","Skeleton3D",true,false):
		rig=found
	ck(rig!=null,"hands have a real skeleton")
	if not rig:quit(1);return
	ck(rig.get_bone_count()==32,"two wrists + 30 articulating phalanges")
	for side:String in ["L","R"]:
		var palm:=view.find_child("RecorderPalm"+side,true,false) as MeshInstance3D
		ck(palm!=null,"recorder-specific single skin on "+side)
		if not palm: continue
		var s:= -1.0 if side=="L" else 1.0
		var oy:=-.010 if side=="L" else 0.
		var wrist:=Vector3(.190*s,-.103+oy,.062)
		var axis:=Vector3(.27*s,-.75,.60).normalized()
		var sleeve:=view.find_child("RecorderSleeve"+side,true,false) as MeshInstance3D
		ck(sleeve!=null,"matching canvas forearm")
		ck(palm.skin!=null and palm.skin.get_bind_count()==32,"mesh is skinned to the full rig")
		for digit:String in ["Thumb","Index","Middle","Ring","Pinky"]:
			for j in range(1,4):
				ck(rig.find_bone("%s_%d_%s"%[digit,j,side])>=0,"articulated digit")
		var cuff=0;var thumbpad=0;var hooked=0;var total=0;var min_gap:=INF
		for surf in palm.mesh.get_surface_count():
			var arrays=palm.mesh.surface_get_arrays(surf)
			for p:Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				total+=1
				# GLB authored in the instrument's metric frame. Wrist seam meets sleeve.
				var d=(p-wrist).dot(axis)
				if abs(d)<.00015: cuff+=1
				if abs(p.x)>.116 and abs(p.x)<.155 and p.y>-.052+oy and p.z>.049 and p.z<.070:thumbpad+=1
				if abs(p.x)>.112 and abs(p.x)<.152 and p.z<-.046 and p.y>-.080+oy:hooked+=1
				if sleeve and abs(d)<.001:
					var gv=palm.to_global(p)
					for v:Vector3 in sleeve.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].slice(0,17):
						min_gap=min(min_gap,gv.distance_to(sleeve.to_global(v)))
		ck(cuff>10,"wrist cut preserved")
		ck(min_gap<.012,"sleeve encloses the wrist edge")
		ck(thumbpad>15 and hooked>15,"thumb presses front, flexed fingers reach rear rim")
		ck(total>1500,"not capsule hands")
	view.set_drawn(false);cam.free()
	print("CH1 recorder grip anatomy: ",checks-failure,"/",checks)
	quit(1 if failure else 0)
